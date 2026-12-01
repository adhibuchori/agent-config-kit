### Rust + Axum service (agent-be-axum)

- Lite profile: this plugin's rules, traps and check scripts are not installed here.
  `/agent-be-axum:sync --answer profile=full` adds them, after a draft.
- `migration-guard` keeps the sqlx migrations in `appendOnlyMigrationsDirs` append-only once a protected
  branch has them, and `generated-guard` refuses hand edits to `generatedPaths`
  (`.claude/agent-config.json`).
