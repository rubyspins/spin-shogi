# frozen_string_literal: true

require "spin_spec/autorun"
require_relative "../lib/spin_shogi"

# Helpers for every group here.
module FoulsHelpers
  START = SpinShogi::Variant::STANDARD.start_sfen
  KINGS = "4k4/9/9/9/9/9/9/9/4K4"

  def possible?(sfen, usi)
    position = SpinShogi::Position.from_sfen(sfen)
    position.possible?(position.move_from_usi(usi))
  end

  def foul(sfen, usi)
    position = SpinShogi::Position.from_sfen(sfen)
    move = position.move_from_usi(usi)
    position.possible?(move) ? SpinShogi::Fouls.classify(position, move) : :impossible
  end
end
include FoulsHelpers

describe "a possible move" do
  it "is anything a hand can do with its own pieces" do
    %w[7g7f 6i6f 8h2b].each { |usi| expect(possible?(START, usi)).to eq(true) }
  end

  it "is not onto one's own piece, nor of the other player's" do
    expect(possible?(START, "5i4i")).to eq(false)
    expect(possible?(START, "3c3d")).to eq(false)
  end

  it "drops a held piece on an empty square" do
    expect(possible?("#{KINGS} b P 1", "P*5e")).to eq(true)
    expect(possible?("#{KINGS} b P 1", "G*5e")).to eq(false)
    expect(possible?("#{KINGS} b P 1", "P*5i")).to eq(false)
    expect(possible?("#{KINGS} b P 1", "K*5e")).to eq(false)
  end

  it "turns over only a piece with a promoted side" do
    sfen = "4k4/9/9/9/9/9/9/9/3GK4 b - 1"
    expect(possible?(sfen, "6i6h+")).to eq(false)
    expect(possible?(sfen, "5i5h+")).to eq(false)
  end
end

describe "a foul (反則)" do
  # The start with one black pawn in hand instead of on 1g.
  let(:pawn_in_hand) { "lnsgkgsnl/1r5b1/ppppppppp/9/9/9/PPPPPPPP1/1B5R1/LNSGKGSNL b P 1" }

  it "is not a legal move" do
    expect(foul(START, "7g7f")).to eq(:none)
    expect(foul("4k4/8P/9/9/9/9/9/9/4K4 b - 1", "1b1a+")).to eq(:none)
    expect(foul(pawn_in_hand, "P*1e")).to eq(:none)
  end

  it "moves a piece where it cannot go (動けない所へ)" do
    expect(foul(START, "6i6f")).to eq(:impossible_movement)
    expect(foul(START, "8h2b")).to eq(:impossible_movement)
  end

  it "promotes outside the zone" do
    expect(foul("4k4/9/9/9/9/9/2P6/9/4K4 b - 1", "7g7f+")).to eq(:illegal_promotion)
  end

  it "leaves a piece that can never move again (行き所のない駒)" do
    expect(foul("4k4/8P/9/9/9/9/9/9/4K4 b - 1", "1b1a")).to eq(:dead_piece)
    expect(foul("#{KINGS} b PN 1", "P*1a")).to eq(:dead_piece)
    expect(foul("#{KINGS} b PN 1", "N*1b")).to eq(:dead_piece)
  end

  it "puts two pawns on a file (二歩)" do
    expect(foul(pawn_in_hand, "P*2e")).to eq(:nifu)
  end

  it "walks the king into check or leaves it there (王手放置・自殺手)" do
    expect(foul("4k4/9/9/9/9/9/9/4r4/3K5 b - 1", "6i5i")).to eq(:self_check)
    expect(foul("4k4/9/9/9/9/9/9/9/4K3r b G 1", "G*9a")).to eq(:self_check)
    expect(foul("4k4/9/9/9/9/9/9/4G4/4K3r b - 1", "5h6g")).to eq(:self_check)
    expect(foul("4k4/9/9/9/9/9/9/9/r2GK4 b - 1", "6i6h")).to eq(:self_check)
    expect(foul("4k4/9/9/9/9/9/9/5G3/4K3r b - 1", "4h4i")).to eq(:none)
  end

  it "checkmates with a pawn drop (打ち歩詰め)" do
    expect(foul("8k/9/6N1G/9/9/9/9/9/4K4 b P 1", "P*1b")).to eq(:pawn_drop_mate)
  end

  it "is exactly a possible move that is not legal" do
    start = SpinShogi::Position.from_sfen(START)
    moves = start.board.squares.flat_map do |from|
      start.board.squares.filter_map { |to| start.move_from_usi("#{from.usi}#{to.usi}") }
    end
    possible = moves.select { |move| start.possible?(move) }
    legal = possible.select { |move| SpinShogi::Fouls.classify(start, move) == :none }
    expect(possible.length).to eq(20 * 61)
    expect(legal.map(&:usi)).to match_array(start.legal_moves.map(&:usi))
  end

  it "can lose the king" do
    taker = SpinShogi::Position.from_sfen("4k4/4R4/9/9/9/9/9/9/4K4 b - 1")
    expect(SpinShogi::Fouls.captures_king?(taker.move_from_usi("5b5a"))).to eq(true)
    expect(SpinShogi::Fouls.captures_king?(taker.move_from_usi("5b4b"))).to eq(false)
  end
end
