---
name: leech-ops
description: Use leech CLI and MCP efficiently without burning X API quota.
---

# Operating leech

## Quota discipline
1. Check local cache first: `leech cache search "<query>" -n 20` costs 0 API calls.
2. Batch users: pass multiple handles to `leech user @a @b @c` (up to 100 in 1 call).
3. Use `--since 48h` and `--no-hydrate` when scanning timelines for volume; hydrate full threads/articles only on selected posts.
4. Use `--fresh` only when you explicitly need to bypass the local TTL cache.

## Common commands
```bash
leech list <list_id> -n 50 --format json
leech posts @handle -n 30 --format json
leech posts @handle --articles -n 20
leech search "<query>" -n 30 --format json
leech thread <post_id_or_url>
leech article <post_id_or_url>
leech user @h1 @h2 @h3
leech cookies status
leech registry sync
```

## Self-healing behavior
- Private/owner-scoped lists automatically scan healthy cookies on first run and cache `affinity:list:<id>` in `leech.db` so subsequent runs hit the owner cookie on attempt #1.
- Stale query IDs auto-heal from `x.com` bundles and GitHub catalog without manual intervention.
