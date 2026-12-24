# frozen_string_literal: true

require "spin_spec/autorun"
require_relative "../lib/spin_shogi"

# Helpers for every group here.
module PositionHelpers
  START = SpinShogi::Variant::STANDARD.start_sfen
  ALL_IN_HAND = "2r2b4g4s4n4l18p"

  def position(sfen) = SpinShogi::Position.from_sfen(sfen)
  def at(usi) = SpinShogi::Square.from_usi(usi)

  def legal?(sfen, usi)
    position = position(sfen)
    position.legal?(position.move_from_usi(usi))
  end

  def pawn_drop_mate?(sfen, usi)
    position = position(sfen)
    position.pawn_drop_mate?(position.move_from_usi(usi))
  end
end
include PositionHelpers

describe "a position's SFEN" do
  it "round-trips" do
    start = position(START)
    expect(start.sfen).to eq(START)
    expect(start.color).to eq(:black)
    expect(start.checked?).to eq(false)
  end

  it "may have a prefix and may leave out the move number" do
    ["sfen #{START}", START.delete_suffix(" 1"), "sfen #{START.delete_suffix(" 1")}"].each do |sfen|
      expect(position(sfen).sfen).to eq(START)
    end
  end

  it "is refused when malformed" do
    ["", "garbage", START.sub(" b ", " x "), "#{START} notdigits", START.sub("- 1", "- x"),
     START.sub("- 1", "X 1"), START.sub(" ", "  ")].each { |sfen| expect(position(sfen)).to be_nil }
  end

  it "takes a move number of at least 1" do
    expect(position(START).sfen(7)).to eq("#{START.delete_suffix("1")}7")
    expect(position(START).sfen(0)).to eq(START)
    expect(position(START).sfen(-3)).to eq(START)
  end
end

describe "a move read from USI" do
  it "knows its piece and what it captures" do
    move = position("9/9/9/9/4p4/4P4/9/9/4K4 b - 1").move_from_usi("5f5e")
    expect(move.color).to eq(:black)
    expect(move.type).to eq(:pawn)
    expect(move.captured).to eq(:pawn)
    expect(position(START).move_from_usi("7g7f").captured).to be_nil
    expect(position(START).move_from_usi("7g7f+").promote).to eq(true)
  end

  it "needs a piece to move, though not one's own" do
    expect(position(START).move_from_usi("5e5d")).to be_nil
    expect(position(START).move_from_usi("nonsense")).to be_nil
    expect(position(START).move_from_usi("3c3d").usi).to eq("3c3d")
    expect(legal?(START, "3c3d")).to eq(false)
  end
end

describe "a legal move" do
  it "may capture, but not one's own piece" do
    expect(legal?(START, "7g7f")).to eq(true)
    expect(legal?("9/9/9/9/4p4/4P4/9/9/4K4 b - 1", "5f5e")).to eq(true)
    expect(legal?("9/9/9/9/4P4/4P4/9/9/4K4 b - 1", "5f5e")).to eq(false)
  end

  it "names the piece it captures" do
    board = position("9/9/9/9/4p4/4P4/9/9/4K4 b - 1")
    %i[silver none].each do |captured|
      move = SpinShogi::Move.new(:black, :pawn, at("5f"), at("5e"), captured: captured == :none ? nil : captured)
      expect(board.legal?(move)).to eq(false)
    end
  end

  it "promotes only a piece that can, into or out of the zone" do
    rook = "9/9/9/9/9/9/9/1R7/4K4 b - 1"
    expect(legal?(rook, "8h8b+")).to eq(true)
    expect(legal?(rook, "8h8a")).to eq(true)
    expect(legal?("9/9/4P4/9/9/9/9/9/4K4 b - 1", "5c5b+")).to eq(true)
    expect(legal?("9/9/4P4/9/9/9/9/9/4K4 b - 1", "5c5b")).to eq(true)
    expect(legal?("9/9/4G4/9/9/9/9/9/4K4 b - 1", "5c5b+")).to eq(false)
    expect(legal?("9/9/9/9/9/4P4/9/9/4K4 b - 1", "5f5e+")).to eq(false)
    expect(legal?("9/9/4R4/9/9/9/9/9/4K4 b - 1", "5c5f+")).to eq(true)
  end

  it "must promote where the piece could never move again" do
    lance = "9/9/9/9/9/9/9/1L7/4K4 b - 1"
    expect(legal?(lance, "8h8a+")).to eq(true)
    expect(legal?(lance, "8h8a")).to eq(false)
    expect(legal?(lance, "8h8b")).to eq(true)
  end

  it "does not leave the king in check" do
    pinned = "4r4/9/9/9/4R4/9/9/9/4K4 b - 1"
    expect(legal?(pinned, "5e4e")).to eq(false)
    expect(legal?(pinned, "5e5c")).to eq(true)
  end

  it "does not walk the king into check" do
    file = "4r4/9/9/9/9/9/9/9/4K4 b - 1"
    expect(legal?(file, "5i4i")).to eq(true)
    expect(legal?(file, "5i5h")).to eq(false)
    expect(legal?("9/9/9/9/9/9/9/4r4/4K4 b - 1", "5i5h")).to eq(true)
  end
end

describe "a legal drop" do
  let(:white_drops) { "4k4/9/9/9/9/9/9/9/9 w #{ALL_IN_HAND} 1" }

  it "lands on an empty square where the piece can still move" do
    %w[P*5e P*9b N*8g].each { |usi| expect(legal?(white_drops, usi)).to eq(true) }
    %w[P*5a P*9i L*9i N*9i N*8h].each { |usi| expect(legal?(white_drops, usi)).to eq(false) }
  end

  it "needs the piece in hand" do
    expect(legal?(START, "P*5e")).to eq(false)
  end

  it "puts no second pawn on a file (二歩)" do
    pawn = "9/9/9/4p4/9/9/9/9/4K4 w #{ALL_IN_HAND} 1"
    expect(legal?(pawn, "P*5e")).to eq(false)
    expect(legal?(pawn, "P*4e")).to eq(true)
  end

  it "answers a check by blocking it" do
    checked = "4r4/9/9/9/9/9/9/9/4KB3 b #{ALL_IN_HAND.upcase} 1"
    expect(legal?(checked, "P*5e")).to eq(true)
    expect(legal?(checked, "P*4e")).to eq(false)
  end
end

describe "every legal move" do
  it "numbers 30 at the start" do
    moves = position(START).legal_moves
    expect(moves.length).to eq(30)
    expect(moves.map(&:usi)).to include("7g7f")
  end

  it "lists promoting and not promoting apart" do
    moves = position("9/9/4P4/9/9/9/9/9/9 b - 1").legal_moves.map(&:usi)
    expect(moves).to contain_exactly("5c5b", "5c5b+")
  end

  it "includes drops" do
    expect(position("9/9/9/9/9/9/9/9/9 b G 1").legal_moves.length).to eq(81)
  end
end

describe "playing and taking back" do
  def there_and_back(sfen, usi)
    position = SpinShogi::Position.from_sfen(sfen)
    move = position.move_from_usi(usi)
    position.play!(move)
    after = position.sfen
    position.undo(move)
    [after, position.sfen]
  end

  it "restores the position" do
    [[START, "7g7f", "lnsgkgsnl/1r5b1/ppppppppp/9/9/2P6/PP1PPPPPP/1B5R1/LNSGKGSNL w - 1"],
     ["9/4b4/4P4/9/9/9/9/9/4K4 b B 1", "5c5b+", "9/4+P4/9/9/9/9/9/9/4K4 w 2B 1"],
     ["9/4+b4/4P4/9/9/9/9/9/4K4 b - 1", "5c5b", "9/4P4/9/9/9/9/9/9/4K4 w B 1"],
     ["4k4/9/9/9/9/9/9/9/9 w 2p 1", "P*5e", "4k4/9/9/9/4p4/9/9/9/9 b p 1"]].each do |sfen, usi, after|
      expect(there_and_back(sfen, usi)).to eq([after, sfen])
    end
  end

  it "keeps a captured king out of the hand" do
    sfen = "9/9/9/9/4k4/4P4/9/9/4K4 b - 1"
    expect(there_and_back(sfen, "5f5e")).to eq(["9/9/9/9/4P4/9/9/9/4K4 w - 1", sfen])
  end

  it "restores a hand that paid for a drop it did not hold" do
    sfen = "4k4/9/9/9/9/9/9/9/4K4 b - 1"
    expect(there_and_back(sfen, "P*5e")).to eq(["4k4/9/9/9/4P4/9/9/9/4K4 w - 1", sfen])
  end

  it "changes nothing for an illegal move" do
    start = position(START)
    expect(start.play(start.move_from_usi("3c3d"))).to eq(false)
    expect(start.sfen).to eq(START)
  end

  it "goes back through a whole game" do
    game = position(START)
    moves = %w[7g7f 3c3d 2g2f 8c8d 2f2e 8d8e].map do |usi|
      move = game.move_from_usi(usi)
      expect(game.play(move)).to eq(true)
      move
    end
    moves.reverse_each { |move| game.undo(move) }
    expect(game.sfen).to eq(START)
  end
end

describe "the pieces that reach a square" do
  it "are of either color" do
    attackers = position("4r4/9/9/9/9/9/9/4R4/4K4 b - 1").attackers(at("5e"))
    expect(attackers.map(&:usi)).to contain_exactly("5a", "5h")
  end
end

describe "check" do
  it "needs a king to give it to" do
    expect(position("4r4/9/9/9/9/9/9/9/4K4 b - 1").checked?).to eq(true)
    expect(position("4k4/9/9/9/9/9/9/9/9 b - 1").checked?).to eq(false)
  end
end

describe "checkmate by a pawn drop (打ち歩詰め)" do
  it "needs a king with no escape and no piece to take the pawn" do
    mate = "3lkl3/3n1n3/4S4/9/9/9/9/9/4K4 b 2R2B4G4S4N4L18P 1"
    expect(pawn_drop_mate?(mate, "P*5b")).to eq(true)
    expect(legal?(mate, "P*5b")).to eq(false)
    expect(pawn_drop_mate?(mate, "L*5b")).to eq(false)
    expect(pawn_drop_mate?("3lkl3/3n1n3/9/9/9/9/9/9/4K4 b P 1", "P*5b")).to eq(false)
    expect(pawn_drop_mate?("4k4/9/9/9/9/9/9/9/4K4 b P 1", "P*5b")).to eq(false)
    expect(pawn_drop_mate?("3lkl3/3g1n3/4S4/9/9/9/9/9/4K4 b P 1", "P*5b")).to eq(false)
  end
end
