{
  description = "Personal packages — amphetamine-enhancer, moshi-hook, moshi-go, opencode-rune";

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
        in
        {
          inherit moshi-hook;
          inherit command-code;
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
