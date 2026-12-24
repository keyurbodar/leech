# leech

Fast, quota-aware X (Twitter) CLI, MCP server, and scheduler. Single native binary (11 MiB) with no Python, Node, or browser dependencies.

## Features

- **4-tier fetch waterfall**: local SQLite cache (WAL + FTS5) -> guest token for public posts -> multi-cookie pool -> `api.fxtwitter.com` v2 fallback.
- **Zero hardcoded API IDs**: syncs GraphQL query IDs, feature flags, and headers from `fa0311/TwitterInternalAPIDocument` with live `x.com` JS bundle fallback.
- **Multi-cookie pool & failover**: per-`(account, bucket)` rate-limit tracking, `read`/`bulk` lanes, automatic 0ms failover on HTTP 429, 401, 403, and locked-account responses.
- **Parallel & low-quota**: multi-cookie parallel fan-out across handles/lists, resumable watermark cursors, multi-account `SearchTimeline` batching, and built-in `x-client-transaction-id` signing.
- **Full content extraction**: posts, long posts (`note_tweet`), full X Articles (Markdown), self-threads, pinned tweets without duplication, media/MP4, cards, polls, and nested quotes up to depth 3.
- **Simple 6-tool MCP + automations**: stdio and HTTP/SSE MCP server, cron schedules, Lua 5.1 hooks, and live resource update events.

## Performance

Real live workloads against `api.x.com` (fresh, uncached `--fresh` runs, plus warm cache):

| Workload | Wall Time | API Calls | Returned |
| :--- | ---: | ---: | :--- |
| `@base --articles -n 100` (all articles) | 3.14 s | 6 | 50/50 full Markdown articles, 0 duplicates |
| `list 1799756060627968490 --since 48h` | 3.34 s | 3 | 204 items (290 posts, 165 users, 5 articles, 63 quotes) |
| `@RobinhoodCrypto -n 1000` (full timeline depth) | 25.93 s | 46 | 817 items (961 posts, 118 threads, 6 articles, 91 quotes) |
| 3-handle parallel fan-out (`--fresh`) | 1.70 s | 3 | Merged & deduplicated across 3 accounts |
| Live search (`POST SearchTimeline` + `txid`) | 0.68 s | 1 | Signed natively, resumable cursor |
| Warm-cache multi-handle feed | 14 ms | 0 | Served from SQLite cache |
| Offline FTS5 search (`leech cache search`) | 7 ms | 0 | Full-text search across cached posts & articles |

## Build

Requires `blood` (`0.0.22`) and Clang 16+:

```bash
blood pkg lock
blood test --all-reaching
blood build leech.app.main -o ./leech --release
```

## Config

Config and cookies live in `~/.config/leech/` (override with `LEECH_CONFIG` / `LEECH_COOKIES`):

```bash
./leech cookies import /path/to/cookies.json
```

`~/.config/leech/cookies.toml`:
```toml
[[accounts]]
id = "ck_live_01"
auth_token = "..."
ct0 = "..."
tasks = ["read", "bulk"]
labels = ["live"]
```

`~/.config/leech/config.toml`:
```toml
[general]
db_path = "~/.local/share/leech/leech.db"
cookies_path = "~/.config/leech/cookies.toml"
default_format = "markdown"

[fallback]
order = ["cache", "guest", "pool", "fxtwitter"]
fxtwitter_url = "https://api.fxtwitter.com"

[hydration]
max_quote_depth = 3
expand_articles = true
thread_mode = "stitch"

[pool]
park_at_remaining = 2
read_lane_reserve = 2
max_concurrency = 16

[[schedules]]
name = "ai_watch"
cron = "*/15 * * * *"
strategy = "search_multiplex"
targets = ["karpathy", "sama"]
script = "~/.config/leech/scripts/on_new_posts.lua"
emit_mcp_event = true
```

## Usage

```bash
./leech registry sync
./leech post 20
./leech thread https://x.com/user/status/1234567890
./leech article https://x.com/user/status/1234567890
./leech posts @base --articles -n 100
./leech posts @RobinhoodCrypto -n 1000
./leech list https://x.com/i/lists/1799756060627968490 --since 48h
./leech search "from:karpathy" -n 10
./leech cache search "transformer" -n 10
./leech user @elonmusk @karpathy
./leech cookies status
./leech daemon
```

Flags: `--format markdown|json|ndjson|compact`, `--config <PATH>`, `--cookies <PATH>`, `--fresh`, `--budget <N>`.

## MCP

6 tools: `get_post`, `get_posts`, `get_user`, `search`, `query_cache`, `status`.

```bash
./leech mcp --transport stdio
./leech mcp --transport http --listen 127.0.0.1:8787
```
