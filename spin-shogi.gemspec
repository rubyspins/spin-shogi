# frozen_string_literal: true

require_relative "lib/spin_shogi"

Gem::Specification.new do |spec|
  spec.name = "spin-shogi"
  spec.version = SpinShogi::VERSION
  spec.authors = ["SpinShogi contributors"]
  spec.summary = "The rules of shogi for CRuby and Spinel"
  spec.description = "Shogi boards, hands, legal moves, SFEN and USI, minishogi, fouls and jishogi. " \
                     "No dependencies. Compiles natively with Spinel."
  spec.license = "MIT"
  spec.homepage = "https://github.com/rubyspins/spin-shogi"
  spec.metadata = { "changelog_uri" => "https://github.com/rubyspins/spin-shogi/blob/main/CHANGELOG.md",
                   "source_code_uri" => "https://github.com/rubyspins/spin-shogi",
"rubygems_mfa_required" => "true" }
  spec.required_ruby_version = ">= 3.2"

  # Explicit file list works before the first git commit and ships both require spellings.
  spec.files = [
    "CHANGELOG.md",
    "LICENSE",
    "LICENSE-TSSHOGI",
    "README.md",
    "spin.toml",
    "spin-shogi.rb",
    "spin_shogi.rb",
    *Dir.glob("lib/**/*.rb", base: __dir__).sort,
    *Dir.glob("sig/**/*.rbs", base: __dir__).sort
  ].uniq
  spec.require_paths = ["lib"]
  # rbs -I sig validate checks the signatures in sig/ (bin/verify runs it).
  spec.add_development_dependency "rbs", ">= 3.4", "< 5"
end
