---
name: leech-dev
description: Develop, debug, and verify leech (Blood 0.0.23) across transport, pool, registry, parser, engine, and MCP.
---

# Developing leech

## Workspace layout
- `pkg/model`: shared ADTs (`Post`, `User`, `Article`, `FeedResult`, `CookieAccount`).
- `pkg/config_store`: TOML config and cookie loader (`~/.config/leech/`).
- `pkg/store`: `linear struct Store` over `bsqlite` WAL + FTS5 (`leech.db`). Always close with `leech.store.close(move s)`.
- `pkg/registry`: dynamic GraphQL op catalog (`fa0311/TwitterInternalAPIDocument` + live `x.com` JS bundle scan).
- `pkg/txid`: `x-client-transaction-id` signing.
- `pkg/pool`: `linear struct CookieLease`, per-`(account, bucket)` rate-limit state, `classify_x_error`.
- `pkg/parser`: zero-copy GraphQL, Article-to-Markdown, and FxTwitter parser.
- `pkg/engine`: wave-based parallel dispatch, shape-aware timeline validation (`ExpectShape.Timeline`), cookie affinity (`kv_meta` `"affinity:<label>"`), full-features fallback, dual `refresh_op` self-healing.
- `pkg/mcp` & `pkg/cli`: 6-tool MCP server (stdio + HTTP) and CLI.

## Verification loop (run serially, never in parallel)
```bash
blood check && blood test --all-reaching && blood build leech.app.main -o ./leech --release
```

## Key invariants
- Every `ExpectShape.Timeline` call must verify an `instructions` array under `data` before accepting HTTP 200; empty envelopes (`{"data":{"list":{"tweets_timeline":{}}}}`) must release without penalizing cookie health and scan other healthy cookies.
- Any `SchemaDrift` (`400`/`404`/`422`, `PersistedQueryNotFound`, `features cannot be null`) retries full features first, then self-heals via `refresh_from_live_x` with `sync_from_github` fallback.
- Blood quirks: enumerate error variants in multi-error `catch` blocks; escape literal `$` as `$$`; never reassign linear `Result<CookieLease, PoolError>` variables in place.
