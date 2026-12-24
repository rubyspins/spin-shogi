# frozen_string_literal: true

require_relative "board"
require_relative "hand"
require_relative "move"

module SpinShogi
  # A board, both hands and whose turn it is.
  class Position
    SFEN = /\A(?:sfen )?(\S+) ([bw]) (\S+)(?: [0-9]+)?\z/

    attr_reader :board
    attr_reader :color

    def initialize(board, color, black_hand, white_hand)
      @board = board
      @color = color
      @black_hand = black_hand
      @white_hand = white_hand
    end

    def variant = @board.variant

    def hand(color) = color == :black ? @black_hand : @white_hand

    def checked? = @board.checked?(@color)

    # Every legal move, unordered.
    def legal_moves = (board_moves + drops).select { |move| legal?(move) }

    def legal?(move)
      from = move.from
      from ? legal_board_move?(move, from) : legal_drop?(move)
    end

    # Whether a hand could make the move, whatever the rules say: the player's own piece, never
    # onto another of theirs, a drop onto an empty square, and a promotion only for a piece with
    # a promoted side.
    def possible?(move)
      to = move.to
      return false unless variant.include?(to) && move.color == @color

      from = move.from
      return possible_board_move?(move, from) if from

      !move.promote && free?(to) && hand(@color).count(move.type) > 0
    end

    # Whether the player's king could be taken after the move.
    def leaves_check?(move)
      from = move.from
      return @board.attacked?(move.to, Color.opposite(@color), ignore: from) if from && move.type == :king

      @board.checked?(@color, filled: move.to, ignore: from)
    end

    # The move a USI string means here, legal or not; nil when it cannot be read or leaves
    # an empty square.
    def move_from_usi(text)
      usi = UsiMove.parse(text)
      return nil unless usi

      from = usi.from
      if from
        piece = @board[from]
        piece && board_move(piece, from, usi.to, promote: usi.promote)
      else
        Move.new(@color, usi.drop, nil, usi.to, promote: usi.promote)
      end
    end

    # Plays a legal move and answers true; leaves the position alone otherwise.
    def play(move)
      return false unless legal?(move)

      play!(move)
      true
    end

    # Plays a move without checking the rules, for editors and imports. Never pass it a move
    # a client sent.
    def play!(move)
      from = move.from
      captured = move.captured
      if from
        piece = @board[from]
        @board[from] = nil
        @board[move.to] = move.promote ? piece.promoted : piece
        hand(@color).add(Piece.demote(captured)) if captured
      else
        hand(@color).take(move.type)
        @board[move.to] = Piece.of(@color, move.type)
      end
      @color = Color.opposite(@color)
    end

    # Takes back the last move played.
    def undo(move)
      @color = Color.opposite(@color)
      from = move.from
      captured = move.captured
      if from
        @board[from] = Piece.of(@color, move.type)
        @board[move.to] = captured ? Piece.of(Color.opposite(@color), captured) : nil
        hand(@color).take(Piece.demote(captured)) if captured
      else
        @board[move.to] = nil
        hand(@color).add(move.type)
      end
    end

    # The squares whose piece, of either color, reaches this one.
    def attackers(to)
      return [] unless variant.include?(to)

      @board.squares.select { |from| @board.reaches?(from, to) }
    end

    # Rearranges pieces in an editor, from a square or a hand to a square or a player's hand.
    # Two occupied squares swap. Answers false, changing nothing, when it makes no sense.
    #   edit(from: square, to: square)    edit(piece: held, to: square)
    #   edit(from: square, hand: :black)  edit(piece: held, hand: :black)
    def edit(from: nil, piece: nil, to: nil, hand: nil)
      return false if to && !variant.include?(to)

      lifted = from ? lift_from_board(from, to, hand) : lift_from_hand(piece, to, hand)
      return false unless lifted

      to ? @board[to] = lifted : hand(hand).add(Piece.demote(lifted.type))
      true
    end

    # Turns the piece on a square to the next one in the editor's cycle.
    def rotate(square)
      piece = @board[square]
      @board[square] = piece.rotate if piece
    end

    # How many pieces of each type are on the board and in both hands.
    def piece_counts
      counts = Piece::TYPES.to_h { |type| [type, @black_hand.held(type) + @white_hand.held(type)] }
      @board.squares.each do |square|
        piece = @board[square]
        counts[piece.type] += 1 if piece
      end
      counts
    end

    # How many pieces a full set has beyond these, counted unpromoted.
    def missing_counts
      missing = Piece::TYPES.to_h { |type| [type, Piece.in_set(type)] }
      piece_counts.each { |type, number| missing[Piece.demote(type)] -= number }
      missing
    end

    def sfen(ply = 1)
      hands = @black_hand.sfen(:black) + @white_hand.sfen(:white)
      hands = "-" if hands.empty?
      "#{@board.sfen} #{Color.sfen(@color)} #{hands} #{[ply, 1].max}"
    end

    # The position an SFEN describes, or nil. The "sfen" prefix and the move number are optional.
    def self.from_sfen(text, variant = Variant::STANDARD)
      fields = SFEN.match(text)
      return nil unless fields

      board = Board.from_sfen(fields[1], variant)
      black_hand = Hand.from_sfen(fields[3], :black, variant)
      white_hand = Hand.from_sfen(fields[3], :white, variant)
      return nil unless board && black_hand && white_hand

      new(board, fields[2] == "b" ? :black : :white, black_hand, white_hand)
    end

    # Whether this drop puts a second pawn on a file (二歩).
    def double_pawn?(move) = move.type == :pawn && @board.pawn_on_file?(@color, move.to.file)

    # Whether dropping this pawn checkmates (打ち歩詰め), which the rules forbid.
    def pawn_drop_mate?(move)
      return false unless move.drop? && move.type == :pawn

      defender = Color.opposite(move.color)
      king = move.to.neighbor(move.color == :black ? Direction::UP : Direction::DOWN)
      return false unless king && @board[king] == Piece.of(defender, :king)

      !king_escapes?(king, move) && !pawn_capturable?(king, move)
    end

    private

    def free?(square) = variant.include?(square) && @board.empty?(square)

    def own?(piece) = piece&.color == @color

    # Moves of the player's pieces as they go, legal or not.
    def board_moves
      moves = []
      @board.squares.each do |from|
        piece = @board[from]
        next unless own?(piece)

        @board.squares.each do |to|
          next unless @board.reaches?(from, to)

          move = board_move(piece, from, to)
          moves << move
          moves << move.promoting if piece.promotable?
        end
      end
      moves
    end

    def drops
      held = Piece::HAND_TYPES.reject { |type| hand(@color).count(type) == 0 }
      held.flat_map { |type| @board.squares.map { |to| Move.new(@color, type, nil, to) } }
    end

    # A promotion is part of what a move is.
    # :reek:BooleanParameter
    def board_move(piece, from, to, promote: false)
      Move.new(@color, piece.type, from, to, captured: @board[to]&.type, promote: promote)
    end

    def possible_board_move?(move, from)
      piece = @board[from]
      target = @board[move.to]
      return false unless own?(piece) && piece.type == move.type
      return false if own?(target) || target&.type != move.captured

      !move.promote || piece.promotable?
    end

    def legal_board_move?(move, from)
      to = move.to
      return false unless variant.include?(to) && possible_board_move?(move, from) && @board.reaches?(from, to)
      return false if move.promote && !variant.promotes?(@color, from, to)
      return false if !move.promote && variant.dead_rank?(@color, move.type, to.rank)

      !leaves_check?(move)
    end

    # Dropping a king passes this and possible? does not: see Hand#count.
    def legal_drop?(move)
      return false if move.promote || move.color != @color || hand(@color).count(move.type) == 0
      return false unless free?(move.to)
      return false if variant.dead_rank?(@color, move.type, move.to.rank) || double_pawn?(move)

      !leaves_check?(move) && !pawn_drop_mate?(move)
    end

    # Takes an editor's piece off its square, leaving there what stood on `to`.
    def lift_from_board(from, to, hand)
      piece = @board[from]
      return nil if piece.nil? || from == to || (hand && piece.type == :king)

      @board[from] = to ? @board[to] : nil
      piece
    end

    def lift_from_hand(piece, to, hand)
      return nil if piece.nil? || hand(piece.color).count(piece.type) == 0
      return nil if to ? !@board.empty?(to) : piece.color == hand

      hand(piece.color).take(piece.type)
      piece
    end

    def king_escapes?(king, drop)
      (0...8).any? do |direction|
        square = king.neighbor(direction)
        next false unless square && variant.include?(square)

        @board[square]&.color != Color.opposite(drop.color) &&
          !@board.attacked?(square, drop.color, filled: drop.to)
      end
    end

    def pawn_capturable?(king, drop)
      defender = Color.opposite(drop.color)
      @board.squares.any? do |from|
        from != king && @board[from]&.color == defender && @board.reaches?(from, drop.to) &&
          !@board.checked?(defender, filled: drop.to, ignore: from)
      end
    end
  end
end
