# frozen_string_literal: true

require "spin_spec/autorun"
require "json"
require_relative "../lib/spin_shogi"

# Helpers for every group here.
module MinishogiHelpers
  MINI = SpinShogi::Variant::MINISHOGI
  PERFT = JSON.parse(File.read(File.join(__dir__, "fixtures/minishogi-perft.json")))

  def mini(sfen) = SpinShogi::Position.from_sfen(sfen, SpinShogi::Variant::MINISHOGI)
  def moves(sfen) = mini(sfen).legal_moves.map(&:usi)

  # How many games of this many moves there are.
  def perft(position, depth)
    return 1 if depth == 0

    position.legal_moves.sum do |move|
      position.play!(move)
      games = perft(position, depth - 1)
      position.undo(move)
      games
    end
  end
end
include MinishogiHelpers

describe SpinShogi::Variant do
  it "has a name" do
    expect(SpinShogi::Variant.named("standard")).to eq(SpinShogi::Variant::STANDARD)
    expect(SpinShogi::Variant.named("minishogi")).to eq(MINI)
    expect(SpinShogi::Variant.named("chess")).to be_nil
  end

  it "lists its squares from the top left" do
    expect(SpinShogi::Variant::STANDARD.squares).to eq(SpinShogi::Square::ALL)
    expect(MINI.squares.length).to eq(25)
    expect(MINI.squares.first.usi).to eq("5a")
    expect(MINI.squares.last.usi).to eq("1e")
  end

  it "knows the promotion zone and the ranks a piece cannot leave" do
    standard = SpinShogi::Variant::STANDARD
    expect(standard.promotion_zone?(:white, 7)).to eq(true)
    expect(standard.promotion_zone?(:white, 6)).to eq(false)
    expect(standard.dead_rank?(:white, :knight, 8)).to eq(true)
    expect(standard.dead_rank?(:white, :knight, 7)).to eq(false)
    expect(MINI.promotion_zone?(:white, 5)).to eq(true)
    expect(MINI.promotion_zone?(:white, 4)).to eq(false)
  end
end

describe "minishogi" do
  it "starts on a 5x5 board" do
    expect(mini(MINI.start_sfen).sfen).to eq(MINI.start_sfen)
    expect(moves(MINI.start_sfen).length).to eq(14)
    expect(moves(MINI.start_sfen)).to include("1e1b")
  end

  it "refuses other boards and pieces it does not have" do
    expect(mini(SpinShogi::Variant::STANDARD.start_sfen)).to be_nil
    expect(SpinShogi::Position.from_sfen(MINI.start_sfen)).to be_nil
    expect(mini("rbsgk/4p/5/P4/KGSBL b - 1")).to be_nil
    expect(mini("rbsgk/4p/5/P4/KGSB1 b N 1")).to be_nil
    expect(mini("rbsgk/4p/5/P4/KGSB1 b R 1").sfen).to eq("rbsgk/4p/5/P4/KGSB1 b R 1")
  end

  it "keeps moves on its board" do
    start = mini(MINI.start_sfen)
    expect(start.legal?(start.move_from_usi("1e1f"))).to eq(false)
  end

  it "promotes on the far rank only" do
    expect(moves("4k/5/2S2/5/K4 b - 1")).to include("3c3b")
    expect(moves("4k/5/2S2/5/K4 b - 1")).not_to include("3c3b+")
    expect(moves("4k/2S2/5/5/K4 b - 1")).to include("3b3a+")
    expect(moves("4k/2S2/5/5/K4 b - 1")).to include("3b3a")
  end

  it "treats pawns as on the large board" do
    far = moves("k4/2P2/5/5/4K b P 1")
    expect(far).to include("3b3a+")
    expect(far).not_to include("3b3a")
    expect(far).not_to include("P*4a")
    expect(moves("k4/5/5/2P2/4K b P 1")).not_to include("P*3b")
    expect(moves("k4/5/5/2P2/4K b P 1")).to include("P*2b")
    expect(moves("4k/2S2/3G1/5/K4 b P 1")).not_to include("P*1b")
    expect(moves("4k/5/3G1/5/K4 b P 1")).to include("P*1b")
  end

  it "has no attackers outside the board" do
    start = mini(MINI.start_sfen)
    expect(start.attackers(SpinShogi::Square.from_usi("5d")).map(&:usi)).to contain_exactly("5a", "5e", "4e")
    expect(start.attackers(SpinShogi::Square.from_usi("4f"))).to eq([])
  end

  it "has as many games as Fairy-Stockfish counts" do
    expect(PERFT["sfen"]).to eq(MINI.start_sfen)
    (1..3).each { |depth| expect(perft(mini(MINI.start_sfen), depth)).to eq(PERFT["perft"][depth.to_s]) }
  end
end
