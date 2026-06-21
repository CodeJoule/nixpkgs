{
  description = "SuperGrok / Composer patches — forge (OAuth + grok_build) and Hermes (cli-chat-proxy models)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-darwin" "aarch64-darwin" "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
          lib = pkgs.lib;

          src = pkgs.fetchFromGitHub {
            owner = "tailcallhq";
            repo = "forgecode";
            rev = "v2.13.12";
            hash = "sha256-OAIqn0jTdQ3/qWN4vv+yymmgcQHIbMuCjOxxh7NmP04=";
          };

          forge = pkgs.rustPlatform.buildRustPackage {
            pname = "forge";
            version = "2.13.12";
            inherit src;

            patches = [ ./patches/forge-supergrok.patch ];

            cargoLock = {
              lockFile = "${src}/Cargo.lock";
              allowBuiltinFetchGit = true;
            };

            cargoBuildFlags = [ "-p" "forge_main" "--bin" "forge" ];
            cargoInstallFlags = [ "-p" "forge_main" "--bin" "forge" ];

            nativeBuildInputs = [
              pkgs.cmake
              pkgs.nasm
              pkgs.perl
              pkgs.pkg-config
              pkgs.protobuf
            ];

            buildInputs =
              [ pkgs.sqlite ]
              ++ lib.optionals pkgs.stdenv.isLinux [
                pkgs.libxkbcommon
                pkgs.libx11
                pkgs.libxext
                pkgs.libxfixes
                pkgs.libxcb
                pkgs.wayland
              ]
              ++ lib.optionals pkgs.stdenv.isDarwin [
                pkgs.libiconv
                pkgs.apple-sdk
              ];

            PROTOC = "${pkgs.protobuf}/bin/protoc";
            PROTOC_INCLUDE = "${pkgs.protobuf}/include";
            APP_VERSION = "2.13.12";

            doCheck = false;

            meta = {
              description = "forge v2.13.12 with xAI/SuperGrok OAuth and grok_build (cli-chat-proxy Composer models)";
              homepage = "https://forgecode.dev";
              license = lib.licenses.asl20;
              mainProgram = "forge";
              platforms = lib.platforms.unix;
            };
          };
        in
        {
          default = forge;
          forge = forge;
        });

      # Convenience overlay for nix-darwin / NixOS consumers.
      overlays.default = final: prev: {
        forge-supergrok = self.packages.${prev.system}.forge;
      };
    };
}