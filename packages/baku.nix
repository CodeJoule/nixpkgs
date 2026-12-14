{ lib
, stdenvNoCC
, fetchurl
}:

stdenvNoCC.mkDerivation rec {
  pname = "baku";
  version = "0.6.1";

  # Anomaly's prebuilt release: the `ba` CLI, `ba-daemon`, and libbaku.dylib
  # (Blender 5.3 patched and built as a Python-free library). Building it from
  # source means compiling that Blender, so this takes the signed release
  # instead. The hash is the one in the release's SHA256SUMS, whose ed25519
  # signature checks out against the key in Anomaly's install script.
  # To update: take the new tag's SHA256SUMS line for the darwin-arm64 archive.
  src = fetchurl {
    url = "https://github.com/anomalyco/baku/releases/download/v${version}/baku-${version}-darwin-arm64.tar.xz";
    hash = "sha256-0dyup1NzXOdNq5wt3kPb0/rXCRZ95wpBDr2sLNsDZdU=";
  };

  # Signed Mach-O binaries; stripping or rewriting load paths would break
  # their signatures. ba-daemon finds libbaku.dylib through ../lib, so the
  # tree keeps its own bin/ + lib/ layout.
  dontFixup = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/share/baku"
    cp -R bin lib "$out/"
    # The agent skill the README says to copy into a skills folder.
    cp -R skills "$out/share/baku/"
    cp LICENSE "$out/share/baku/"

    runHook postInstall
  '';

  # No updater to switch off: the binaries never fetch releases themselves;
  # only Anomaly's curl install script updates an install it made.

  meta = {
    description = "Headless Blender for AI agents: warm daemon, CLI and MCP server, scripted in Psychoscript";
    homepage = "https://github.com/anomalyco/baku";
    license = lib.licenses.gpl3Plus;
    mainProgram = "ba";
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
