# Working with leech

`leech` is a Blood (`0.0.23`) X (Twitter) CLI, MCP server, and scheduler. Read the matching skill before making changes or running bulk queries.

| Task | Read |
|---|---|
| Edit Blood code, parser, pool, or tests | [skills/leech-dev/SKILL.md](skills/leech-dev/SKILL.md) |
| Run `leech` CLI / MCP as an operator or agent | [skills/leech-ops/SKILL.md](skills/leech-ops/SKILL.md) |

## Hard rules
- Never run `blood check`, `blood test`, or `blood build` in parallel (shared store).
- Never commit cookies, `cookies.toml`, `.db` files, or print raw `auth_token` / `ct0` values.
- Never hardcode X GraphQL query IDs or feature flags; they come from `leech.registry`.
