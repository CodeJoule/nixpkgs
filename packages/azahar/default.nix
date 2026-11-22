# Azahar (Nintendo 3DS emulator), built from nixpkgs' azahar recipe.
#
# AUTO-UPDATED WEEKLY: a job bumps `version` and `hash` below to the latest
# upstream stable release (https://github.com/azahar-emu/azahar/releases).
# Only those two lines should change on a bump.
#
# The macOS build fixes this fork used to carry (metal_util WId/qwindowdefs,
# system MoltenVK, QuartzCore) are in nixpkgs' own recipe as of 2026-11, so
# none are repeated here — stacking them made `--replace-fail` trip.
{ azahar }:

let
  version = "2126.2";
  hash = "sha256-wgF7n2ju8rP5jphHAj+fTLjfdhSz1OVDBHGNKJFlP2E=";
in
azahar.overrideAttrs (old: {
  inherit version;
  # nixpkgs' src is tagged by the package version; only the hash needs replacing.
  src = old.src.overrideAttrs (_: { outputHash = hash; outputHashAlgo = null; });
})
