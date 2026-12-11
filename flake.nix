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
      mkHost = hostModules: nix-darwin.lib.darwinSystem {
        specialArgs = {
          inherit user pkgs-unstable;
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
      # The original Mac mini: headless, FileVault off, automatic login.
      darwinConfigurations."mac" = mkHost [ ./hosts/mac.nix ];
      # The new Mac mini: restarts by itself but keeps FileVault and the login wall.
      # It also runs Docker (docker.nix), so its databases run in containers.
      darwinConfigurations."mini" = mkHost [ ./hosts/mini.nix ./docker.nix ];
    };
}
