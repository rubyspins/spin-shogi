# frozen_string_literal: true

require_relative "color"
require_relative "direction"

module SpinShogi
  # One of the 28 pieces. Each exists once, so pieces compare by identity and a board
  # only holds references: Piece.of(:black, :pawn).
  class Piece
    # Names as SFEN tools spell them.
    TYPES = %i[pawn lance knight silver gold bishop rook king
               promPawn promLance promKnight promSilver horse dragon].freeze
    HAND_TYPES = %i[pawn lance knight silver gold bishop rook].freeze
    LETTERS = %w[P L N S G B R K +P +L +N +S +B +R].freeze

    FAR = 8 # A sliding piece can cross the whole board.
    GOLD_STEPS = (Direction::STRAIGHT + [Direction::LEFT_UP, Direction::RIGHT_UP]).freeze

    attr_reader :color
    attr_reader :type
    attr_reader :sfen

    def initialize(color, type)
      letter = LETTERS[TYPES.index(type)]
      @color = color
      @type = type
      @sfen = color == :black ? letter : letter.downcase
      @reach = Array.new(Direction::COUNT, 0)
      steps.each { |direction| @reach[facing(direction)] = 1 }
      slides.each { |direction| @reach[facing(direction)] = FAR }
    end

    # How many squares the piece can go in a direction: 0, 1 or FAR.
    def reach(direction) = @reach[direction]

    def promotable? = Piece.promote(@type) != @type

    def promoted = Piece.of(@color, Piece.promote(@type))

    def unpromoted = Piece.of(@color, Piece.demote(@type))

    # The next piece in the editor's cycle: 歩, と, then the same for the other player.
    def rotate
      return promoted if promotable?

      Piece.of(Color.opposite(@color), Piece.demote(@type))
    end

    def self.promote(type)
      case type
      when :pawn then :promPawn
      when :lance then :promLance
      when :knight then :promKnight
      when :silver then :promSilver
      when :bishop then :horse
      when :rook then :dragon
      else type
      end
    end

    def self.demote(type)
      case type
      when :promPawn then :pawn
      when :promLance then :lance
      when :promKnight then :knight
      when :promSilver then :silver
      when :horse then :bishop
      when :dragon then :rook
      else type
      end
    end

    # How many a full standard set has.
    def self.in_set(type)
      case type
      when :pawn then 18
      when :lance, :knight, :silver, :gold then 4
      when :bishop, :rook, :king then 2
      else 0
      end
    end

    def self.of(color, type)
      index = TYPES.index(type)
      color == :black ? BLACK[index] : WHITE[index]
    end

    # The piece written as "P" or "+b", or nil.
    def self.from_sfen(text) = BY_SFEN[text]

    def facing(direction) = @color == :black ? direction : Direction::MIRROR[direction]

    def steps
      case @type
      when :pawn then [Direction::UP]
      when :knight then [Direction::LEFT_UP_KNIGHT, Direction::RIGHT_UP_KNIGHT]
      when :silver then [Direction::UP] + Direction::DIAGONAL
      when :king then Direction::STRAIGHT + Direction::DIAGONAL
      when :horse then Direction::STRAIGHT
      when :dragon then Direction::DIAGONAL
      when :lance, :bishop, :rook then []
      else GOLD_STEPS
      end
    end

    def slides
      case @type
      when :lance then [Direction::UP]
      when :bishop, :horse then Direction::DIAGONAL
      when :rook, :dragon then Direction::STRAIGHT
      else []
      end
    end

    private :facing, :steps, :slides

    BLACK = TYPES.map { |type| new(:black, type) }.freeze
    WHITE = TYPES.map { |type| new(:white, type) }.freeze
    BY_SFEN = (BLACK + WHITE).to_h { |piece| [piece.sfen, piece] }.freeze
  end
end
