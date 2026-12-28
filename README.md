# leech

Fast, quota-aware X (Twitter) CLI, MCP server, and scheduler. Single standalone binary with no Python, Node, or browser dependencies.

## What it does

- Pulls posts, threads, long posts, full X Articles (Markdown), profiles, lists, and searches without burning API quota.
- Rotates across a multi-cookie pool with automatic failover, per-list cookie affinity, and self-healing GraphQL query IDs.
- Caches everything in local SQLite (WAL + FTS5) so repeated reads and offline search cost 0 API calls.
- Runs as a CLI, cron daemon, or 6-tool MCP server (`stdio` and HTTP).

## Install (Linux `x86_64`)

```bash
curl -fsSL https://raw.githubusercontent.com/keyurbodar/leech/main/install.sh | sh
```

Import cookies and sync X's operation catalog:

```bash
leech cookies import /path/to/cookies.json
leech registry sync
```

## Docs & Agent Guide

- Full CLI commands, TOML config, MCP, and build instructions: [docs/usage.md](docs/usage.md)
- Agent routing and rules: [AGENTS.md](AGENTS.md)
