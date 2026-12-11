{ user, pkgs, ... }:

{
  # Restart by itself after a power cut or a freeze and never sleep, but keep
  # FileVault on: no autoLoginUser, so a restart waits at the login window
  # until someone types the password.
  power.restartAfterPowerFailure = true;
  power.restartAfterFreeze = true;
  power.sleep.computer = "never";

  # Docker for the demo databases, which run in containers rather than as
  # native installs. Colima runs the Docker engine in a Linux VM and starts
  # it at login as a launchd agent; it is per-user, so with FileVault on the
  # containers come back once someone logs in after a restart.
  home-manager.users.${user} = {
    services.colima = {
      enable = true;
      profiles.default = {
        isActive = true;   # makes `colima` the current docker context
        isService = true;
        # colima reads a missing cpu, memory, disk or runtime here as zero,
        # not as its default, so every setting of its template is spelled out.
        settings = {
          cpu = 4;
          memory = 8;   # GiB
          disk = 100;   # GiB, grows on demand
          arch = "host";
          runtime = "docker";
          modelRunner = "docker";
          hostname = null;
          kubernetes = {
            enabled = false;
            version = "v1.35.0+k3s1";
            k3sArgs = [ "--disable=traefik" ];
            port = 0;
          };
          autoActivate = true;
          network = {
            address = false;
            mode = "shared";
            interface = "en0";
            preferredRoute = false;
            dns = [ ];
            dnsHosts."host.docker.internal" = "host.lima.internal";
            hostAddresses = false;
            gatewayAddress = "192.168.5.2";
          };
          forwardAgent = false;
          docker = { };
          # Apple's Virtualization framework; Rosetta runs amd64-only images.
          vmType = "vz";
          rosetta = true;
          portForwarder = "ssh";
          binfmt = true;
          nestedVirtualization = false;
          mountType = "virtiofs";
          mountInotify = false;
          cpuType = "host";
          provision = [ ];
          sshConfig = true;
          sshPort = 0;
          mounts = [ ];
          diskImage = "";
          rootDisk = 20;
          env = { };
        };
      };
    };

    home.packages = [ pkgs.docker ];
    # The docker CLI finds `docker compose` only in its own plugin folders.
    home.file.".docker/cli-plugins/docker-compose".source =
      "${pkgs.docker-compose}/libexec/docker/cli-plugins/docker-compose";
  };
}
