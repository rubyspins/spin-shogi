# Changelog

## 0.1.1 (2026-12-25)

- Checked on rubyspins/spinel `7783a8c658`, which has upstream Spinel's latest changes. The code is unchanged.

## 0.1.0 (2026-12-25)

First version.

- `SpinShogi::Position`: legal moves, playing and undoing, SFEN and USI, and editing.
- `SpinShogi::Variant`: standard shogi and minishogi.
- `SpinShogi::Fouls`: the rule a possible move breaks.
- `SpinShogi::Jishogi`: points and declarations for the entering-king rules.
- RBS signatures in `sig/`, shipped in the gem.
