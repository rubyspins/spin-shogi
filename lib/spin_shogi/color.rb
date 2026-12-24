# frozen_string_literal: true

module SpinShogi
  # The two players: :black moves first (先手), :white second (後手).
  module Color
    def self.opposite(color) = color == :black ? :white : :black

    def self.sfen(color) = color == :black ? "b" : "w"
  end
end
