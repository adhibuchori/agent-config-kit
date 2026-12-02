### Docs site (agent-docs-nextra)

- Lite profile: this plugin's rules, traps and check scripts are not installed here.
  `/agent-docs-nextra:sync --answer profile=full` adds them, after a draft.
- `generated-guard` refuses hand edits to `generatedPaths` (`.claude/agent-config.json`): change the source
  and run its generator.
