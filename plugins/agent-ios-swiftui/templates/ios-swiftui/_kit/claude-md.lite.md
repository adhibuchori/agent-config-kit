### iOS app (agent-ios-swiftui)

- Lite profile: this plugin's rules, traps and check scripts are not installed here.
  `/agent-ios-swiftui:sync --answer profile=full` adds them, after a draft.
- `generated-guard` refuses hand edits to `generatedPaths` (`.claude/agent-config.json`): the generated API
  client and the copied OpenAPI spec change at their source.
