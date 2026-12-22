# hx

Nix flake wrapping [helix](https://github.com/helix-editor/helix) with custom config, theme, and language servers. `nix run github:bugeats/hx` launches helix anywhere with full customization.

## Architecture

`flake.nix` is the single source of truth. It consumes the upstream helix flake's overlay, then layers:

- **`helix`** — upstream helix with `.override` for grammar filtering and per-grammar build fixes; otherwise unmodified
- **`default`** — `symlinkJoin` + `wrapProgram` pointing `XDG_CONFIG_HOME` at `packages.config` so helix loads `config.toml`, `languages.toml`, and the theme from the nix store
- **`config`** — generates `helix/config.toml` and `helix/languages.toml` from Nix expressions (`settings.nix`, `language-servers.nix`, `languages.nix`) and installs `packages.theme` as `helix/themes/<settings.theme>.toml`; the `helix/` subdir matches helix's expected XDG layout
- **`theme`** — generates `theme.toml` from `theme.nix` + [`bugeats/colors`](https://github.com/bugeats/colors) flake (IFD)

All TOML is emitted via `pkgs.formats.toml`, which passes values as files — never inline JSON in shell strings, where quotes in config values break bash quoting.

Language servers with a nixpkgs package use `${pkgs.<name>}/bin/…` store paths (see `openscad-lsp`, `harper-ls`); the rest resolve from `PATH` at launch. Packages that must come from `nixpkgs-unstable` are overlaid onto `pkgs` in `flake.nix`, so consumers only ever see `pkgs.<name>`.

Helix merges `languages.toml` over its built-in defaults, so `languages.nix` lists only languages needing custom behavior. A language's `language-servers` array replaces the default rather than appending, so a customized language restates the defaults it keeps.

FlakeHub's `NixOS/nixpkgs/<range>` suffix is a semver range over versions FlakeHub mints: `0.1.<n>` tracks `nixpkgs-unstable`, `0.<yymm>.<n>` tracks each `nixos-<yy.mm>` release. `/0` therefore resolves to the newest *stable* release (highest `0.x`); `/0.1` is unstable.

## Known Issues

Helix's `grammars.nix` uses `builtins.fetchTree` at eval time for every tree-sitter grammar in `languages.toml`. If any upstream repo is deleted, the entire flake fails to evaluate — not just build. The `includeGrammarIf` override on `packages.helix` is the workaround: add grammar names to the exclude list as repos vanish.

Helix compiles every grammar at the revision it pins, using this flake's nixpkgs toolchain, so a nixpkgs release bump can break a grammar helix has not caught up on. One failing grammar fails the whole build. `grammarOverlays` on `packages.helix` fixes a single grammar's build without dropping it. `perl` is compiled with `-std=gnu17` because its pinned scanner defines `bsearch`, which glibc's C23 headers make a macro; the grammar's upstream has since renamed the function, so drop the overlay once helix pins a newer `tree-sitter-perl`.

Helix's `-c/--config` CLI flag only redirects `config.toml`; `languages.toml` is always read from `$XDG_CONFIG_HOME/helix/`. The wrapper sets `XDG_CONFIG_HOME` for this reason — `--config` alone silently drops the per-language config.

Upstream's `pkgs.helix` is a `runCommand` wrapper around the Rust build at `passthru.unwrapped`. `.overrideAttrs` on `pkgs.helix` therefore never reaches the compile: build-phase hooks set there are silently ignored. A source patch must target `unwrapped` and re-create the wrapper; customization goes through the config dir to avoid that.
