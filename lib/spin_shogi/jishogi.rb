# frozen_string_literal: true

require_relative "position"

module SpinShogi
  # Points for the entering-king rules (持将棋, 入玉宣言), for one player.
  class Jishogi
    def initialize(position, color)
      @position = position
      @color = color
    end

    # Every piece but the king: 5 for a bishop or rook, 1 for the rest. White, who gives the
    # handicap, also gets the pieces missing from the set.
    def points = pieces.sum { |piece| worth(piece.type) } + reserve

    # The same, counting only board pieces inside the promotion zone.
    def declaration_points = invaders.sum { |piece| worth(piece.type) } + reserve

    # What declaring now brings: :win, :lose or :draw.
    def judge(rule)
      return :lose unless can_declare?

      points = declaration_points
      if rule == :general27
        return (if points >= (@color == :black ? 28 : 27)
                  :win
                else
                  :lose
                end)
      end
      return :win if points >= 31

      points >= 24 ? :draw : :lose
    end

    private

    def can_declare?
      king = @position.board.king(@color)
      return false unless king && @position.color == @color

      zone?(king) && !@position.checked? && invaders.length >= 10
    end

    def zone?(square) = @position.variant.promotion_zone?(@color, square.rank)

    def pieces = on(@position.board.squares)

    def invaders = on(@position.board.squares.select { |square| zone?(square) })

    def on(squares)
      squares.filter_map { |square| @position.board[square] }
        .select { |piece| piece.color == @color && piece.type != :king }
    end

    # Points outside the board: the hand and, for white, the missing pieces.
    def reserve
      hand = @position.hand(@color)
      missing = @position.missing_counts
      Piece::HAND_TYPES.sum do |type|
        number = hand.count(type)
        number += missing[type].to_i if @color == :white
        number * worth(type)
      end
    end

    def worth(type) = %i[bishop rook].include?(Piece.demote(type)) ? 5 : 1
  end
end
