{ ... }:
{
  # Names the theme file the flake installs from `theme.nix`.
  theme = "bugeats";

  editor = {
    bufferline = "always";
    default-yank-register = "+";
    color-modes = true;
    completion-trigger-len = 1;
    completion-timeout = 5;
    cursorline = true;
    cursor-shape.insert = "underline";
    cursor-shape.normal = "block";
    cursor-shape.select = "bar";
    file-picker.hidden = false;
    idle-timeout = 10;
    indent-guides.character = "⸽";
    indent-guides.render = true;
    indent-guides.skip-levels = 4;
    lsp.display-inlay-hints = false;
    lsp.display-messages = true;
    mouse = true;
    smart-tab.enable = true;
    soft-wrap.enable = false;
    # Inert until wrapping is enabled; set here so the `-` key needs one `:set`.
    soft-wrap.wrap-at-text-width = true;
    soft-wrap.wrap-indicator = "";
    statusline.left = [
      "spacer"
      "version-control"
      "spacer"
      "separator"
      "file-name"
      "file-modification-indicator"
      "separator"
      "position"
      "separator"
      "total-line-numbers"
      "separator"
      "file-encoding"
    ];
    statusline.center = [
      "separator"
      "diagnostics"
      "spacer"
      "workspace-diagnostics"
      "separator"
      "spinner"
    ];
    statusline.right = [
      "separator"
      "file-type"
      "separator"
      "mode"
    ];
    whitespace.characters.newline = "¬";
    whitespace.characters.tab = "▸";
    whitespace.render = "all";
    end-of-line-diagnostics = "disable";
    inline-diagnostics = {
      cursor-line = "info";
      other-lines = "disable";
    };
  };

  keys = {
    normal = {
      # `%%` reaches git as a literal `%`; helix reserves `%{...}` for its own expansions.
      "B" =
        ":sh git log -n 5 --format='format:%%h (%%an: %%ar) %%s' --no-patch -L%{cursor_line},+1:%{buffer_name}";
      "D" = "delete_selection_noyank";
      # A single `:set`: each one rewrites the whole config from a snapshot
      # taken before the keypress, so a second would undo the first.
      "-" = ":set soft-wrap.enable true";
    };
  };
}
