{
  description = "Helix editor config of Chadwick Dahlquist";

  inputs = {
    nixpkgs.url = "https://flakehub.com/f/NixOS/nixpkgs/0";
    nixpkgs-unstable.url = "https://flakehub.com/f/NixOS/nixpkgs/0.1";
    flake-utils.url = "github:numtide/flake-utils";
    helix.url = "github:helix-editor/helix";
    colors.url = "github:bugeats/colors";
  };

  outputs =
    {
      flake-utils,
      ...
    }@inputs:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import inputs.nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [
            inputs.helix.overlays.default
            # Stable lags too far behind for these.
            (_: _: { inherit (inputs.nixpkgs-unstable.legacyPackages.${system}) harper; })
          ];
        };

        toml = pkgs.formats.toml { };

        settings = import ./settings.nix { };
      in
      rec {
        packages = {
          helix = pkgs.helix.override {
            # Exclude grammars whose upstream repos have been deleted.
            includeGrammarIf =
              grammar:
              !builtins.elem grammar.name [
                "bovex"
                "cairo"
              ];
            grammarOverlays = [
              (_: prev: {
                # The perl scanner defines its own `bsearch`, which glibc's
                # C23 headers turn into a macro. Compile it as C17 instead.
                perl = prev.perl.overrideAttrs (old: {
                  env = old.env // {
                    CFLAGS = "${old.env.CFLAGS} -std=gnu17";
                  };
                });
              })
            ];
          };

          default = pkgs.symlinkJoin {
            name = "bugeats-helix";
            paths = [ packages.helix ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              wrapProgram $out/bin/hx \
                --set XDG_CONFIG_HOME ${packages.config} \
                --set COLORTERM truecolor
            '';
          };

          config = pkgs.linkFarm "bugeats-helix-config" {
            "helix/config.toml" = toml.generate "config.toml" settings;
            # Helix resolves `theme = "<name>"` against `themes/<name>.toml` in its config dir.
            "helix/themes/${settings.theme}.toml" = packages.theme;
            "helix/languages.toml" = toml.generate "languages.toml" {
              language-server = import ./language-servers.nix { inherit pkgs; };
              language = import ./languages.nix { };
            };
          };

          theme = toml.generate "theme.toml" (
            import ./theme.nix {
              colors =
                (builtins.fromJSON (builtins.readFile "${inputs.colors.packages.${system}.json}/colors.json"))
                .colors.hex;
            }
          );

        };

        devShells.default = pkgs.mkShell {
          packages = [
            packages.default
            pkgs.git # helix fetches tree-sitter stuff this way
          ];
          shellHook = ''
            echo "Helix wrapped and configured with:"
            echo ""
            echo "    ${packages.config}"
            echo ""
            echo "Run 'hx' to start."
            echo ""
          '';
        };

        apps.default = {
          type = "app";
          program = "${packages.default}/bin/hx";
        };
      }
    );
}
