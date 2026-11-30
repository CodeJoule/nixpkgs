{
  description = "Personal packages and 3D capture tools";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      lib = nixpkgs.lib;
      systems = [
        "aarch64-darwin"
        "x86_64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forAllSystems = lib.genAttrs systems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
          moshi-hook = pkgs.callPackage ./packages/moshi-hook.nix { };
          command-code = pkgs.callPackage ./packages/command-code.nix { };
          brush-splat = pkgs.callPackage ./packages/brush-splat.nix { };
        in
        {
          inherit moshi-hook;
          inherit command-code;
          inherit (pkgs) colmap openmvs;
          # Nix fetches the source; building and signing for an iPhone uses Xcode.
          swiftui-lidar-source = pkgs.fetchFromGitHub {
            owner = "cedanmisquith";
            repo = "SwiftUI-LiDAR";
            rev = "d94dd99981c8a93923006206cc5d799b0d8b5d71";
            hash = "sha256-PSDdjDEWAZKN1CU+Ripfk6S9k0JyCS+hIqBXPAogFEc=";
          };
        }
        // lib.optionalAttrs (lib.meta.availableOn pkgs.stdenv.hostPlatform brush-splat) {
          inherit brush-splat;
        }
        // lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin {
          amphetamine-enhancer = pkgs.callPackage ./packages/amphetamine-enhancer.nix { };
        }
        // lib.optionalAttrs (system == "aarch64-darwin") {
          moshi-go = pkgs.callPackage ./packages/moshi-go.nix { };
          opencode-rune = pkgs.callPackage ./packages/opencode-rune.nix { };
        }
        );
    };
}
