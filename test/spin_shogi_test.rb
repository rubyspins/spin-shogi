# frozen_string_literal: true

require "spin_shogi"

puts "version=#{SpinShogi::VERSION}"
puts "init_count=#{SpinShogi.init_count}"

# How many games of this many moves there are.
def perft(position, depth)
  return 1 if depth == 0

  position.legal_moves.sum do |move|
    position.play!(move)
    games = perft(position, depth - 1)
    position.undo(move)
    games
  end
end

start = SpinShogi::Position.from_sfen(SpinShogi::Variant::STANDARD.start_sfen)
puts "perft=#{(1..3).map { |depth| perft(start, depth) }.join(" ")}"
puts "after_undo=#{start.sfen}"

%w[7g7f 3c3d 8h2b+ 3a2b B*5e].each do |usi|
  move = start.move_from_usi(usi)
  puts "#{usi}=#{move && start.play(move)}"
end
puts "sfen=#{start.sfen(6)}"
puts "checked=#{start.checked?}"
puts "illegal=#{start.play(start.move_from_usi("9c9e"))}"
puts "empty_square=#{start.move_from_usi("5d5c").inspect}"
puts "bad_usi=#{start.move_from_usi("hello").inspect}"
puts "bad_sfen=#{SpinShogi::Position.from_sfen("9/9 b - 1").inspect}"

mini = SpinShogi::Position.from_sfen(SpinShogi::Variant::MINISHOGI.start_sfen, SpinShogi::Variant::MINISHOGI)
puts "minishogi=#{mini.legal_moves.map(&:usi).sort.join(" ")}"

two_pawns = SpinShogi::Position.from_sfen("4k4/9/9/9/9/9/4P4/9/4K4 b P 1")
puts "foul=#{SpinShogi::Fouls.classify(two_pawns, two_pawns.move_from_usi("P*5e"))}"
puts "points=#{SpinShogi::Jishogi.new(start, :black).points}"
