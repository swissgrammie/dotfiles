{ config, lib, pkgs, user, ... }:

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

  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      KeyRepeat = 2;          # fast key repeat
      InitialKeyRepeat = 15;  # short delay before repeat
      _HIHideMenuBar = true;  # auto-hide the menu bar
      AppleShowAllExtensions = true;
    };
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
      "claude"
      "1password"
      "google-chrome"
      "spotify"
      "zed"
      "nikitabobko/tap/aerospace"
    ];
  };

  # Run after nix-homebrew sets up the prefix but before Bundle's zap cleanup.
  system.activationScripts.homebrew.text = lib.mkOrder 600 ''
    brew=${lib.escapeShellArg "${config.homebrew.prefix}/bin/brew"}
    if [ -x "$brew" ]; then
      /usr/bin/sudo --user=${lib.escapeShellArg config.homebrew.user} --set-home \
        /usr/bin/env HOMEBREW_NO_AUTO_UPDATE=1 \
        ${pkgs.bash}/bin/bash ${./pkgs/claude-code/remove-old-casks.sh} "$brew"
    fi
  '';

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
