{ config, lib, pkgs, user, ... }:

let
  tray = pkgs.callPackage ../pkgs/tailscale-systray.nix {
    tailscale = config.services.tailscale.package;
  };
in
{
  # Restart by itself after a power cut or a freeze and never sleep. FileVault
  # is off on this Mac and the login is automatic, so a restart comes back to
  # the desktop without anyone typing a password. Turning FileVault off is a
  # manual step (fdesetup disable, run once in Terminal); this file cannot do it.
  power.restartAfterPowerFailure = true;
  power.restartAfterFreeze = true;
  power.sleep.computer = "never";
  system.defaults.loginwindow.autoLoginUser = user;

  home-manager.users.${user} = {
    # The HEY email CLI is wanted on this Mac only, so it lives here rather than
    # in home.nix, which every host shares.
    home.packages = [ (pkgs.callPackage ../pkgs/hey-cli { }) ];

    launchd.agents.tailscale-systray = {
      enable = true;
      config = {
        ProgramArguments = [ (lib.getExe tray) ];
        LimitLoadToSessionType = "Aqua";
        RunAtLoad = true;
      };
    };
  };
}
