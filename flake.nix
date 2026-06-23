{
  description = "SuperGrok / Composer patches — forge (OAuth + grok_build) and Hermes (cli-chat-proxy models); cocoa-way Wayland compositor for macOS";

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

          forgeSrc = pkgs.fetchFromGitHub {
            owner = "tailcallhq";
            repo = "forgecode";
            rev = "v2.13.12";
            hash = "sha256-OAIqn0jTdQ3/qWN4vv+yymmgcQHIbMuCjOxxh7NmP04=";
          };

          forge = pkgs.rustPlatform.buildRustPackage {
            pname = "forge";
            version = "2.13.12";
            src = forgeSrc;

            patches = [ ./patches/forge-supergrok.patch ];

            cargoLock = {
              lockFile = "${forgeSrc}/Cargo.lock";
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
        }
        // lib.optionalAttrs pkgs.stdenv.isDarwin {
          # Native macOS Wayland compositor — Rust + Smithay, Metal rendering.
          cocoa-way = pkgs.rustPlatform.buildRustPackage {
            pname = "cocoa-way";
            version = "1.0.0";

            src = pkgs.fetchFromGitHub {
              owner = "J-x-Z";
              repo = "cocoa-way";
              rev = "v1.0.0";
              hash = "sha256-z2HNfq5AmLGvwciLUCSVkCKhI6goZ6oLuF5qxydNX9Q=";
            };

            cargoHash = "sha256-llveKDuGKSoQyAoIlHfVh/z0FD1zvwdLLifa057xydk=";

            nativeBuildInputs = [ pkgs.pkg-config ];

            buildInputs = [ pkgs.libxkbcommon pkgs.pixman ];

            doCheck = false;

            meta = {
              description = "Native macOS Wayland compositor — run Linux Wayland apps on macOS via Metal";
              homepage = "https://github.com/J-x-Z/cocoa-way";
              license = lib.licenses.gpl3Only;
              mainProgram = "cocoa-way";
              platforms = lib.platforms.darwin;
            };
          };

        });

      # Convenience overlay for nix-darwin / NixOS consumers.
      overlays.default = final: prev: {
        forge-supergrok = self.packages.${prev.system}.forge;
      } // nixpkgs.lib.optionalAttrs prev.stdenv.isDarwin {
        inherit (self.packages.${prev.system}) cocoa-way;
      };
    };
}