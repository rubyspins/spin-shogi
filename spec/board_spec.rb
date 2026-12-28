# frozen_string_literal: true

require "spin_spec/autorun"
require_relative "../lib/spin_shogi"

# Helpers for every group here.
module BoardHelpers
  STANDARD = "lnsgkgsnl/1r5b1/ppppppppp/9/9/9/PPPPPPPPP/1B5R1/LNSGKGSNL"

  def board(sfen) = SpinShogi::Board.from_sfen(sfen)
  def at(usi) = SpinShogi::Square.from_usi(usi)
  def hand(text, color = :black) = SpinShogi::Hand.from_sfen(text, color, SpinShogi::Variant::STANDARD)
end
include BoardHelpers

describe SpinShogi::Hand do
  it "counts what it holds" do
    hand = SpinShogi::Hand.new
    hand.add(:pawn, 3)
    hand.add(:rook)
    hand.take(:pawn)
    expect(hand.count(:pawn)).to eq(2)
    expect(hand.count(:rook)).to eq(1)
    expect(hand.count(:gold)).to eq(0)
  end

  it "reads a debt as zero and still pays it back" do
    hand = SpinShogi::Hand.new
    hand.take(:pawn)
    expect(hand.count(:pawn)).to eq(0)
    hand.add(:pawn)
    expect(hand.count(:pawn)).to eq(0)
    hand.add(:pawn)
    expect(hand.count(:pawn)).to eq(1)
  end

  it "never holds a king or a promoted piece" do
    hand = SpinShogi::Hand.new
    hand.add(:king)
    hand.add(:promPawn)
    expect(hand.count(:king)).to eq(-1)
    expect(hand.held(:king)).to eq(0)
    expect(hand.sfen(:black)).to eq("")
  end

  it "writes the strongest pieces first" do
    hand = SpinShogi::Hand.new
    hand.add(:pawn, 3)
    hand.add(:rook)
    expect(hand.sfen(:black)).to eq("R3P")
    expect(hand.sfen(:white)).to eq("r3p")
  end

  it "reads one player's pieces" do
    expect(hand("R3Pb").sfen(:black)).to eq("R3P")
    expect(hand("R3Pb", :white).sfen(:white)).to eq("b")
    expect(hand("-").sfen(:black)).to eq("")
    expect(hand("2r2b4g4s4n4l18p", :white).count(:pawn)).to eq(18)
    expect(hand("18pp", :white).count(:pawn)).to eq(19)
  end

  it "refuses a malformed field" do
    ["", "P3", "X", "P3XQ", "R-"].each { |text| expect(hand(text)).to be_nil }
  end

  it "refuses a piece the board size does not have" do
    expect(SpinShogi::Hand.from_sfen("N", :black, SpinShogi::Variant::MINISHOGI)).to be_nil
    expect(SpinShogi::Hand.from_sfen("R", :black, SpinShogi::Variant::MINISHOGI).count(:rook)).to eq(1)
  end
end

describe SpinShogi::Board do
  it "round-trips SFEN" do
    [STANDARD, "+B+R7/+b+r7/9/9/9/9/9/9/9", "9/9/9/9/9/9/9/9/9"].each do |sfen|
      expect(board(sfen).sfen).to eq(sfen)
    end
  end

  it "places the pieces where the SFEN says" do
    start = board(STANDARD)
    { "5i" => "K", "5a" => "k", "8h" => "B", "2h" => "R", "2b" => "b", "8b" => "r", "1a" => "l" }.each do |usi, piece|
      expect(start[at(usi)].sfen).to eq(piece)
    end
    expect(start[at("5e")]).to be_nil
    expect(start.empty?(at("5e"))).to eq(true)
  end

  it "refuses malformed SFEN" do
    ["lnsgkgsnl/1r5b1/9", STANDARD.sub("GSNL", "GXNL"), STANDARD.sub("9", "10"), "#{STANDARD}/9",
     STANDARD.sub("9", "8"), STANDARD.sub("9", "9P"), STANDARD.sub("9", "8+"), STANDARD.sub("9", "+K8")].each do |sfen|
      expect(board(sfen)).to be_nil
    end
  end

  it "finds the kings" do
    expect(board(STANDARD).king(:black)).to eq(at("5i"))
    expect(board(STANDARD).king(:white)).to eq(at("5a"))
    expect(board("9/9/9/9/9/9/9/9/9").king(:black)).to be_nil
  end

  it "finds an unpromoted pawn on a file" do
    pawns = board("9/9/4P4/3+P5/9/9/9/9/9")
    expect(pawns.pawn_on_file?(:black, 5)).to eq(true)
    expect(pawns.pawn_on_file?(:white, 5)).to eq(false)
    expect(pawns.pawn_on_file?(:black, 6)).to eq(false)
  end

  it "reaches along a line until something stands in the way" do
    rook = board("9/9/4p4/9/4R4/9/9/9/9")
    expect(rook.reaches?(at("5e"), at("5c"))).to eq(true)
    expect(rook.reaches?(at("5e"), at("5b"))).to eq(false)
    expect(rook.reaches?(at("5e"), at("1e"))).to eq(true)
    expect(rook.reaches?(at("5e"), at("4d"))).to eq(false)
    expect(rook.reaches?(at("5e"), at("5e"))).to eq(false)
    expect(rook.reaches?(at("9i"), at("5e"))).to eq(false)
  end

  it "jumps with a knight" do
    knight = board("9/9/9/3PPP3/4N4/9/9/9/9")
    expect(knight.reaches?(at("5e"), at("4c"))).to eq(true)
    expect(knight.reaches?(at("5e"), at("4d"))).to eq(false)
  end

  it "knows what a color attacks" do
    start = board(STANDARD)
    expect(start.attacked?(at("2d"), :white)).to eq(true)
    expect(start.attacked?(at("2d"), :black)).to eq(false)
    expect(start.attacked?(at("5h"), :black)).to eq(true)
  end

  it "looks past a piece that would leave and stops at one that would arrive" do
    line = board("4r4/9/9/9/9/9/9/9/4K4")
    expect(line.checked?(:black)).to eq(true)
    expect(line.checked?(:white)).to eq(false)
    expect(line.checked?(:black, filled: at("5e"))).to eq(false)
    expect(line.checked?(:black, ignore: at("5a"))).to eq(false)
    blocked = board("4r4/9/9/9/9/4P4/9/9/4K4")
    expect(blocked.checked?(:black)).to eq(false)
    expect(blocked.checked?(:black, ignore: at("5f"))).to eq(true)
  end
end
