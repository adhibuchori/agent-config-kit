### FastAPI + LLM service (agent-ai-fastapi)

- Lite profile: this plugin's rules, traps and check scripts are not installed here.
  `/agent-ai-fastapi:sync --answer profile=full` adds them, after a draft.
- `migration-guard` refuses hand edits to generated Alembic revisions in the folders `migrationsDirs` lists
  in `.claude/agent-config.json` (copy `.claude/agent-config.example.json`).
