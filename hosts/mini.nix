{ ... }:

{
  # Restart by itself after a power cut or a freeze and never sleep, but keep
  # FileVault on: no autoLoginUser, so a restart waits at the login window
  # until someone types the password.
  power.restartAfterPowerFailure = true;
  power.restartAfterFreeze = true;
  power.sleep.computer = "never";
}
