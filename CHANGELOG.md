# Changelog

## Unreleased

- Needs Ruby 3.4 or later. Ruby 3.2 has reached the end of its life, and 3.3 does in March 2027.

## 0.1.3 (2026-12-31)

- The gem's files have no `# frozen_string_literal: true`: run Ruby with `--enable-frozen-string-literal` to freeze string literals, as Spinel does.

## 0.1.2 (2026-12-28)

- The code is formatted with [spin-lint](https://github.com/rubyspins/spin-lint). The gem's behavior does not change.

## 0.1.1 (2026-12-25)

- Checked on rubyspins/spinel `7783a8c658`, which has upstream Spinel's latest changes. The code is unchanged.

## 0.1.0 (2026-12-25)

First version.

- `SpinShogi::Position`: legal moves, playing and undoing, SFEN and USI, and editing.
- `SpinShogi::Variant`: standard shogi and minishogi.
- `SpinShogi::Fouls`: the rule a possible move breaks.
- `SpinShogi::Jishogi`: points and declarations for the entering-king rules.
- RBS signatures in `sig/`, shipped in the gem.
