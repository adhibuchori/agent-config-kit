### Next.js app (agent-fe-nextjs)

- Lite profile: this plugin's rules, traps and check scripts are not installed here.
  `/agent-fe-nextjs:sync --answer profile=full` adds them, after a draft.
- `generated-guard` refuses hand edits to the paths `generatedPaths` lists in `.claude/agent-config.json`
  (copy `.claude/agent-config.example.json`): change the source and run its generator.
