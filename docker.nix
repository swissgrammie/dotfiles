{ user, pkgs, lib, hostName, ... }:

# Docker, for hosts whose databases run in containers rather than as native
# installs. Colima runs the Docker engine in a Linux VM and a home-manager
# launchd agent starts it at login, so the containers come back after a
# restart once the user session starts. The engine needs a Linux kernel, so
# on macOS it always runs in a VM; Colima is the one nixpkgs and home-manager
# can declare without a GUI app (README, "Hosts", says more).
{
  imports = lib.optional (hostName == "Grahams-big-Mini") ({ user, ... }: {
    home-manager.users.${user} = { lib, ... }: {
      home.activation.createTrainingBookDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        d=/Users/Shared/private-training-book
        if [ ! -d "$d" ]; then
          run mkdir -m 0700 "$d"
        fi
        run chmod 0700 "$d"
      '';
    };
  });

  home-manager.users.${user} = {
    services.colima = {
      enable = true;
      profiles.default = {
        isActive = false;
        isService = false;
        # colima reads a missing cpu, memory, disk or runtime here as zero,
        # not as its default, so every setting of its template is spelled out.
        settings = {
          cpu = 8;
          memory = 16;   # GiB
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

      # Keep the trial profile's separate disk while making it the login service.
      profiles.qemu-trial = {
        isActive = true;
        isService = true;
        settings = {
          cpu = 8;
          memory = 16;
          disk = 100;
          arch = "aarch64";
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
          vmType = "qemu";
          rosetta = false;
          portForwarder = "ssh";
          binfmt = true;
          nestedVirtualization = false;
          mountType = "sshfs";
          mountInotify = false;
          cpuType = "host";
          provision = [ ];
          sshConfig = true;
          sshPort = 0;
          # An empty list makes Colima mount the entire home directory writable.
          mounts = [
            { location = "~"; writable = false; }
          ] ++ lib.optionals (hostName == "Grahams-big-Mini") [
            { location = "/Users/Shared/private-training-book"; writable = true; }
          ];
          diskImage = "";
          rootDisk = 20;
          env = { };
        };
      };
    };

    # home-manager links colima.yaml from the read-only nix store, and
    # `colima start` writes that file before starting anything unless told not
    # to; the login agent passes --save-config=false, this covers terminals.
    home.sessionVariables = {
      COLIMA_SAVE_CONFIG = "false";
      COLIMA_PROFILE = "qemu-trial";
    };

    home.packages = [ pkgs.docker ];
    # The docker CLI finds `docker compose` only in its own plugin folders.
    home.file.".docker/cli-plugins/docker-compose".source =
      "${pkgs.docker-compose}/libexec/docker/cli-plugins/docker-compose";
  };
}
