{ lib, stdenv, stdenvNoCC, fetchurl, autoPatchelfHook, vulkan-loader, wayland, libx11, libxcursor, libxi, libxkbcommon, libxrandr }:

let
  inherit (stdenv.hostPlatform) system;
  releases = {
    aarch64-darwin = {
      target = "aarch64-apple-darwin";
      sha256 = "65b2631398c839be3c1d4d7160fe2326389dec87830aac0710985e6690a1048c";
    };
    x86_64-linux = {
      target = "x86_64-unknown-linux-gnu";
      sha256 = "4f0f9a8785d1951c62df26aae247c02c5bba32b00f40b06df4e1c9b867399e20";
    };
  };
in
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "brush-splat";
  version = "0.3.0";

  src = fetchurl {
    url = "https://github.com/ArthurBrussee/brush/releases/download/v${finalAttrs.version}/brush-app-${releases.${system}.target}.tar.xz";
    inherit (releases.${system}) sha256;
  };

  nativeBuildInputs = lib.optionals stdenv.hostPlatform.isLinux [ autoPatchelfHook ];
  buildInputs = lib.optionals stdenv.hostPlatform.isLinux [ stdenv.cc.cc.lib ];
  runtimeDependencies = lib.optionals stdenv.hostPlatform.isLinux [
    vulkan-loader wayland libx11 libxcursor libxi libxkbcommon libxrandr
  ];
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 brush_app "$out/bin/brush-splat"
    install -Dm644 LICENSE "$out/share/licenses/brush-splat/LICENSE"
    runHook postInstall
  '';

  meta = {
    description = "Local Gaussian splatting trainer and viewer (upstream release binary)";
    homepage = "https://github.com/ArthurBrussee/brush";
    license = lib.licenses.asl20;
    mainProgram = "brush-splat";
    platforms = builtins.attrNames releases;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
})
