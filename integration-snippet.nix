# ── PLANNED edits to /etc/nix-darwin/flake.nix (apply only after standalone build passes) ──
#
# 1. In the `configuration = { pkgs, ... }: let ... in {` block, ADD a `forge`
#    binding next to `llmPkgs`:
#
#   let
#     llmPkgs = llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
#     forge-supergrok = pkgs.rustPlatform.buildRustPackage {
#       pname = "forge";
#       version = "2.13.11";
#       src = pkgs.fetchFromGitHub {
#         owner = "tailcallhq";
#         repo = "forgecode";
#         rev = "v2.13.11";
#         hash = "sha256-fCVgErQwBClKoHdfDJy/PI6x0L/R6TuaUpsWTMbaUMk=";
#       };
#       patches = [ ./patches/forge-supergrok.patch ];
#     # Or: forge-nix.packages.${pkgs.system}.forge  (flake input — see README)
#       cargoLock = {
#         lockFile = "${forge-supergrok.src}/Cargo.lock";  # NOTE: use a `let src = ...` to avoid self-ref; see below
#         allowBuiltinFetchGit = true;
#       };
#       cargoBuildFlags = [ "-p" "forge_main" "--bin" "forge" ];
#       cargoInstallFlags = [ "-p" "forge_main" "--bin" "forge" ];
#       nativeBuildInputs = [ pkgs.cmake pkgs.nasm pkgs.perl pkgs.pkg-config pkgs.protobuf ];
#       buildInputs = [ pkgs.sqlite pkgs.libiconv pkgs.apple-sdk ];
#       PROTOC = "${pkgs.protobuf}/bin/protoc";
#       PROTOC_INCLUDE = "${pkgs.protobuf}/include";
#       APP_VERSION = "2.13.11";
#       doCheck = false;
#       meta.mainProgram = "forge";
#     };
#   in {
#
#   (the cargoLock self-reference is avoided by binding `src` separately, exactly
#    as the standalone flake does.)
#
# 2. In `environment.systemPackages`, ADD:  forge-supergrok
#
# 3. REMOVE the brew forge:  delete line  "forgecode"  from homebrew.brews.
#    (brew onActivation.upgrade=true would otherwise keep upgrading the brew forge;
#     removing it from the list uninstalls+zaps the brew copy on next switch.)
#
# 4. Nix profile bin (/run/current-system/sw/bin) is FIRST in environment.systemPath,
#    so the Nix forge shadows anything left in ~/.local/bin. No manual deletion needed,
#    but verify `which forge` -> /run/current-system/sw/bin/forge after switch.
#
# 5. Preferred: add this repo as a flake input (inputs.forge-nix) and install
#    forge-nix.packages.${pkgs.system}.forge — no vendoring patches.
#    Alternative: copy patches/forge-supergrok.patch into /etc/nix-darwin/patches/.
