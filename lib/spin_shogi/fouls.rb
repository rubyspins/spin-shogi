# frozen_string_literal: true

require_relative "position"

module SpinShogi
  # Fouls (反則) in unassisted play, where a player may make any move a hand could make on a
  # real board and the opponent has to notice that it broke a rule.
  module Fouls
    # The rule a possible move (Position#possible?) breaks, or :none. When it breaks several,
    # the one a player sees first on the board.
    def self.classify(position, move)
      from = move.from
      from ? classify_board_move(position, move, from) : classify_drop(position, move)
    end

    # Taking the king, which only an earlier foul can allow.
    def self.captures_king?(move) = move.captured == :king

    def self.classify_board_move(position, move, from)
      variant = position.variant
      color = position.color
      to = move.to
      return :impossible_movement unless position.board.reaches?(from, to) # 動けない所へ
      return :illegal_promotion if move.promote && !variant.promotes?(color, from, to)
      return :dead_piece if !move.promote && variant.dead_rank?(color, move.type, to.rank) # 行き所のない駒

      position.leaves_check?(move) ? :self_check : :none # 王手放置・自殺手
    end

    def self.classify_drop(position, move)
      return :dead_piece if position.variant.dead_rank?(position.color, move.type, move.to.rank)
      return :nifu if position.double_pawn?(move)
      return :self_check if position.leaves_check?(move)

      position.pawn_drop_mate?(move) ? :pawn_drop_mate : :none # 打ち歩詰め
    end

    private_class_method :classify_board_move, :classify_drop
  end
end
