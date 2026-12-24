# frozen_string_literal: true

require_relative "piece"
require_relative "square"

module SpinShogi
  # A board size with its rules. A smaller board uses the low files and ranks of the 9x9 one.
  class Variant
    attr_reader :name
    attr_reader :files
    attr_reader :ranks
    attr_reader :promotion_ranks
    attr_reader :start_sfen
    attr_reader :squares

    def initialize(name, size, promotion_ranks, start_sfen, absent)
      @name = name
      @files = size
      @ranks = size
      @promotion_ranks = promotion_ranks
      @start_sfen = start_sfen
      @absent = absent
      @squares = Square::ALL.select { |square| include?(square) }
    end

    def include?(square) = square.file <= @files && square.rank <= @ranks

    def piece?(piece) = !@absent.include?(piece.type)

    def promotion_zone?(color, rank)
      color == :black ? rank <= @promotion_ranks : rank > @ranks - @promotion_ranks
    end

    # Whether a piece going between these squares may promote.
    def promotes?(color, from, to) = promotion_zone?(color, from.rank) || promotion_zone?(color, to.rank)

    # Ranks where an unpromoted pawn, lance or knight could never move again.
    def dead_rank?(color, type, rank)
      ahead = color == :black ? rank - 1 : @ranks - rank
      case type
      when :pawn, :lance then ahead == 0
      when :knight then ahead < 2
      else false
      end
    end

    STANDARD = new("standard", 9, 3,
      "lnsgkgsnl/1r5b1/ppppppppp/9/9/9/PPPPPPPPP/1B5R1/LNSGKGSNL b - 1", [])
    # 5五将棋: a king, gold, silver, bishop, rook and pawn a side.
    MINISHOGI = new("minishogi", 5, 1, "rbsgk/4p/5/P4/KGSBR b - 1",
      %i[lance knight promLance promKnight])

    def self.named(name)
      case name
      when "standard" then STANDARD
      when "minishogi" then MINISHOGI
      end
    end
  end
end
