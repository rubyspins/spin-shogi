# frozen_string_literal: true

# The rules of shogi: pieces, boards, positions and moves. No I/O, clock or threads.
module SpinShogi
  VERSION = "0.1.0"

  @init_count = (@init_count || 0) + 1

  def self.init_count
    @init_count
  end
end

require_relative "spin_shogi/position"
require_relative "spin_shogi/jishogi"
require_relative "spin_shogi/fouls"
