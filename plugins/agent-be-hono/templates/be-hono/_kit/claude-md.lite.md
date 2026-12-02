### Bun + Hono API (agent-be-hono)

- Lite profile: this plugin's rules, traps and check scripts are not installed here.
  `/agent-be-hono:sync --answer profile=full` adds them, after a draft.
- `migration-guard` refuses hand edits to generated Drizzle migrations in the folders `migrationsDirs`
  lists in `.claude/agent-config.json` (copy `.claude/agent-config.example.json`).
