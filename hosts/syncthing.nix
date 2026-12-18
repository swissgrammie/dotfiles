# Syncthing on Grahams-big-Mini, to carry sealed logbook files to one
# teammate's computer for the logbook trial.
{ user, ... }:

{
  home-manager.users.${user} = {
    # Home Manager's service is a launchd agent in the user session, so it runs
    # as this user, starts at login and restarts if it crashes. The web page is
    # at http://127.0.0.1:8384. It has no password until one is set in the page
    # (see the README); containers in the Docker VM can reach host loopback.
    services.syncthing = {
      enable = true;

      # No devices, folders or settings are declared on purpose: the trial adds
      # the teammate's device and the logbook folder in the web page, and the
      # public lookup and relay servers stay at Syncthing's defaults (on).
      # Declaring anything under settings makes Home Manager re-apply it, and
      # reset the rest of the options, at every login. These two switches are
      # the guard so that devices and folders declared later never delete what
      # was added in the web page.
      overrideDevices = false;
      overrideFolders = false;
    };
  };
}
