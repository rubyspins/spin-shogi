# frozen_string_literal: true

require "spin_spec/autorun"
require_relative "../lib/spin_shogi"

describe SpinShogi::Color do
  it "knows the other player and the SFEN letter" do
    expect(SpinShogi::Color.opposite(:black)).to eq(:white)
    expect(SpinShogi::Color.opposite(:white)).to eq(:black)
    expect(SpinShogi::Color.sfen(:black) + SpinShogi::Color.sfen(:white)).to eq("bw")
  end
end

describe SpinShogi::Direction do
  it "reverses and mirrors back to itself" do
    SpinShogi::Direction::COUNT.times do |direction|
      expect(SpinShogi::Direction::REVERSE[SpinShogi::Direction::REVERSE[direction]]).to eq(direction)
      expect(SpinShogi::Direction::MIRROR[SpinShogi::Direction::MIRROR[direction]]).to eq(direction)
    end
  end
end

describe SpinShogi::Piece do
  it "exists once" do
    expect(SpinShogi::Piece.from_sfen("P")).to equal(SpinShogi::Piece.of(:black, :pawn))
  end

  it "round-trips every piece through SFEN" do
    %i[black white].each do |color|
      SpinShogi::Piece::TYPES.each do |type|
        piece = SpinShogi::Piece.of(color, type)
        expect(piece.color).to eq(color)
        expect(piece.type).to eq(type)
        expect(SpinShogi::Piece.from_sfen(piece.sfen)).to eq(piece)
      end
    end
  end

  it "refuses text that is no piece" do
    ["+K", "+G", "X", "", "+", "PP", "+PP"].each do |text|
      expect(SpinShogi::Piece.from_sfen(text)).to be_nil
    end
  end

  it "promotes and demotes" do
    expect(SpinShogi::Piece.of(:black, :pawn).promoted).to eq(SpinShogi::Piece.of(:black, :promPawn))
    expect(SpinShogi::Piece.of(:white, :horse).unpromoted).to eq(SpinShogi::Piece.of(:white, :bishop))
    expect(SpinShogi::Piece.of(:black, :pawn).promotable?).to eq(true)
    %i[gold king horse].each { |type| expect(SpinShogi::Piece.of(:black, type).promotable?).to eq(false) }
  end

  it "cycles in the editor: 歩, と, then the other player's" do
    pawn = SpinShogi::Piece.of(:black, :pawn)
    expect(pawn.rotate.sfen).to eq("+P")
    expect(pawn.rotate.rotate.sfen).to eq("p")
    expect(pawn.rotate.rotate.rotate.sfen).to eq("+p")
    expect(pawn.rotate.rotate.rotate.rotate).to eq(pawn)
    expect(SpinShogi::Piece.of(:black, :gold).rotate.sfen).to eq("g")
  end

  def reaches(sfen)
    piece = SpinShogi::Piece.from_sfen(sfen)
    (0...SpinShogi::Direction::COUNT).map { |direction| piece.reach(direction) }
  end

  it "reaches as its type and color say" do
    # up down left right, the diagonals from left-up, the knight jumps from left-up
    expect(reaches("P")).to eq([1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    expect(reaches("p")).to eq([0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    expect(reaches("L")).to eq([8, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
    expect(reaches("n")).to eq([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1])
    expect(reaches("s")).to eq([0, 1, 0, 0, 1, 1, 1, 1, 0, 0, 0, 0])
    expect(reaches("g")).to eq([1, 1, 1, 1, 0, 0, 1, 1, 0, 0, 0, 0])
    expect(reaches("+N")).to eq([1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0])
    expect(reaches("K")).to eq([1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0])
    expect(reaches("+B")).to eq([1, 1, 1, 1, 8, 8, 8, 8, 0, 0, 0, 0])
    expect(reaches("+r")).to eq([8, 8, 8, 8, 1, 1, 1, 1, 0, 0, 0, 0])
  end
end

describe SpinShogi::Square do
  it "knows its place" do
    square = SpinShogi::Square.at(7, 7)
    expect(square.index).to eq(56)
    expect(square.usi).to eq("7g")
    expect(SpinShogi::Square::ALL[0].usi).to eq("9a")
    expect(SpinShogi::Square::ALL[80].usi).to eq("1i")
  end

  it "does not exist off the board" do
    [[0, 1], [10, 9], [1, 0], [1, 10]].each do |file, rank|
      expect(SpinShogi::Square.at(file, rank)).to be_nil
    end
  end

  it "round-trips through USI" do
    SpinShogi::Square::ALL.each { |square| expect(SpinShogi::Square.from_usi(square.usi)).to eq(square) }
  end

  it "reads two characters of USI and ignores the rest" do
    expect(SpinShogi::Square.from_usi("7g7f")).to eq(SpinShogi::Square.at(7, 7))
    ["0a", "7j", "7", "", "ag"].each { |text| expect(SpinShogi::Square.from_usi(text)).to be_nil }
  end

  it "finds neighbours inside the board" do
    centre = SpinShogi::Square.at(5, 5)
    expect(centre.neighbor(SpinShogi::Direction::UP)).to eq(SpinShogi::Square.at(5, 4))
    expect(centre.neighbor(SpinShogi::Direction::LEFT_UP_KNIGHT)).to eq(SpinShogi::Square.at(6, 3))
    expect(SpinShogi::Square.at(9, 1).neighbor(SpinShogi::Direction::LEFT)).to be_nil
    expect(SpinShogi::Square.at(9, 1).neighbor(SpinShogi::Direction::UP)).to be_nil
  end

  it "finds the direction to every square a piece could reach" do
    centre = SpinShogi::Square.at(5, 5)
    SpinShogi::Direction::COUNT.times do |direction|
      expect(centre.direction_to(centre.neighbor(direction))).to eq(direction)
    end
    expect(centre.direction_to(SpinShogi::Square.at(5, 2))).to eq(SpinShogi::Direction::UP)
    expect(centre.direction_to(SpinShogi::Square.at(3, 7))).to eq(SpinShogi::Direction::RIGHT_DOWN)
    expect(centre.direction_to(centre)).to be_nil
    expect(centre.direction_to(SpinShogi::Square.at(3, 8))).to be_nil
  end
end

describe SpinShogi::Move do
  let(:pawn_push) { SpinShogi::Move.new(:black, :pawn, SpinShogi::Square.at(7, 7), SpinShogi::Square.at(7, 6)) }

  it "writes USI" do
    expect(pawn_push.usi).to eq("7g7f")
    expect(pawn_push.promoting.usi).to eq("7g7f+")
    expect(SpinShogi::Move.new(:white, :pawn, nil, SpinShogi::Square.at(5, 3)).usi).to eq("P*5c")
  end

  it "compares every field" do
    same = SpinShogi::Move.new(:black, :pawn, SpinShogi::Square.at(7, 7), SpinShogi::Square.at(7, 6))
    capture = SpinShogi::Move.new(:black, :pawn, SpinShogi::Square.at(7, 7), SpinShogi::Square.at(7, 6), captured: :pawn)
    expect(pawn_push == same).to eq(true)
    expect(pawn_push == capture).to eq(false)
    expect(pawn_push == pawn_push.promoting).to eq(false)
    expect(pawn_push == SpinShogi::Move.new(:black, :pawn, nil, SpinShogi::Square.at(7, 6))).to eq(false)
  end
end

describe SpinShogi::UsiMove do
  it "reads board moves and ignores what follows" do
    move = SpinShogi::UsiMove.parse("7g7f99")
    expect(move.from).to eq(SpinShogi::Square.at(7, 7))
    expect(move.to).to eq(SpinShogi::Square.at(7, 6))
    expect(move.promote).to eq(false)
    expect(SpinShogi::UsiMove.parse("7g7f+").promote).to eq(true)
  end

  it "reads drops in either case, of any piece" do
    expect(SpinShogi::UsiMove.parse("P*5e").drop).to eq(:pawn)
    expect(SpinShogi::UsiMove.parse("p*5e").drop).to eq(:pawn)
    expect(SpinShogi::UsiMove.parse("K*5e").drop).to eq(:king)
    expect(SpinShogi::UsiMove.parse("P*5e").from).to be_nil
  end

  it "refuses the rest" do
    ["7g7", "0g7f", "+*5e", "77*5e", ""].each { |text| expect(SpinShogi::UsiMove.parse(text)).to be_nil }
  end
end
