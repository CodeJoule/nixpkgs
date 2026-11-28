{ lib
, stdenvNoCC
, fetchurl
, _7zz
}:

stdenvNoCC.mkDerivation rec {
  pname = "opencode-rune";
  version = "0.0.0-dev-505";

  # OpenCode (Rune): the early native desktop client (Rust/Rune, no Electron),
  # separate from the Electron opencode-desktop. Apple Silicon only.
  # The public link https://anoma.ly/release/opencode/desktop-rune/dev/macos-arm64-dmg
  # always redirects to the newest dev build, so pin the content-addressed
  # file it resolves to. To update: follow that link, take the new URL, hash
  # and build number.
  src = fetchurl {
    url = "https://anoma.ly/release/opencode/files/5252dbed2214a2a70583bf35a485ed0eca2281f49af280e7fcff36bf03aaf18c/OpenCode-Rune-${version}-macos-arm64.dmg";
    hash = "sha256-UlLb7SIUoqcFg781pIXtDsoigfSa8oDn/P82vwOq8Yw=";
  };

  # LZFSE-compressed image; undmg can't read it, 7zz can.
  nativeBuildInputs = [ _7zz ];

  sourceRoot = ".";

  # Developer ID signed and notarized; any fixup would break the seal.
  dontFixup = true;

  unpackPhase = ''
    runHook preUnpack

    7zz x -snld -y "$src" >/dev/null

    # 7zz turns com.apple.provenance xattrs into stray files that would
    # break the code-signature seal.
    find . -name '*:com.apple.provenance' -delete

    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    app=$(find . -maxdepth 3 -name 'OpenCode (Rune).app' -type d | head -n1)
    mkdir -p "$out/Applications"
    cp -R "$app" "$out/Applications/"

    runHook postInstall
  '';

  meta = {
    description = "OpenCode (Rune): early native Rust desktop client for OpenCode, no Electron";
    homepage = "https://github.com/anomalyco/opencode-rune";
    license = lib.licenses.mit;
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
