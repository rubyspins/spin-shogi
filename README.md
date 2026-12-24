# SpinShogi

The rules of shogi: boards, hands, legal moves, SFEN and USI, minishogi, fouls and jishogi.
The same code runs on CRuby and compiles to a native binary with
[Spinel](https://github.com/matz/spinel). No dependencies, no I/O.

```ruby
require "spin_shogi"

position = SpinShogi::Position.from_sfen(SpinShogi::Variant::STANDARD.start_sfen)
position.legal_moves.length                      # => 30
position.play(position.move_from_usi("7g7f"))    # => true
position.sfen(2)                                 # => "lnsgkgsnl/1r5b1/ppppppppp/9/9/2P6/PP1PPPPPP/1B5R1/LNSGKGSNL w - 2"
```

Not on RubyGems yet. Until then:

```ruby
gem "spin-shogi", github: "rubyspins/spin-shogi"
```

## Positions and moves

- `Position.from_sfen(text, variant = Variant::STANDARD)` answers nil for text it cannot read.
- `move_from_usi(text)` reads `7g7f`, `8h2b+` and `P*5e`. It answers nil for bad text or a move
  from an empty square, and does not check the rules.
- `legal?(move)`, `legal_moves` and `play(move)` follow every rule, 二歩 and 打ち歩詰め included.
  `play` answers false and changes nothing when the move is illegal.
- `play!(move)` skips the rules, for imports and editors. `undo(move)` takes the last move back.
- `checked?`, `attackers(square)`, `hand(color)`, `board[square]`, `piece_counts` and `missing_counts`.
- `edit(...)` and `rotate(square)` rearrange pieces, for a position editor.

Colors are `:black` (先手) and `:white` (後手). Pieces and squares exist once each, as
`Piece.of(:black, :pawn)` and `Square.at(7, 7)`.

## Minishogi

```ruby
mini = SpinShogi::Variant::MINISHOGI
SpinShogi::Position.from_sfen(mini.start_sfen, mini).legal_moves.length   # => 14
```

## Fouls

For play without help, where a player may make any move a hand could make and the opponent has
to notice a broken rule:

```ruby
position.possible?(move)                       # a hand could make it
SpinShogi::Fouls.classify(position, move)      # => :nifu, :self_check, :pawn_drop_mate, :dead_piece,
                                               #    :illegal_promotion, :impossible_movement or :none
```

## Jishogi

`SpinShogi::Jishogi.new(position, :black)` counts `points` and `declaration_points`.
`judge(:general27)` answers `:win` or `:lose` by the 27-point rule. Any other rule name is the
24-point one, which can also answer `:draw`.

## Not supported yet

- Game records: KIF, KI2, CSA and trees of variations.
- Repetition (千日手) and other special endings, handicap start positions and piece names.

## Development

`bin/specs` runs the specs on CRuby and as Spinel binaries, `bin/lint` runs RuboCop and reek, and
`bin/verify` checks the packaging on both. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT. The rules follow [tsshogi](https://github.com/sunfish-shogi/tsshogi), also MIT: see
[LICENSE-TSSHOGI](LICENSE-TSSHOGI).
