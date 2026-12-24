<img src="assets/icon.svg" width="64" height="64" alt="">

# leech

A fast, quota-conscious X (Twitter) CLI, MCP server, and automation runtime written in [Blood](https://github.com/anomalyco/blood).

Single native binary (11 MiB), zero garbage collector, zero `unsafe` blocks, and zero external runtime dependencies (no Python, no Node, no browser).

## Features

- **4-tier zero-waste fetch waterfall**:
  1. **L1/L2 local cache**: in-memory cache + pure-Blood SQLite (`bsqlite`) with WAL mode, FTS5 full-text search, and adaptive TTLs (0 API calls).
  2. **Cookie-less guest token**: `TweetResultByRestId` via `/1.1/guest/activate.json` for public single-post reads (0 cookie burn).
  3. **Authenticated multi-cookie pool**: pull-based linear lease scheduler (`linear struct CookieLease`) across TOML accounts with per-`(account, bucket)` rate-limit tracking, `read`/`bulk` lane isolation, Web/iOS/Android bucket leveling, and 0ms mid-request failover on HTTP 429, 401, 403, and HTTP 200 GraphQL error codes (`32`, `64`, `88`, `89`, `226`, `326`).
  4. **FxTwitter v2 fallback**: automatic fallback to `api.fxtwitter.com` when cookies are exhausted or running in cookie-less mode.
- **Zero hardcoded GraphQL IDs**: dynamically syncs 943+ operations, feature flags, `fieldToggles`, and Chrome headers from `fa0311/TwitterInternalAPIDocument` using conditional `If-None-Match` ETags, with live unauthenticated `x.com/i/jf/` webpack and Vite JS bundle scraping if X deploys mid-day.
- **Pure-Blood `x-client-transaction-id` signer**: SHA-256, SVG animation parsing, and cubic bezier interpolation implemented natively in Blood (212 ns/iter) for `POST SearchTimeline`, `Followers`, and `Following`.
- **Parallel fan-out & low-quota hydration**:
  - 16-way cookie-striped parallel fan-out for multi-target feeds (`leech posts @a @b @c ...`).
  - Resumable watermark pagination (`top_cursor`, `bottom_cursor`, `newest_id`, `oldest_id`) stored in `bsqlite`.
  - Multi-account `SearchTimeline` multiplexing (`(from:a OR from:b ...) since_id:X` within X's 512-char query cap).
  - Unified content extraction: single posts, `note_tweet` long posts, full X Articles (DraftJS `content_state` to Markdown), pinned tweets merged without duplication, self-thread stitching, media/MP4 variants, cards, polls, and batched nested quote hydration capped at depth 3 with cycle detection.
- **Clean 6-tool MCP server**: stdio and Streamable HTTP/SSE transports over `pkg/jsonrpc`, with live `notifications/resources/updated` events and `notifications/cancelled` handling.
- **Hackable automations**: declarative POSIX cron schedules (`pkg/schedule`) and sandboxed Lua 5.1 scripts (`pkg/lua`) for custom filtering, caching, and MCP event triggers.

## Performance

Measured on Linux x86_64 (`blood bench` at `-O3`, plus live end-to-end timings):

| Benchmark / Operation | Median | Peak RSS |
| :--- | ---: | ---: |
| `mcp.bench_dispatch_ping` (JSON-RPC dispatch) | 150 ns/iter | 4.1 MiB |
| `pool.bench_pool_cycle_16` (acquire + release across 16 cookies) | 210 ns/iter | 4.1 MiB |
| `txid.bench_txid_generate` (`x-client-transaction-id` signing) | 212 ns/iter | 3.9 MiB |
| `store.bench_store_get_post` (`bsqlite` lookup) | 5.3 us/iter | 12.0 MiB |
| `engine.bench_stitch_self_threads_100` (100-post thread stitch) | 19.5 us/iter | 4.6 MiB |
| `engine.bench_dedup_feed_200` (200-post dedup) | 30.5 us/iter | 4.6 MiB |
| `mcp.bench_format_markdown_100` (100-post Markdown render) | 31.7 us/iter | 4.8 MiB |
| `parser.bench_timeline_20` (20-post zero-copy GraphQL parse) | 64.1 us/iter | 5.3 MiB |
| `parser.bench_article_100` (100-block DraftJS article to Markdown) | 94.1 us/iter | 4.7 MiB |
| Live offline FTS5 search (`./leech cache search`) | 7 ms | - |
| Live warm-cache multi-handle feed (`./leech posts @a @b @c`) | 14 ms | - |
| Live single post (`./leech post 20`) | 560 ms | - |
| Live `POST SearchTimeline` with `txid` (`./leech search`) | 675 ms | - |
| Live 3-handle fresh parallel fan-out (`--fresh`) | 1.70 s | - |

## Build

Requires [Blood](https://github.com/anomalyco/blood) (`0.0.22`) and Clang 16+:

```bash
blood pkg lock
blood check
blood test --all-reaching
blood build leech.app.main -o ./leech --release
```

## Configuration

All power-user settings live in TOML files under `~/.config/leech/` (override via `LEECH_CONFIG` and `LEECH_COOKIES`):

### `~/.config/leech/cookies.toml`

Import an existing `cookies.json` array or write TOML directly:

```bash
./leech cookies import /path/to/cookies.json
```

```toml
[[accounts]]
id = "ck_live_01"
auth_token = "..."
ct0 = "..."
tasks = ["read", "bulk"]
labels = ["live"]
```

### `~/.config/leech/config.toml`

```toml
[general]
db_path = "~/.local/share/leech/leech.db"
cookies_path = "~/.config/leech/cookies.toml"
default_format = "markdown"

[fallback]
order = ["cache", "guest", "pool", "fxtwitter"]
fxtwitter_url = "https://api.fxtwitter.com"
allow_multi_client_buckets = true

[hydration]
max_quote_depth = 3
expand_articles = true
thread_mode = "stitch"
max_thread_hydrations = 5

[cache]
timeline_ttl_sec = 180
recent_post_ttl_sec = 900
immutable_post_ttl_sec = 604800
profile_ttl_sec = 604800

[pool]
park_at_remaining = 2
read_lane_reserve = 2
max_in_flight_per_cookie = 2
max_concurrency = 16

[mcp]
transport = "stdio"
http_listen = "127.0.0.1:8787"
emit_events = true
run_scheduler = true

[[schedules]]
name = "ai_watch"
cron = "*/15 * * * *"
strategy = "search_multiplex"
targets = ["karpathy", "sama"]
script = "~/.config/leech/scripts/on_new_posts.lua"
emit_mcp_event = true
```

## CLI Usage

```bash
# Sync GraphQL query IDs and feature flags
./leech registry sync

# Single or batch posts (auto-batches via TweetResultsByRestIds)
./leech post 20
./leech post https://x.com/jack/status/20 1234567890 --format markdown

# Threads and full X Articles
./leech thread https://x.com/karpathy/status/...
./leech article https://x.com/user/status/...

# Unified feeds with parallel cookie fan-out and resumable cursors
./leech posts @karpathy @sama @elonmusk -n 20
./leech posts @karpathy -n 100 --format json
./leech list 1234567890 -n 50
./leech home -n 30
./leech bookmarks -n 30

# Live search (POST SearchTimeline + pure-Blood txid)
./leech search "from:karpathy" -n 10 --mode latest

# Offline FTS5 cache search (0 API calls)
./leech cache search "transformer" -n 10

# Profiles and cookie pool health
./leech user @elonmusk @karpathy
./leech cookies status
./leech cookies check

# Schedules and background daemon
./leech schedule list
./leech schedule run ai_watch
./leech daemon
```

Global flags: `--format markdown|json|ndjson|compact`, `--config <PATH>`, `--cookies <PATH>`, `--fresh`, `--budget <N>`.

## MCP Server

Leech exposes 6 focused MCP tools so agents stay fast and context windows stay clean:

| Tool | Arguments | Purpose |
| :--- | :--- | :--- |
| `get_post` | `target` (ID, URL, or array) | Fetch 1 or batch posts with articles, nested quotes (<= 3), media, polls, and threads. |
| `get_posts` | `target` (`@handle`, `list:<id>`, `home`, `bookmarks`, or array), `limit?`, `cursor?` | Parallel deduplicated feed with resumable pagination. |
| `get_user` | `target` (`@handle`, ID, or array) | Fetch 1 or batch user profiles. |
| `search` | `query`, `limit?`, `cursor?` | Live X search with resumable cursor. |
| `query_cache` | `query`, `limit?` | Instant 0-quota offline FTS5 search. |
| `status` | none | Account pool health, cache size, registry ops, and active schedules. |

Run over stdio (for Claude Desktop, Cursor, T3 Code, OpenCode, etc.) or Streamable HTTP:

```bash
./leech mcp --transport stdio
./leech mcp --transport http --listen 127.0.0.1:8787
```

## Hackable Lua 5.1 Automations

Drop scripts into `~/.config/leech/scripts/` and wire them into `[[schedules]]` in `config.toml`:

```lua
function on_posts(posts)
  for _, p in ipairs(posts) do
    if p.has_article or string.find(p.text, "release") then
      leech.emit_event("ai_watch", "New release from @" .. p.author_handle, { p.id })
    end
  end
end
```

## Architecture

```text
leech/
├── workspace.blood          # Blood workspace + capability grants
├── pkg/
│   ├── model/               # Canonical ADTs (Post, Article, User, FeedResult, ThreadView)
│   ├── config_store/        # TOML config & cookie pool loader (pkg/toml)
│   ├── store/               # Pure-Blood SQLite (bsqlite WAL + FTS5 + cursors + quotas)
│   ├── registry/            # Dynamic GraphQL registry (TwitterInternalAPIDocument + live JS)
│   ├── transport/           # shareable service Transport, http.Client.Reactor + brotli, FxTwitter
│   ├── txid/                # Pure-Blood x-client-transaction-id generator
│   ├── pool/                # Linear-lease cookie pool, failover state machine, guest tokens
│   ├── parser/              # Zero-copy std.json.Doc GraphQL, DraftJS Article & FxTwitter parser
│   ├── engine/              # 4-tier waterfall, 16-way fan-out, hydration, thread stitch, multiplex
│   ├── automation/          # Cron scheduler (pkg/schedule) + sandboxed Lua 5.1 (pkg/lua)
│   ├── mcp/                 # 6-tool MCP server (pkg/jsonrpc stdio + HTTP/SSE + live events)
│   └── cli/                 # @derive(cli.Command) CLI and output formatters
└── app/leech/               # Unified native binary entrypoint
```
