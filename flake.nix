{
  description = "dotfiles";

  inputs = {
    # Use `github:NixOS/nixpkgs/nixpkgs-26.05-darwin` to use Nixpkgs 26.05.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    # Use `github:nix-darwin/nix-darwin/nix-darwin-26.05` to use Nixpkgs 26.05.
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Tracks nixpkgs-unstable, not the stable nixpkgs input above. Used only
    # for packages (like pi-coding-agent) that iterate too fast for the
    # stable channel's update cadence to keep up with. Pinned in flake.lock like
    # every other input; bump it with `nix flake update nixpkgs-unstable`.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Personal forks / tools
    jjhouse.url = "github:swissgrammie/jjhouse/main";
  };

  outputs = inputs@{ self, nix-darwin, nix-homebrew, home-manager, nixpkgs, nixpkgs-unstable, jjhouse }:
    let
      # The one username line to change if this isn't your machine.
      # bootstrap.sh offers to rewrite this for you if your macOS username differs.
      user = "graham";
      # Keep in sync with nixpkgs.hostPlatform in configuration.nix.
      system = "aarch64-darwin"; # use x86_64-darwin for Intel CPU
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };

      # Each host is the common configuration.nix and home.nix plus the one
      # module under hosts/ that holds what differs between the Macs, and any
      # optional feature modules (like docker.nix) that host takes.
      mkHost = hostName: hostModules: nix-darwin.lib.darwinSystem {
        specialArgs = {
          inherit user pkgs-unstable hostName;
          jjhouse = jjhouse.packages.${system}.default;
        };
        modules = [
          ./configuration.nix
        ] ++ hostModules ++ [
          nix-homebrew.darwinModules.nix-homebrew
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = {
              inherit user pkgs-unstable;
              jjhouse = jjhouse.packages.${system}.default;
            };
            home-manager.users.${user} = import ./home.nix;
          }
        ];
      };
    in
    {
      # Each configuration is named after its Mac's own LocalHostName
      # (scutil --get LocalHostName), so darwin-rebuild and rebuild.sh pick the
      # right one by themselves and no one types a host name.
      # The new Mac mini (M5 Pro): Docker through Colima and the Heirloom tools,
      # plus Syncthing for the logbook trial.
      darwinConfigurations."Grahams-big-Mini" = mkHost "Grahams-big-Mini" [ ./hosts/mini.nix ./hosts/syncthing.nix ./docker.nix ];
      # The original Mac mini (M1): the same, plus the GitLab runner.
      darwinConfigurations."mac-mini-m1" = mkHost "mac-mini-m1" [ ./hosts/mini.nix ./hosts/gitlab-runner.nix ./docker.nix ];

      # heirloomx-smoke-2 runs Ubuntu without Nix, so a Mac builds and pushes
      # its pinned Claude Code over SSH.
      apps.${system} = nixpkgs.lib.listToAttrs (map
        (action: {
          name = "${action}-claude-smoke";
          value = {
            type = "app";
            program = nixpkgs.lib.getExe (nixpkgs.legacyPackages.${system}.callPackage ./pkgs/claude-code/deploy-linux.nix { inherit action; });
            meta.description = "${action} the pinned Claude Code on heirloomx-smoke-2";
          };
        })
        [ "deploy" "rollback" ]);
    };
}
