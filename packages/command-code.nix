{
  lib,
  buildNpmPackage,
  fetchurl,
  jq,
  makeWrapper,
  ripgrep,
}:

buildNpmPackage rec {
  pname = "command-code";
  version = "1.93.5";

  # Command Code (commandcode.ai) publishes the harness only as an npm tarball:
  # dist/ is prebundled, and the tarball ships no lockfile. The lockfile next to
  # this file was generated from this version's production dependencies
  # (`npm install --package-lock-only --omit=dev`) against the same package.json.
  src = fetchurl {
    url = "https://registry.npmjs.org/command-code/-/command-code-${version}.tgz";
    hash = "sha256-Xu5B0IGdgBp0b8q8pmfbYpdb0VkTSCWRQfy/M6pAfyw=";
  };

  sourceRoot = "package";

  # The published package lists unpublished @commandcode/* workspace packages and
  # platform-specific node-pty binaries as devDependencies. Dropping them keeps
  # the dependency fetch to the 51 runtime packages the vendored lockfile pins;
  # nothing here builds from source.
  postPatch = ''
    cp ${./command-code/package-lock.json} package-lock.json
    ${lib.getExe jq} 'del(.devDependencies)' package.json > package.json.new
    mv package.json.new package.json
  '';

  npmDepsHash = "sha256-X99c1JQ1bjjY+yLC2FIGmVSk3y2jAWuq7R/xkZRBArc=";

  # dist/ is already bundled; the build script is `tsup`, which the tarball omits.
  dontNpmBuild = true;

  nativeBuildInputs = [ makeWrapper ];

  # @vscode/ripgrep's postinstall (skipped in the sandbox) would place an `rg`
  # inside the package; point the wrappers at nixpkgs' ripgrep instead.
  postInstall = ''
    for bin in cmd cmdc command-code commandcode; do
      wrapProgram "$out/bin/$bin" --prefix PATH : ${lib.makeBinPath [ ripgrep ]}
    done
  '';

  meta = {
    description = "Command Code: coding agent that learns your coding taste";
    homepage = "https://commandcode.ai";
    # Proprietary, npm license field is UNLICENSED.
    license = lib.licenses.unfree;
    mainProgram = "cmd";
    sourceProvenance = [ lib.sourceTypes.binaryBytecode ];
  };
}
