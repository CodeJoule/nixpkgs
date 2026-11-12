{ lib
, stdenvNoCC
, fetchurl
, _7zz
}:

stdenvNoCC.mkDerivation rec {
  pname = "moshi-go";
  version = "0.5.35";

  # "Moshi Go" is the native Desktop app (Go, GPU-drawn, no browser engine).
  # It is a separate download from moshi-hook, whose `moshi` command is only
  # the browser-based web client. Apple Silicon only.
  src = fetchurl {
    url = "https://cdn.getmoshi.app/desktop-go/moshi-go-${version}-arm64.dmg";
    hash = "sha256-NbcniWCe8l1KzCleqfFzI3vDeV84z9U4dO02xMLpgJQ=";
  };

  # undmg only handles plain HFS and rejects this image; 7zz reads it.
  nativeBuildInputs = [ _7zz ];

  sourceRoot = ".";

  # The bundle is Developer ID signed and notarized. Any fixup (stripping,
  # patching) would break the seal and macOS would report the app as damaged.
  dontFixup = true;

  unpackPhase = ''
    runHook preUnpack

    7zz x -snld -y "$src" >/dev/null

    # 7zz extracts each com.apple.provenance extended attribute as a stray
    # "name:com.apple.provenance" file. Inside the bundle they would break
    # the code-signature seal.
    find . -name '*:com.apple.provenance' -delete

    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall

    mkdir -p "$out/Applications"
    cp -R "Moshi Go/Moshi Go.app" "$out/Applications/"

    runHook postInstall
  '';

  meta = {
    description = "Moshi Desktop (Go edition): native, GPU-rendered control room for AI coding agents";
    homepage = "https://getmoshi.app/desktop";
    license = lib.licenses.unfree;
    platforms = [ "aarch64-darwin" ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
