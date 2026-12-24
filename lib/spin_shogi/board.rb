# frozen_string_literal: true

require_relative "variant"

module SpinShogi
  # The squares and the pieces on them.
  class Board
    attr_reader :variant

    def initialize(variant = Variant::STANDARD)
      @variant = variant
      @pieces = Array.new(Square::ALL.length)
    end

    def [](square) = @pieces[square.index]

    def []=(square, piece)
      @pieces[square.index] = piece
    end

    def empty?(square) = @pieces[square.index].nil?

    def squares = @variant.squares

    def king(color)
      king = Piece.of(color, :king)
      squares.find { |square| self[square] == king }
    end

    # Whether the file holds an unpromoted pawn of this color.
    def pawn_on_file?(color, file)
      pawn = Piece.of(color, :pawn)
      squares.any? { |square| square.file == file && self[square] == pawn }
    end

    # Whether the piece on `from` reaches `to` with nothing in between.
    def reaches?(from, to)
      piece = self[from]
      direction = from.direction_to(to)
      return false unless piece && direction

      reach = piece.reach(direction)
      square = from.neighbor(direction)
      while square && reach > 0
        return true if square == to
        return false if self[square]

        square = square.neighbor(direction)
        reach -= 1
      end
      false
    end

    # Whether a piece of this color attacks the square. `filled` blocks lines as if a piece
    # stood there; `ignore` lets them through as if its piece had left.
    def attacked?(target, color, filled: nil, ignore: nil)
      (0...Direction::COUNT).any? { |direction| attacked_along?(direction, target, color, filled, ignore) }
    end

    def checked?(color, filled: nil, ignore: nil)
      square = king(color)
      square ? attacked?(square, Color.opposite(color), filled: filled, ignore: ignore) : false
    end

    def sfen
      (1..@variant.ranks).map { |rank| rank_sfen(rank) }.join("/")
    end

    # The board an SFEN field describes, or nil.
    def self.from_sfen(sfen, variant = Variant::STANDARD)
      rows = sfen.split("/", -1)
      return nil unless rows.length == variant.ranks

      board = new(variant)
      rows.each_with_index do |row, index|
        return nil unless board.place_row(row, index + 1)
      end
      board
    end

    # Fills one rank from its SFEN; false when it is malformed or has the wrong length.
    def place_row(row, rank)
      file = @variant.files
      row.scan(/[1-9]|\+?[^1-9]/) do |token|
        empty = token.to_i
        if empty > 0
          file -= empty
        else
          piece = Piece.from_sfen(token)
          return false unless piece && file > 0 && @variant.piece?(piece)

          self[Square.at(file, rank)] = piece
          file -= 1
        end
      end
      file == 0
    end

    private

    # Whether the first piece in this direction from the target attacks it.
    def attacked_along?(direction, target, color, filled, ignore)
      distance = 1
      square = target.neighbor(direction)
      while square && @variant.include?(square) && square != filled
        piece = self[square]
        return piece.color == color && distance <= piece.reach(Direction::REVERSE[direction]) if piece && square != ignore

        distance += 1
        square = square.neighbor(direction)
      end
      false
    end

    def rank_sfen(rank)
      text = +""
      empty = 0
      @variant.files.downto(1) do |file|
        piece = self[Square.at(file, rank)]
        if piece
          text << empty.to_s if empty > 0
          text << piece.sfen
          empty = 0
        else
          empty += 1
        end
      end
      text << empty.to_s if empty > 0
      text
    end
  end
end
