# Composer bridge: cli-chat-proxy → forge

Date: 2026-06-14

## Summary

Grok Composer (`grok-composer-2.5-fast`) is served on `cli-chat-proxy.grok.com/v1`, not `api.x.ai`. Bridging it into forge is **technically feasible** but requires a separate provider with OAuth session auth and Grok-CLI identity headers. `XAI_API_KEY` does not work on the proxy.

**Recommendation now that daily driver is `grok` CLI:** use Grok for Composer; keep forge on `xai` + `XAI_API_KEY` for dev-API models (`grok-code-fast-1`, etc.). The `grok_build` provider below is for optional forge access if you OAuth-login that provider separately.

## Verified proxy behavior

| Endpoint | Auth | Result |
|----------|------|--------|
| `GET /v1/models` | Session token + `X-XAI-Token-Auth: xai-grok-cli` | 200 — lists `grok-build`, `grok-composer-2.5-fast` |
| `POST /v1/chat/completions` | Session token only (no version header) | **426** — `"Your Grok CLI version (none) is outdated..."` |
| `POST /v1/chat/completions` | Session token + `x-grok-client-version: 0.2.51` + `X-XAI-Token-Auth` + `x-grok-model-override` | **200** — streaming works |

### Required headers (inference)

| Header | Value | Notes |
|--------|-------|-------|
| `Authorization` | `Bearer <session JWT>` | From `grok login` / OAuth with `grok-cli:access` scope |
| `X-XAI-Token-Auth` | `xai-grok-cli` | Auth middleware selector |
| `x-grok-client-version` | e.g. `0.2.51` | **This is the 426 gate** (not `x-grok-cli-version`) |
| `x-grok-model-override` | model id | Proxy routes by header, not JSON body |
| `User-Agent` | `xai-grok-workspace/<version>` | Sent by grok binary |

Override version via `GROK_CLIENT_VERSION` env when using forge's `grok_build` provider.

## Why `xai` provider cannot serve Composer

- forge `xai` → `api.x.ai/v1` — dev API, `XAI_API_KEY`, no Composer models
- Composer → `cli-chat-proxy.grok.com/v1` — subscription session tokens only
- Leaving `XAI_API_KEY` in nix-darwin is fine; it only affects the `xai` provider

## Implementation (in `src-check`)

New provider `grok_build` (display name: Grok Build, same id style as `claude_code`):

- URL: `https://cli-chat-proxy.grok.com/v1/chat/completions`
- Models: dynamic from `/v1/models` (requires OAuth login)
- Auth: OAuth code + device only (same xAI client/scopes as SuperGrok patch)
- Rust: `openai.rs` injects proxy headers per request (`ProviderId::GROK_BUILD`)

### Usage (when you want Composer in forge)

```bash
# Separate from XAI_API_KEY — does not remove or shadow it
forge provider login grok_build
forge agent --model grok_build/grok-composer-2.5-fast
```

OAuth session from forge login should work if token includes `grok-cli:access` (same scopes as grok CLI). Not tested end-to-end in forge yet — proxy curl test passed.

## Out of scope / rejected

- Spoofing grok CLI binary identity beyond documented headers
- Sharing `~/.grok/auth.json` into forge automatically
- Removing or changing `XAI_API_KEY` nix-darwin config