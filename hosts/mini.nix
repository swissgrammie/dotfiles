{ user, ... }:

{
  # Restart by itself after a power cut or a freeze and never sleep. FileVault
  # is off on this Mac and the login is automatic, so a restart comes back to
  # the desktop without anyone typing a password. Turning FileVault off is a
  # manual step (fdesetup disable, run once in Terminal); this file cannot do it.
  power.restartAfterPowerFailure = true;
  power.restartAfterFreeze = true;
  power.sleep.computer = "never";
  system.defaults.loginwindow.autoLoginUser = user;
}
