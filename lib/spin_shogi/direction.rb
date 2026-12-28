# frozen_string_literal: true

module SpinShogi
  # The twelve ways a piece can move, seen from black's side: up is towards white.
  module Direction
    UP = 0
    DOWN = 1
    LEFT = 2
    RIGHT = 3
    LEFT_UP = 4
    RIGHT_UP = 5
    LEFT_DOWN = 6
    RIGHT_DOWN = 7
    LEFT_UP_KNIGHT = 8
    RIGHT_UP_KNIGHT = 9
    LEFT_DOWN_KNIGHT = 10
    RIGHT_DOWN_KNIGHT = 11

    COUNT = 12
    STRAIGHT = [UP, DOWN, LEFT, RIGHT].freeze
    DIAGONAL = [LEFT_UP, RIGHT_UP, LEFT_DOWN, RIGHT_DOWN].freeze

    # Columns to the right and rows down, per direction.
    DX = [0, 0, -1, 1, -1, 1, -1, 1, -1, 1, -1, 1].freeze
    DY = [-1, 1, 0, 0, -1, -1, 1, 1, -2, -2, 2, 2].freeze

    # The direction for the signs of a distance, read as a 3x3 grid: up-left first, then along the row.
    COMPASS = { 0 => LEFT_UP, 1 => UP, 2 => RIGHT_UP, 3 => LEFT, 5 => RIGHT, 6 => LEFT_DOWN, 7 => DOWN, 8 => RIGHT_DOWN }.freeze
    KNIGHT_COMPASS = { 0 => LEFT_UP_KNIGHT, 2 => RIGHT_UP_KNIGHT, 6 => LEFT_DOWN_KNIGHT, 8 => RIGHT_DOWN_KNIGHT }.freeze

    REVERSE = [DOWN, UP, RIGHT, LEFT, RIGHT_DOWN, LEFT_DOWN, RIGHT_UP, LEFT_UP,
               RIGHT_DOWN_KNIGHT, LEFT_DOWN_KNIGHT, RIGHT_UP_KNIGHT, LEFT_UP_KNIGHT].freeze

    # The same move made by the other player.
    MIRROR = [DOWN, UP, LEFT, RIGHT, LEFT_DOWN, RIGHT_DOWN, LEFT_UP, RIGHT_UP,
              LEFT_DOWN_KNIGHT, RIGHT_DOWN_KNIGHT, LEFT_UP_KNIGHT, RIGHT_UP_KNIGHT].freeze
  end
end
