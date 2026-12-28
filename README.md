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

Measured live against `api.x.com` (cold `--fresh` runs vs resident daemon `leech mcp --transport http`):

| Workload | Wall Time | API Calls | Returned |
| :--- | ---: | ---: | :--- |
| Resident daemon: `@base` 50 full articles (194 KB) | **2.41 ms** | 0 | 50/50 full Markdown articles from RAM/SQLite |
| Resident daemon: `list 1799756060627968490` (100 posts, 136 KB) | **2.52 ms** | 0 | 100 deduplicated posts from RAM/SQLite |
| Resident daemon: `@RobinhoodCrypto` (100 posts, 73 KB) | **2.57 ms** | 0 | 100 deduplicated posts from RAM/SQLite |
| Offline FTS5 search (`leech cache search`) | **6.7 ms** | 0 | Full-text search across cached posts & articles |
| Cold `--fresh` `list 1799756060627968490 --since 48h --no-hydrate` | **1.91 s** | 2 | 200 items (283 posts), 0 duplicates |
| Cold `--fresh` `@base --articles -n 100` | **3.14 s** | 6 | 50/50 full Markdown articles, 0 duplicates |
| Cold `--fresh` `@RobinhoodCrypto -n 1000 --no-hydrate` (10-way sharded) | **16.4 s** | 91 | 1,000 items (1,136 posts), breaks 800-post cap |

## Install

Prebuilt Linux x86_64 binary (no toolchain required):

```bash
curl -fsSL https://raw.githubusercontent.com/keyurbodar/leech/main/install.sh | sh
```

Or build from source (`blood` `0.0.23` and Clang 16+):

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
