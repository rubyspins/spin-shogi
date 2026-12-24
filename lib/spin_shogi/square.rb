# frozen_string_literal: true

require_relative "direction"

module SpinShogi
  # One of the 81 squares. Files count from the right and ranks from the top, both from 1.
  # Each square exists once and knows its neighbours: Square.at(7, 7).
  class Square
    SIZE = 9
    RANKS = "abcdefghi"

    attr_reader :file
    attr_reader :rank
    attr_reader :index
    attr_reader :usi

    def initialize(index)
      @index = index
      @file = SIZE - index % SIZE
      @rank = index / SIZE + 1
      @usi = "#{@file}#{RANKS[@rank - 1]}"
    end

    # The next square in a direction, or nil past the edge.
    def neighbor(direction)
      Square.at(@file - Direction::DX[direction], @rank + Direction::DY[direction])
    end

    # The direction to another square, or nil when no piece could go there in one move.
    def direction_to(other)
      dx = @file - other.file
      dy = other.rank - @rank
      signs = ((dy <=> 0) * 3) + (dx <=> 0) + 4
      return Direction::COMPASS[signs] if dx == 0 || dy == 0 || dx.abs == dy.abs

      Direction::KNIGHT_COMPASS[signs] if dx.abs == 1 && dy.abs == 2
    end

    def self.at(file, rank)
      return nil if file < 1 || file > SIZE || rank < 1 || rank > SIZE

      ALL[(rank - 1) * SIZE + SIZE - file]
    end

    # Reads the first two characters ("7g") and ignores the rest, as tsshogi does.
    def self.from_usi(text)
      return nil if text.length < 2

      rank = RANKS.index(text[1])
      rank && at(text[0].to_i, rank + 1)
    end

    ALL = Array.new(SIZE * SIZE) { |index| new(index) }.freeze
  end
end
