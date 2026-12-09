{ user, ... }:

{
  # Determinate already manages the Nix daemon, so nix-darwin shouldn't.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = "aarch64-darwin"; # use x86_64-darwin for Intel CPU

  system.primaryUser = user;
  users.users.${user} = {
    home = "/Users/${user}";
  };
  system.stateVersion = 6;
  services.tailscale.enable = true;

  # Headless: come back by itself after a power cut or a freeze, never sleep.
  # FileVault off and the automatic-login password are not set here: they
  # need the login password (System Settings), which never goes in this repo.
  power.restartAfterPowerFailure = true;
  power.restartAfterFreeze = true;
  power.sleep.computer = "never";
  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      KeyRepeat = 2;          # fast key repeat
      InitialKeyRepeat = 15;  # short delay before repeat
      _HIHideMenuBar = true;  # auto-hide the menu bar
      AppleShowAllExtensions = true;
    };
    # Unattended boot lands on the desktop; the screen lock keeps the
    # keyboard side protected.
    loginwindow.autoLoginUser = user;
    screensaver.askForPassword = true;
    screensaver.askForPasswordDelay = 0;
    dock.autohide = true;
    finder.FXPreferredViewStyle = "Nlsv";  # list view by default
    finder.CreateDesktop = false;          # clean desktop
    trackpad.Clicking = true;              # tap to click
  };
  # An existing real file where home-manager wants a link (e.g. the Claude
  # hook script) is renamed to *.backup instead of aborting the switch.
  home-manager.backupFileExtension = "backup";
  nix-homebrew = {
    enable = true;
    inherit user;
  };
  homebrew = {
    enable = true;
    onActivation.cleanup = "zap";  # remove anything not listed here
    # Off so a rebuild of the same commit installs the same versions.
    onActivation.autoUpdate = false;
    onActivation.extraFlags = [ "--force" ];
    taps = [
      "nikitabobko/tap"
      "felixkratz/formulae"
    ];
    brews = [
      "herdr"
      "node"  # npm global tools (home.nix) live in this one; zap would remove it unlisted
      "felixkratz/formulae/sketchybar"
    ];
    casks = [
      "wezterm"
      "claude-code"
      "claude"
      "1password"
      "google-chrome"
      "spotify"
      "whatsapp"
      "zed"
      "keymapp"
      "nikitabobko/tap/aerospace"
    ];
  };

  # sketchybar is a CLI daemon (not a login item like aerospace), so it needs
  # its own launchd agent to start at login and stay running.
  launchd.user.agents.sketchybar = {
    serviceConfig = {
      ProgramArguments = [ "/opt/homebrew/bin/sketchybar" ];
      RunAtLoad = true;
      KeepAlive = true;
      StandardOutPath = "/tmp/sketchybar.out.log";
      StandardErrorPath = "/tmp/sketchybar.err.log";
    };
  };
}
