# frozen_string_literal: true

require_relative "piece"
require_relative "square"

module SpinShogi
  # A piece going from one square to another, or dropped from the hand when `from` is nil.
  class Move
    attr_reader :color
    attr_reader :type
    attr_reader :from
    attr_reader :to
    attr_reader :captured
    attr_reader :promote

    # A promotion is part of what a move is.
    # :reek:LongParameterList :reek:BooleanParameter
    def initialize(color, type, from, to, captured: nil, promote: false)
      @color = color
      @type = type
      @from = from
      @to = to
      @captured = captured
      @promote = promote
    end

    def drop? = @from.nil?

    def promoting = Move.new(@color, @type, @from, @to, captured: @captured, promote: true)

    def usi
      from = @from
      origin = from ? from.usi : "#{Piece.of(:black, @type).sfen}*"
      "#{origin}#{@to.usi}#{"+" if @promote}"
    end

    def ==(other)
      @color == other.color && @type == other.type && @from == other.from && @to == other.to &&
        @captured == other.captured && @promote == other.promote
    end
  end

  # What a USI move says before it meets a position: "7g7f+" or "P*5e".
  class UsiMove
    attr_reader :from
    attr_reader :drop
    attr_reader :to
    attr_reader :promote

    def initialize(from, drop, to, promote)
      @from = from
      @drop = drop
      @to = to
      @promote = promote
    end

    # Text after the move is ignored, as tsshogi does.
    def self.parse(text)
      return nil if text.length < 4

      to = Square.from_usi(text[2, 2])
      return nil unless to

      promote = text[4] == "+"
      if text[1] == "*"
        piece = Piece.from_sfen(text[0])
        piece && new(nil, piece.type, to, promote)
      else
        from = Square.from_usi(text)
        from && new(from, nil, to, promote)
      end
    end
  end
end
