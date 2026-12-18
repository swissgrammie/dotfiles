{ user, ... }:

# Syncthing on the Mac where the first mate lives (Grahams-big-Mini), to carry
# sealed logbook files to one teammate's computer for the gurgeh trial.
{
  # A function so the Home Manager module's own arguments stay in scope.
  home-manager.users.${user} = { ... }: {
    # Home Manager's service is a launchd agent in the user session, so it runs
    # as this user, starts at login and restarts if it stops. The web page is at
    # http://127.0.0.1:8384 (loopback only).
    services.syncthing = {
      enable = true;

      # No devices and no folders are declared on purpose: the trial adds the
      # teammate's device and the logbook folder by hand once both sides agree.
      # With the override switches on (their default), every rebuild would
      # delete whatever was added in the web page, so they are off.
      overrideDevices = false;
      overrideFolders = false;

      # The public lookup (global discovery) and relay servers stay at their
      # defaults (on). To keep traffic on the local network or Tailscale, set
      # these three to false here, or untick Global Discovery and Enable
      # Relaying in the web page under Actions > Settings > Connections, then
      # add the teammate's device by its Tailscale address
      # (tcp://100.x.y.z:22000) instead of "dynamic".
      settings.options = {
        globalAnnounceEnabled = true;
        relaysEnabled = true;
        # A background service: do not open a browser tab at every start.
        startBrowser = false;
      };
    };
  };
}
