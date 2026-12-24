# frozen_string_literal: true

require_relative "piece"
require_relative "variant"

module SpinShogi
  # The pieces a player holds for dropping.
  class Hand
    def initialize
      @counts = Array.new(Piece::HAND_TYPES.length, 0)
    end

    # A piece that cannot be held counts as -1: tsshogi reads NaN there, so "is it zero?" is
    # false for a king too. Play without rules can leave a debt, which reads as zero.
    def count(type)
      index = Piece::HAND_TYPES.index(type)
      index ? [@counts[index], 0].max : -1
    end

    # The count, with 0 for a piece that cannot be held.
    def held(type) = [count(type), 0].max

    def add(type, number = 1)
      index = Piece::HAND_TYPES.index(type)
      @counts[index] += number if index
    end

    def take(type) = add(type, -1)

    # Strongest pieces first: "R3P", or "" when empty.
    def sfen(color)
      text = +""
      Piece::HAND_TYPES.reverse_each do |type|
        number = count(type)
        next if number == 0

        text << number.to_s if number > 1
        text << Piece.of(color, type).sfen
      end
      text
    end

    # One player's pieces from an SFEN field such as "R3Pb", or nil when it is malformed.
    def self.from_sfen(text, color, variant)
      hand = new
      return hand if text == "-"
      return nil unless text.match?(/\A(?:[0-9]{0,2}[PLNSGBRplnsgbr])+\z/)

      number = ""
      text.each_char do |char|
        if "0123456789".include?(char)
          number += char
          next
        end
        piece = Piece.from_sfen(char)
        return nil unless variant.piece?(piece)

        hand.add(piece.type, number.empty? ? 1 : number.to_i) if piece.color == color
        number = ""
      end
      hand
    end
  end
end
