{ user, ... }:

{
  # Headless: come back by itself after a power cut or a freeze, never sleep.
  # FileVault off and the automatic-login password are not set here: they
  # need the login password (System Settings), which never goes in this repo.
  power.restartAfterPowerFailure = true;
  power.restartAfterFreeze = true;
  power.sleep.computer = "never";
  # Unattended boot lands on the desktop; the screen lock keeps the
  # keyboard side protected.
  system.defaults.loginwindow.autoLoginUser = user;
}
