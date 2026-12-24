# frozen_string_literal: true

require "spin_spec/autorun"
require_relative "../lib/spin_shogi"

# Helpers for every group here.
module EditorHelpers
  START = SpinShogi::Variant::STANDARD.start_sfen

  def position(sfen) = SpinShogi::Position.from_sfen(sfen)
  def at(usi) = SpinShogi::Square.from_usi(usi)
end
include EditorHelpers

describe "the editor" do
  let(:start) { position(START) }
  let(:rook) { SpinShogi::Piece.of(:black, :rook) }

  it "moves a piece to a hand and back" do
    expect(start.edit(from: at("2h"), hand: :black)).to eq(true)
    expect(start.hand(:black).count(:rook)).to eq(1)
    expect(start.board[at("2h")]).to be_nil
    expect(start.edit(piece: rook, to: at("2h"))).to eq(true)
    expect(start.sfen).to eq(START)
  end

  it "moves a promoted piece to either hand unpromoted" do
    dragon = position("9/9/9/9/4+R4/9/9/9/9 b - 1")
    expect(dragon.edit(from: at("5e"), hand: :white)).to eq(true)
    expect(dragon.sfen).to eq("9/9/9/9/9/9/9/9/9 b r 1")
  end

  it "hands a held piece to the other player" do
    held = position("9/9/9/9/9/9/9/9/9 b R 1")
    expect(held.edit(piece: rook, hand: :black)).to eq(false)
    expect(held.edit(piece: rook, hand: :white)).to eq(true)
    expect(held.sfen).to eq("9/9/9/9/9/9/9/9/9 b r 1")
  end

  it "swaps two occupied squares" do
    expect(start.edit(from: at("8h"), to: at("2h"))).to eq(true)
    expect(start.board[at("2h")].sfen).to eq("B")
    expect(start.board[at("8h")].sfen).to eq("R")
  end

  it "turns a piece over" do
    pawn = position("9/9/4P4/9/9/9/9/9/9 b - 1")
    pawn.rotate(at("5c"))
    expect(pawn.board[at("5c")].sfen).to eq("+P")
    pawn.rotate(at("5c"))
    expect(pawn.board[at("5c")].sfen).to eq("p")
    pawn.rotate(at("1a"))
    expect(pawn.sfen).to eq("9/9/4p4/9/9/9/9/9/9 b - 1")
  end

  it "refuses what makes no sense and changes nothing" do
    expect(start.edit(from: at("5i"), hand: :black)).to eq(false)
    expect(start.edit(from: at("5e"), hand: :black)).to eq(false)
    expect(start.edit(from: at("2h"), to: at("2h"))).to eq(false)
    expect(start.edit(piece: rook, to: at("5e"))).to eq(false)
    expect(start.edit(to: at("5e"))).to eq(false)
    expect(start.sfen).to eq(START)
    held = position("4k4/9/9/9/9/9/9/9/9 b R 1")
    expect(held.edit(piece: rook, to: at("5a"))).to eq(false)
    expect(held.sfen).to eq("4k4/9/9/9/9/9/9/9/9 b R 1")
  end

  it "stays on a small board" do
    small = SpinShogi::Position.from_sfen("4k/5/5/5/K4 b - 1", SpinShogi::Variant::MINISHOGI)
    expect(small.edit(from: at("5e"), to: at("9i"))).to eq(false)
    expect(small.sfen).to eq("4k/5/5/5/K4 b - 1")
  end
end

describe "counting pieces" do
  it "finds a full set at the start" do
    counts = position(START).piece_counts
    expect(counts[:pawn]).to eq(18)
    expect(counts[:king]).to eq(2)
    expect(counts[:promPawn]).to eq(0)
    expect(position(START).missing_counts.values.uniq).to eq([0])
  end

  it "counts hands and unpromotes what is missing" do
    position = position("9/9/9/9/4+b4/4P4/9/9/4K4 b B 1")
    expect(position.piece_counts[:bishop]).to eq(1)
    expect(position.piece_counts[:horse]).to eq(1)
    expect(position.missing_counts[:bishop]).to eq(0)
    expect(position.missing_counts[:pawn]).to eq(17)
  end
end

describe SpinShogi::Jishogi do
  def judge(sfen, color, rule) = SpinShogi::Jishogi.new(SpinShogi::Position.from_sfen(sfen), color).judge(rule)

  it "counts 27 points a side at the start" do
    expect(SpinShogi::Jishogi.new(position(START), :black).points).to eq(27)
    expect(SpinShogi::Jishogi.new(position(START), :white).points).to eq(27)
  end

  it "counts the zone and the hand for a declaration" do
    position = position("9/9/4P3+P/9/9/9/4P4/9/4K4 b 2G2S4N4L2R2B 1")
    expect(SpinShogi::Jishogi.new(position, :black).declaration_points).to eq(2 + 12 + 20)
    expect(SpinShogi::Jishogi.new(position, :black).points).to eq(3 + 12 + 20)
  end

  it "gives white the pieces missing from the set" do
    without_rook = position(START.sub("1r5b1", "7b1"))
    expect(SpinShogi::Jishogi.new(without_rook, :white).points).to eq(27)
  end

  it "needs the turn, the king inside and ten more pieces with it" do
    inside = "K+R+R+B+BGGSS/PPPPPPPPP/9/9/9/9/9/9/4k4"
    expect(judge("#{inside} b - 1", :black, :general24)).to eq(:win)
    expect(judge("#{inside} w - 1", :black, :general24)).to eq(:lose)
    expect(judge("K+R+R+B+BGGSS/9/9/9/9/9/9/9/4k4 b 9P 1", :black, :general24)).to eq(:lose)
    expect(judge("9/9/9/9/9/9/9/9/4K4 b 2r2b4g4s4n4l18p 1", :black, :general24)).to eq(:lose)
  end

  it "draws between 24 and 30 points, or takes 28 for black by the 27-point rule" do
    ten = "K+R+R+B+BGGSS/PP7/9/9/9/9/9/9/4k4"
    expect(judge("#{ten} b - 1", :black, :general24)).to eq(:draw)
    expect(judge("#{ten} b - 1", :black, :general27)).to eq(:lose)
    expect(judge("#{ten} b 2P 1", :black, :general27)).to eq(:win)
    expect(judge("#{ten} b 5P 1", :black, :general24)).to eq(:win)
  end
end
