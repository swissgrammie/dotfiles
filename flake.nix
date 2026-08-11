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
    # stable channel's update cadence to keep up with. rebuild.sh re-resolves
    # this one input on every run, so it drifts forward daily on its own
    # while everything else stays pinned to flake.lock as usual.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Personal forks / tools
    jjhouse.url = "github:swissgrammie/jjhouse/main";
    firstmate.url = "github:swissgrammie/firstmate/fm/add-flake-nix";
  };

  outputs = inputs@{ self, nix-darwin, nix-homebrew, home-manager, nixpkgs, nixpkgs-unstable, jjhouse, firstmate }:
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
    in
    {
      darwinConfigurations."mac" = nix-darwin.lib.darwinSystem {
        specialArgs = {
          inherit user pkgs-unstable;
          jjhouse = jjhouse.packages.${system}.default;
          firstmate = firstmate.packages.${system}.default;
        };
        modules = [
          ./configuration.nix
          nix-homebrew.darwinModules.nix-homebrew
          home-manager.darwinModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = {
              inherit user pkgs-unstable;
              jjhouse = jjhouse.packages.${system}.default;
              firstmate = firstmate.packages.${system}.default;
            };
            home-manager.users.${user} = import ./home.nix;
          }
        ];
      };
    };
}
