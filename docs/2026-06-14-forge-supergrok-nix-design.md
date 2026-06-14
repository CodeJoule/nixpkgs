# Design: Patched forge (v2.13.11 + SuperGrok OAuth) via Nix-Darwin

Date: 2026-06-14

## Goal

Build forge `v2.13.11` with the SuperGrok / xAI OAuth feature from PR #3438
(only the 3 OAuth-relevant files, not the CachyOS packaging cruft) as a Nix
package, and install it via nix-darwin, replacing the current
unmanaged `~/.local/bin/forge`.

## Background (verified facts)

- forge repo: `tailcallhq/forgecode`, public, Apache-2.0 (GitHub API). Upstream
  flake declares MIT in `meta`; repo LICENSE is Apache-2.0.
- Latest release = `v2.13.11` (2026-06-14). Local binary already on it.
- PR #3438 "feat(provider): add xAI / SuperGrok OAuth (loopback + device-code)"
  is **closed, unmerged**, self-closed by author `christophacham`. No replacement PR.
- PR touches 11 files / 1716 additions, but only **3 files** are the OAuth feature:
  - `crates/forge_infra/src/auth/strategy.rs` (+62, tests)
  - `crates/forge_repo/src/provider/provider.json` (+39, catalog entry)
  - `crates/forge_repo/src/provider/provider_repo.rs` (+78, tests)
  The other 8 files are CachyOS distro packaging — dropped.
- PR adds **no** Cargo.toml / Cargo.lock changes → no new deps → cargo lock hash stable.
- Patch (3 files) applies cleanly against the `v2.13.11` tag: `git apply --check` exits 0.
- forge repo ships its own `flake.nix` using `rustPlatform.buildRustPackage`;
  we mirror its exact build inputs. Upstream sets `doCheck = false` and derives
  version from `APP_VERSION` env (devShell pins `0.1.0-dev`).
- Source hash (prefetched): `sha256-fCVgErQwBClKoHdfDJy/PI6x0L/R6TuaUpsWTMbaUMk=`

## Decisions

- **Patch scope:** only the 3 OAuth files (clean, minimal).
- **Source:** `fetchFromGitHub` pinned to `v2.13.11` + apply local patch. Reproducible.
- **Up to date:** base on v2.13.11 (current latest). No nixpkgs input bump.
- **Validation:** build a standalone flake first; only after `./result/bin/forge`
  verifies do we wire into `/etc/nix-darwin/flake.nix`.

## Architecture

Two artifacts (standalone phase):

1. `forge-supergrok.patch` — 3-file OAuth diff extracted from #3438.
2. `flake.nix` (standalone, in `~/Developer/forge-nix`) — a `buildRustPackage`
   derivation:
   - `src = fetchFromGitHub { owner="tailcallhq"; repo="forgecode"; rev="v2.13.11"; hash=<above>; }`
   - `cargoLock.lockFile = "${src}/Cargo.lock"; allowBuiltinFetchGit = true;`
   - `patches = [ ./forge-supergrok.patch ]`
   - `cargoBuildFlags / cargoInstallFlags = ["-p" "forge_main" "--bin" "forge"]`
   - nativeBuildInputs: cmake nasm perl pkg-config protobuf
   - buildInputs (darwin): sqlite libiconv apple-sdk
   - `PROTOC`, `PROTOC_INCLUDE`, `APP_VERSION = "2.13.11"`
   - `doCheck = false`

Integration phase (after standalone passes): port the same derivation into the
`configuration` let-binding of `/etc/nix-darwin/flake.nix`, add to
`environment.systemPackages`, `darwin-rebuild switch`, then remove the old
`~/.local/bin/forge` after confirming PATH precedence.

## Data flow

`darwin-rebuild switch` → Nix fetches pinned v2.13.11 tarball (hash-checked) →
applies patch → `cargo build -p forge_main --bin forge` → installs `bin/forge`
into system profile → PATH.

## Hashes / two-pass

Source hash known. `cargoLock.lockFile` avoids a vendor hash entirely. If a
git-dependency hash is requested, fill from the "got:" error and rebuild.

## Testing

1. Standalone `nix build` in `~/Developer/forge-nix`.
2. `./result/bin/forge --version` == 2.13.11.
3. `./result/bin/forge provider list --porcelain | grep -i xai` present.
4. `./result/bin/forge provider login --help` / login flow shows OAuth options
   (oauth_code / oauth_device) for xai.
5. Only then integrate into nix-darwin.

## Risks

- First build is a full Rust compile (10+ min). Accepted.
- PATH: `~/.local/bin` may shadow Nix profile. Will check order, then remove old
  binary deliberately (not blindly).
- Patch offset drift: already disproven (`git apply --check` = 0) for v2.13.11.

## Out of scope

- CachyOS packaging files from the PR.
- Bumping nixpkgs flake inputs.
- Pushing a GitHub fork (local patch only).
