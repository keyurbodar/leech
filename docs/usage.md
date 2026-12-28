# leech Usage & Config

## Commands

```bash
leech registry sync
leech post 20
leech thread https://x.com/user/status/1234567890
leech article https://x.com/user/status/1234567890
leech posts @base --articles -n 100
leech posts @RobinhoodCrypto -n 1000
leech list https://x.com/i/lists/1799756060627968490 --since 48h
leech search "from:karpathy" -n 10
leech cache search "transformer" -n 10
leech user @elonmusk @karpathy
leech cookies status
leech daemon
```

Flags: `--format markdown|json|ndjson|compact`, `--config <PATH>`, `--cookies <PATH>`, `--fresh`, `--budget <N>`.

## Config

Config and cookies live in `~/.config/leech/` (override with `LEECH_CONFIG` / `LEECH_COOKIES`):

```bash
leech cookies import /path/to/cookies.json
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
```

## MCP

6 tools: `get_post`, `get_posts`, `get_user`, `search`, `query_cache`, `status`.

```bash
leech mcp --transport stdio
leech mcp --transport http --listen 127.0.0.1:8787
```

## Build from source

Requires `blood` (`0.0.23`) and Clang 16+:

```bash
blood pkg lock
blood test --all-reaching
blood build leech.app.main -o ./leech --release
```
