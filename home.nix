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
    # fast (near-daily releases) for the stable channel to track. Pinned in
    # flake.lock like everything else; bump it deliberately with
    # `nix flake update nixpkgs-unstable`.
    pkgs-unstable.pi-coding-agent
  ];
  fonts.fontconfig.enable = true;
  home.sessionVariables.EDITOR = "nvim";

  # firstmate is a living repo that writes state/config into its own tree -
  # it can't live in the read-only nix store. Clone it declaratively on first
  # activation so it exists on every machine; self-update handles the rest.
  # Activation runs with a PATH that has no git on it (a fresh Mac has no
  # /usr/bin/git until the command line tools are installed), so call the
  # nix-provided git by its store path.
  home.activation.cloneFirstmate = config.lib.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -d "$HOME/firstmate" ]; then
      run ${pkgs.git}/bin/git clone https://github.com/swissgrammie/firstmate.git "$HOME/firstmate"
    fi
  '';
  home.sessionPath = [
    "$HOME/firstmate/bin"
  ];

  # SDKMAN lives in ~/.sdkman (mutable, like firstmate), installed on first
  # activation. rcupdate=false because home-manager owns .zshrc; the init
  # line is in programs.zsh below. SDKMAN drops old JDK builds from its
  # list, so we resolve the newest plain Azul Zulu 21 at install time
  # instead of pinning an identifier that could disappear.
  # A failure (e.g. offline) is reported but never breaks the rebuild.
  # SDKMAN runs under macOS's /bin/zsh: its installer refuses the system
  # Bash 3.2, and zsh is the shell it is used from afterwards.
  home.activation.installSdkmanJava = config.lib.dag.entryAfter [ "writeBoundary" ] ''
    # Appended, not prepended: activation steps share one shell, and macOS's
    # readlink ahead of coreutils' breaks linkGeneration (`readlink -e`).
    # /usr/bin supplies the curl, unzip and zip the SDKMAN installer needs.
    export PATH="$PATH:/usr/bin:/bin:/usr/sbin:/sbin"
    export SDKMAN_DIR="$HOME/.sdkman"
    if [ ! -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]; then
      run /bin/zsh -c 'curl -fsSL "https://get.sdkman.io?rcupdate=false" | zsh' \
        || echo "sdkman: install failed (offline?); will retry on next switch"
    fi
    if [ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ] && ! ls "$SDKMAN_DIR"/candidates/java/21.*-zulu >/dev/null 2>&1; then
      zulu21="$(curl -fsSL 'https://api.sdkman.io/2/candidates/java/darwinarm64/versions/list?current=&installed=' \
        | grep -oE '\b21\.[0-9.]+\+[0-9]+-zulu\b' | sort -uV | tail -1 || true)"
      if [ -n "$zulu21" ]; then
        run /bin/zsh -c 'source "$SDKMAN_DIR/bin/sdkman-init.sh" && sdk install java "$0" < /dev/null && sdk default java "$0"' "$zulu21" \
          || echo "sdkman: JDK install failed; will retry on next switch"
      fi
    fi
  '';

  # Global npm tools used by the Claude start-up hooks (settings.json) and
  # firstmate. They go into Homebrew's node, which configuration.nix lists
  # in brews; Homebrew's activation runs before this one.
  home.activation.installNpmTools = config.lib.dag.entryAfter [ "writeBoundary" ] ''
    npm=/opt/homebrew/bin/npm
    if [ -x "$npm" ]; then
      export PATH="/opt/homebrew/bin:$PATH"
      for tool in gh-axi chrome-devtools-axi lavish-axi quota-axi tasks-axi; do
        if ! command -v "$tool" >/dev/null 2>&1; then
          run "$npm" install -g "$tool" || echo "npm: $tool install failed; will retry on next switch"
        fi
      done
    fi
  '';

  programs.zsh = {
    enable = true;
    autosuggestion.enable = true;      # ghost text from history
    syntaxHighlighting.enable = true;  # commands turn green when valid
    initContent = ''
      bindkey '^f' autosuggest-accept
      export SDKMAN_DIR="$HOME/.sdkman"
      [[ -s "$SDKMAN_DIR/bin/sdkman-init.sh" ]] && source "$SDKMAN_DIR/bin/sdkman-init.sh"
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

  home.file.".claude/hooks/herdr-agent-state.sh".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/.claude/hooks/herdr-agent-state.sh";

  home.file.".claude/CLAUDE.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".codex/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
  home.file.".config/opencode/AGENTS.md".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/home/AGENTS.md";
}
