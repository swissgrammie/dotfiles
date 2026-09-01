{ config, pkgs, pkgs-unstable, user, jjhouse, ... }:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
in

{
  home.username = user;
  home.homeDirectory = "/Users/${user}";
  home.stateVersion = "24.11";
  home.packages = with pkgs; [
    # cli i use constantly
    ripgrep   # fast search
    fd        # fast find
    fzf       # fuzzy finder
    jq        # json on the command line
    lazygit
    gh        # GitHub CLI
    jujutsu   # Git-compatible DVCS
    jjui      # TUI for jujutsu
    nodejs    # Node.js (npm global tools depend on it; declared here so the
              # nix-homebrew zap doesn't remove the brew-installed copy)
    neovim
    # rust
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer
    # the font everything renders in
    nerd-fonts.hack
  ] ++ [
    # jjhouse (jj-based treehouse for firstmate)
    jjhouse
  ] ++ [
    # dsh — DeepSeek Harness CLI (bleeding edge, dev preview).
    # Derivation: ./pkgs/dsh — packages the published npm tarball; bump the
    # version + re-fetch the lockfile there when a new rc lands.
    (pkgs.callPackage ./pkgs/dsh { })
  ] ++ [
    # pulled from nixpkgs-unstable, not the stable pin above: iterates too
    # fast (near-daily releases) for the stable channel to track. rebuild.sh
    # re-resolves this input every run, so it updates on its own.
    pkgs-unstable.pi-coding-agent
  ];
  fonts.fontconfig.enable = true;
  home.sessionVariables.EDITOR = "nvim";

  # firstmate is a living repo that writes state/config into its own tree -
  # it can't live in the read-only nix store. Clone it declaratively on first
  # activation so it exists on every machine; self-update handles the rest.
  home.activation.cloneFirstmate = config.lib.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -d "$HOME/firstmate" ]; then
      run git clone https://github.com/swissgrammie/firstmate.git "$HOME/firstmate"
    fi
  '';
  home.sessionPath = [
    "$HOME/firstmate/bin"
  ];

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;      # ghost text from history
    syntaxHighlighting.enable = true;  # commands turn green when valid
    initContent = ''
      bindkey '^f' autosuggest-accept
    '';
    shellAliases = {
      ".." = "cd ..";
      add = "git add .";
      push = "git push";
      pull = "git pull";
      m = "git switch main";
      cc = "claude --dangerously-skip-permissions";
      co = "codex --full-auto";
    };
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      format = "$directory$git_branch$git_status$cmd_duration$line_break$character";
      character = {
        success_symbol = "[❯](purple)";
        error_symbol = "[❯](red)";
      };
      cmd_duration.format = "[$duration]($style) ";
    };
  };

  # Edit-in-place: the real file stays in my repo, ~/.config just points at it.
  home.file.".config/wezterm".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/wezterm";
  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/nvim";
  home.file.".config/herdr".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/herdr";
  home.file.".config/aerospace".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/aerospace";
  home.file.".config/sketchybar".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.config/sketchybar";
  home.file.".claude/settings.json".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/settings.json";

  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".codex/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".config/opencode/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
}
