# grok-patches (forge-nix)

Nix flake and source patches for **SuperGrok OAuth** on [forge](https://forgecode.dev) and **Composer / Grok Build** models on [Hermes Agent](https://github.com/NousResearch/hermes-agent).

Use a **flake**, not a custom Nix channel. Flakes give you pinned inputs, reproducible builds, and a single URL for nix-darwin / home-manager. A `nix-channel` only makes sense if you need legacy non-flake `nix-env` consumers; this repo targets flake-based systems.

## Patches

| Patch | Upstream | What it adds |
|-------|----------|--------------|
| [`patches/forge-supergrok.patch`](patches/forge-supergrok.patch) | [tailcallhq/forgecode](https://github.com/tailcallhq/forgecode) `v2.13.11` | xAI OAuth on `xai` + `grok_build` provider (`cli-chat-proxy.grok.com`), Grok CLI headers |
| [`patches/hermes-composer.patch`](patches/hermes-composer.patch) | [NousResearch/hermes-agent](https://github.com/NousResearch/hermes-agent) `4e6d05c6a` | Composer models in `xai-oauth` picker, per-model routing to cli-chat-proxy |

See [`docs/`](docs/) for design notes and proxy verification.

## Quick start

### Build patched forge

```bash
nix build github:CodeJoule/forge-nix#forge
./result/bin/forge --version
./result/bin/forge provider list --porcelain | rg -i 'xai|grok'
```

### Apply Hermes patch (editable install)

```bash
cd ~/.hermes/hermes-agent   # or your checkout
curl -L https://github.com/CodeJoule/forge-nix/raw/master/patches/hermes-composer.patch -o /tmp/hermes-composer.patch
git apply --check /tmp/hermes-composer.patch
git apply /tmp/hermes-composer.patch
```

Then `hermes model` → pick `grok-composer-2.5-fast` or `grok-build` (requires existing `xai-oauth` / SuperGrok login).

### nix-darwin (flake input)

```nix
{
  inputs.forge-nix.url = "github:CodeJoule/forge-nix";

  outputs = { self, nix-darwin, forge-nix, ... }: {
    darwinConfigurations."hostname" = nix-darwin.lib.darwinSystem {
      modules = [
        ({ pkgs, ... }: {
          environment.systemPackages = [
            forge-nix.packages.${pkgs.system}.forge
          ];
        })
      ];
    };
  };
}
```

Copy [`patches/forge-supergrok.patch`](patches/forge-supergrok.patch) into your nix-darwin tree if you inline the derivation instead of using this flake as an input. See [`integration-snippet.nix`](integration-snippet.nix).

Hermes is not packaged here yet (upstream uses uv2nix + Node + Electron). Consume [`patches/hermes-composer.patch`](patches/hermes-composer.patch) on a Hermes checkout or wait for a future `packages.hermes-composer` once upstream merges equivalent support.

## Layout

```
patches/           # source patches (version-pinned in README + docs)
flake.nix          # builds packages.forge
docs/              # design + investigation notes
integration-snippet.nix
```

## Verify patches apply

```bash
# forge (against v2.13.11 tag)
git clone --depth 1 --branch v2.13.11 https://github.com/tailcallhq/forgecode /tmp/forgecode
git -C /tmp/forgecode apply --check patches/forge-supergrok.patch

# hermes (against pinned commit)
git -C ~/.hermes/hermes-agent fetch origin 4e6d05c6a
git -C ~/.hermes/hermes-agent checkout 4e6d05c6a
git -C ~/.hermes/hermes-agent apply --check patches/hermes-composer.patch
```