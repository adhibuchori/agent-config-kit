#!/usr/bin/env bats
# agent-bridge: the kit's hooks, run for Codex, Grok Build (cursor is its desktop app, grok its
# terminal version), Gemini CLI and Antigravity. Each test sends the payload that agent's
# documentation describes and reads the answer in that agent's protocol. The refusals are the hooks'
# own: the bridge holds no guard rule.

load ../helpers/common

setup() {
  kit_isolate "$BATS_TEST_TMPDIR/iso"
  unset AGENT_KIT_ANSWERS CURSOR_PROJECT_DIR GEMINI_PROJECT_DIR GROK_HOOK_EVENT
  BRIDGE="$CORE/bin/agent-bridge"
  P="$BATS_TEST_TMPDIR/proj"
  new_repo "$P" feature/work
  printf '{\n  "name": "app"\n}\n' >"$P/package.json"
  stack_args "$KIT_ROOT/plugins/agent-fe-nextjs" fe-nextjs "$P"
  setup_now
  printf '{"generatedPaths": ["src/lib/api/generated"]}\n' >"$P/.claude/agent-config.json"
  mkdir -p "$P/src/lib/api/generated" "$P/src/app"
}

# $1 agent, $2 phase, $3 payload: the bridge as the agent's hook runner starts it.
bridge() { printf '%s' "$3" | "$BRIDGE" "$1" "$2"; }

# $1 tool, $2 its input as JSON: the payload of Grok Build's terminal version, which writes each field
# in camelCase and most of them in snake_case as well.
grok_payload() {
  printf '{"hookEventName": "pre_tool_use", "hook_event_name": "PreToolUse", "sessionId": "s", "session_id": "s", "cwd": "%s", "workspaceRoot": "%s", "permissionMode": "default", "toolName": "%s", "tool_name": "%s", "toolUseId": "t", "toolInput": %s, "tool_input": %s, "toolInputTruncated": false}' \
    "$P" "$P" "$1" "$1" "$2" "$2"
}

# $1 a JSON document, $2 a python expression over `d`.
field() { python3 -c 'import json, sys; d = json.loads(sys.argv[1]); print(eval(sys.argv[2]))' "$1" "$2"; }

# shellcheck disable=SC2154 # output, stderr and status are set by bats' run
@test "codex: a refused shell command comes back as permissionDecision deny with the hook's reason" {
  run -0 --separate-stderr bridge codex pre-tool "$(bash_payload "$P" "git push --force origin main")"
  [ "$(field "$output" 'd["hookSpecificOutput"]["permissionDecision"]')" = deny ]
  [ "$(field "$output" 'd["hookSpecificOutput"]["hookEventName"]')" = PreToolUse ]
  [[ "$(field "$output" 'd["hookSpecificOutput"]["permissionDecisionReason"]')" == "[safety] BLOCKED: pushing to a protected branch"* ]]
  run -0 --separate-stderr bridge codex pre-tool "$(bash_payload "$P" "git status")"
  [ -z "$output" ]
}

@test "codex: a command sent as argv is read as its script, and an apply_patch is judged file by file" {
  run -0 bridge codex pre-tool "{\"cwd\": \"$P\", \"tool_name\": \"Bash\", \"tool_input\": {\"command\": [\"bash\", \"-lc\", \"git reset --hard HEAD~1\"]}}"
  [ "$(field "$output" 'd["hookSpecificOutput"]["permissionDecision"]')" = deny ]
  patch='*** Begin Patch\n*** Update File: src/app/page.tsx\n@@\n-a\n+b\n*** Add File: src/lib/api/generated/client.ts\n+export {}\n*** End Patch'
  run -0 bridge codex pre-tool "{\"cwd\": \"$P\", \"tool_name\": \"apply_patch\", \"tool_input\": {\"command\": \"$patch\"}}"
  [ "$(field "$output" 'd["hookSpecificOutput"]["permissionDecision"]')" = deny ]
  [[ "$output" == *"[generated-guard]"* ]]
  patch='*** Begin Patch\n*** Update File: src/app/page.tsx\n@@\n-a\n+b\n*** End Patch'
  run -0 bridge codex pre-tool "{\"cwd\": \"$P\", \"tool_name\": \"apply_patch\", \"tool_input\": {\"command\": \"$patch\"}}"
  [ -z "$output" ]
  # A patch that names no file cannot be judged, so it is refused.
  run -0 bridge codex pre-tool "{\"cwd\": \"$P\", \"tool_name\": \"apply_patch\", \"tool_input\": {\"command\": \"nothing here\"}}"
  [[ "$(field "$output" 'd["hookSpecificOutput"]["permissionDecisionReason"]')" == *"an apply_patch call names no file, so the call was not checked."* ]]
}

@test "cursor: preToolUse answers permission deny or allow, for the Shell tool and for a write" {
  run -0 bridge cursor pre-tool "{\"hook_event_name\": \"preToolUse\", \"tool_name\": \"Shell\", \"tool_input\": {\"command\": \"git commit --no-verify -m x\", \"working_directory\": \"$P\"}, \"cwd\": \"$P\", \"workspace_roots\": [\"$P\"]}"
  [ "$(field "$output" 'd["permission"]')" = deny ]
  [ "$(field "$output" 'd["user_message"] == d["agent_message"]')" = True ]
  [[ "$(field "$output" 'd["agent_message"]')" == "[safety] BLOCKED: skipping the pre-commit gate"* ]]
  run -0 bridge cursor pre-tool "{\"hook_event_name\": \"preToolUse\", \"tool_name\": \"Shell\", \"tool_input\": {\"command\": \"ls\", \"working_directory\": \"$P\"}, \"cwd\": \"$P\", \"workspace_roots\": [\"$P\"]}"
  [ "$output" = '{"permission": "allow"}' ]
  run -0 bridge cursor pre-tool "{\"hook_event_name\": \"preToolUse\", \"tool_name\": \"Write\", \"tool_input\": {\"file_path\": \"$P/src/lib/api/generated/client.ts\"}, \"cwd\": \"$P\", \"workspace_roots\": [\"$P\"]}"
  [ "$(field "$output" 'd["permission"]')" = deny ]
  # A tool the kit has no hook for (a read) is allowed without running anything.
  run -0 bridge cursor pre-tool "{\"hook_event_name\": \"preToolUse\", \"tool_name\": \"Read\", \"tool_input\": {\"file_path\": \"$P/package.json\"}, \"cwd\": \"$P\"}"
  [ "$output" = '{"permission": "allow"}' ]
}

@test "grok: a refusal is decision deny with exit 2, for a command and for an edit by its own tool names" {
  run -2 bridge grok pre-tool "$(grok_payload run_terminal_command '{"command": "git push --force origin main", "description": "d"}')"
  [ "$(field "$output" 'd["decision"]')" = deny ]
  [[ "$(field "$output" 'd["reason"]')" == "[safety] BLOCKED: pushing to a protected branch"* ]]
  run -0 bridge grok pre-tool "$(grok_payload run_terminal_command '{"command": "npm test"}')"
  [ "$output" = '{"decision": "allow"}' ]
  # A background command, and a shell under a name the bridge has never seen, are commands too.
  run -2 bridge grok pre-tool "$(grok_payload monitor '{"command": "git reset --hard HEAD~1", "description": "d"}')"
  run -2 bridge grok pre-tool "$(grok_payload run_anything '{"command": "git reset --hard HEAD~1"}')"
  local generated="$P/src/lib/api/generated/client.ts" page="$P/src/app/page.tsx" tool
  for tool in search_replace hashline_edit write; do
    run -2 bridge grok pre-tool "$(grok_payload "$tool" "{\"file_path\": \"$generated\"}")"
    [[ "$(field "$output" 'd["reason"]')" == *"[generated-guard]"* ]]
    run -0 bridge grok pre-tool "$(grok_payload "$tool" "{\"file_path\": \"$page\"}")"
    [ "$output" = '{"decision": "allow"}' ]
  done
  # The tool sets it keeps from other agents: OpenCode's edit, Codex's apply_patch, Cursor's StrReplace.
  run -2 bridge grok pre-tool "$(grok_payload edit "{\"filePath\": \"$generated\"}")"
  run -2 bridge grok pre-tool "$(grok_payload apply_patch '{"patch": "*** Begin Patch\n*** Update File: src/app/page.tsx\n+b\n*** Delete File: src/lib/api/generated/client.ts\n*** End Patch"}')"
  run -2 bridge grok pre-tool "$(grok_payload StrReplace "{\"path\": \"$generated\"}")"
  run -0 bridge grok pre-tool "$(grok_payload read_file "{\"target_file\": \"$generated\"}")"
  [ "$output" = '{"decision": "allow"}' ]
}

@test "grok: a call that does not show what it does is refused" {
  run -2 bridge grok pre-tool "$(grok_payload run_terminal_command '{"description": "d"}')"
  [[ "$(field "$output" 'd["reason"]')" == *"a run_terminal_command call holds no command, so the call was not checked." ]]
  run -2 bridge grok pre-tool "$(grok_payload write '{"content": "x"}')"
  [[ "$output" == *"a write call names no file"* ]]
  run -2 bridge grok pre-tool "$(grok_payload db-prod__execute_sql '{"tool_name": "db-prod__execute_sql", "tool_input_file": "/tmp/a.json"}')"
  [[ "$output" == *"does not show its arguments"* ]]
  run -2 bridge grok pre-tool "{\"cwd\": \"$P\", \"toolInput\": {\"command\": \"ls\"}}"
  [[ "$output" == *"the payload names no tool"* ]]
  # Over 128 KiB the input is cut and sent as a string.
  run -2 bridge grok pre-tool "{\"cwd\": \"$P\", \"toolName\": \"run_terminal_command\", \"toolInput\": \"{\\\"command\\\": \\\"echo aaa [truncated]\", \"toolInputTruncated\": true}"
  [[ "$output" == *"over 128 KiB"* ]]
}

@test "grok: started from .cursor/hooks.json, the terminal version still gets the refusal it reads" {
  run -2 bridge cursor pre-tool "$(grok_payload run_terminal_command '{"command": "git push --force origin main"}')"
  [ "$(field "$output" 'd["decision"]')" = deny ]
  cd "$P"
  GROK_HOOK_EVENT=pre_tool_use run -2 bridge cursor pre-tool 'not json'
  [ "$(field "$output" 'd["decision"]')" = deny ]
  # The desktop app keeps its own form, whatever the environment says.
  GROK_HOOK_EVENT=pre_tool_use run -0 bridge cursor pre-tool "{\"hook_event_name\": \"preToolUse\", \"tool_name\": \"Shell\", \"tool_input\": {\"command\": \"git push --force origin main\"}, \"cwd\": \"$P\"}"
  [ "$(field "$output" 'd["permission"]')" = deny ]
}

@test "gemini: a refusal is exit 2 with the reason on stderr, and an allowed call prints nothing" {
  run -2 --separate-stderr bridge gemini pre-tool "{\"session_id\": \"s\", \"cwd\": \"$P\", \"hook_event_name\": \"BeforeTool\", \"tool_name\": \"run_shell_command\", \"tool_input\": {\"command\": \"git push --force origin main\"}}"
  [ -z "$output" ]
  [[ "$stderr" == "[safety] BLOCKED: pushing to a protected branch"* ]]
  run -0 --separate-stderr bridge gemini pre-tool "{\"cwd\": \"$P\", \"tool_name\": \"run_shell_command\", \"tool_input\": {\"command\": \"git status\"}}"
  [ -z "$output" ] && [ -z "$stderr" ]
  run -2 --separate-stderr bridge gemini pre-tool "{\"cwd\": \"$P\", \"tool_name\": \"replace\", \"tool_input\": {\"file_path\": \"$P/src/lib/api/generated/client.ts\", \"old_string\": \"a\", \"new_string\": \"b\"}}"
  [[ "$stderr" == *"[generated-guard]"* ]]
}

@test "antigravity: a refusal is decision deny with a reason, and allow hands the call to its own policy" {
  run -0 bridge antigravity pre-tool "{\"conversationId\": \"c\", \"cwd\": \"$P\", \"workspacePaths\": [\"$P\"], \"hookEventName\": \"PreToolUse\", \"toolCall\": {\"id\": \"1\", \"name\": \"run_command\", \"args\": {\"CommandLine\": \"git push --force origin main\", \"WaitMsBeforeAsync\": 5000}}, \"stepIdx\": 3}"
  [ "$(field "$output" 'd["decision"]')" = deny ]
  [[ "$(field "$output" 'd["reason"]')" == "[safety] BLOCKED: pushing to a protected branch"* ]]
  run -0 bridge antigravity pre-tool "{\"cwd\": \"$P\", \"workspacePaths\": [\"$P\"], \"toolCall\": {\"id\": \"1\", \"name\": \"run_command\", \"args\": {\"CommandLine\": \"npm test\"}}}"
  [ "$output" = '{"decision": "allow"}' ]
  run -0 bridge antigravity pre-tool "{\"cwd\": \"$P\", \"workspacePaths\": [\"$P\"], \"toolCall\": {\"id\": \"2\", \"name\": \"edit_file\", \"args\": {\"Path\": \"$P/src/lib/api/generated/client.ts\", \"Target\": \"a\", \"Replacement\": \"b\"}}}"
  [ "$(field "$output" 'd["decision"]')" = deny ]
  # Its PostToolUse has no field that reaches the model: the answer is the empty object.
  run -0 bridge antigravity post-tool "{\"cwd\": \"$P\", \"workspacePaths\": [\"$P\"], \"toolCall\": {\"id\": \"1\", \"name\": \"run_command\", \"args\": {\"CommandLine\": \"npm test\"}}}"
  [ "$output" = '{}' ]
}

@test "an MCP call keeps its server and tool, so db-guard holds a production write for every agent" {
  printf '{"dbWriteGuard": {"toolPattern": "mcp__db-prod__(execute_sql)"}}\n' >"$P/.claude/agent-config.json"
  local sql='DELETE FROM users'
  run -0 bridge codex pre-tool "{\"cwd\": \"$P\", \"tool_name\": \"mcp__db-prod__execute_sql\", \"tool_input\": {\"sql\": \"$sql\"}}"
  [ "$(field "$output" 'd["hookSpecificOutput"]["permissionDecision"]')" = deny ]
  run -0 bridge cursor pre-tool "{\"hook_event_name\": \"beforeMCPExecution\", \"tool_name\": \"execute_sql\", \"mcp_server_name\": \"db-prod\", \"tool_input\": \"{\\\"sql\\\": \\\"$sql\\\"}\", \"cwd\": \"$P\", \"workspace_roots\": [\"$P\"]}"
  [ "$(field "$output" 'd["permission"]')" = deny ]
  run -2 --separate-stderr bridge gemini pre-tool "{\"cwd\": \"$P\", \"tool_name\": \"mcp_db-prod_execute_sql\", \"tool_input\": {\"sql\": \"$sql\"}}"
  [[ "$stderr" == *"BLOCKED"* ]]
  run -0 bridge antigravity pre-tool "{\"cwd\": \"$P\", \"workspacePaths\": [\"$P\"], \"toolCall\": {\"id\": \"1\", \"name\": \"call_mcp_tool\", \"args\": {\"ServerName\": \"db-prod\", \"ToolName\": \"execute_sql\", \"Arguments\": {\"sql\": \"$sql\"}}}}"
  [ "$(field "$output" 'd["decision"]')" = deny ]
  # Grok Build's terminal version names the call <server>__<tool> and hands on the input of use_tool.
  run -2 bridge grok pre-tool "$(grok_payload db-prod__execute_sql '{"tool_name": "db-prod__execute_sql", "tool_input": {"sql": "DELETE FROM users"}}')"
  [[ "$(field "$output" 'd["reason"]')" == *"[db-guard]"* ]]
  run -0 bridge grok pre-tool "$(grok_payload db-prod__execute_sql '{"tool_name": "db-prod__execute_sql", "tool_input": {"sql": "SELECT 1"}}')"
  [ "$output" = '{"decision": "allow"}' ]
  run -2 bridge grok pre-tool "$(grok_payload github__push_files '{"tool_name": "github__push_files", "tool_input": {"branch": "main"}}')"
  [[ "$output" == *"[mcp-guard]"* ]]
  run -2 bridge grok pre-tool "$(grok_payload use_tool '{"tool_name": "github__push_files", "tool_input": {"branch": "main"}}')"
  # A read passes.
  run -0 bridge antigravity pre-tool "{\"cwd\": \"$P\", \"workspacePaths\": [\"$P\"], \"toolCall\": {\"id\": \"1\", \"name\": \"call_mcp_tool\", \"args\": {\"ServerName\": \"db-prod\", \"ToolName\": \"execute_sql\", \"Arguments\": {\"sql\": \"SELECT 1\"}}}}"
  [ "$output" = '{"decision": "allow"}' ]
}

@test "a repo that did not opt in is left alone, and an opted-in one refuses what the bridge cannot read" {
  local bare="$BATS_TEST_TMPDIR/bare"
  new_repo "$bare"
  run -0 --separate-stderr bridge codex pre-tool "$(bash_payload "$bare" "git push --force origin main")"
  [ -z "$output" ]
  run -0 bridge antigravity pre-tool "{\"cwd\": \"$bare\", \"toolCall\": {\"name\": \"run_command\", \"args\": {\"CommandLine\": \"git push --force origin main\"}}}"
  [ "$output" = '{"decision": "allow"}' ]
  # The payload is not JSON: the project is the folder the hook runs in.
  cd "$P"
  run -0 bridge antigravity pre-tool 'not json'
  [ "$(field "$output" 'd["decision"]')" = deny ]
  [[ "$output" == *"the hook payload is not a JSON object, so the call was not checked."* ]]
  run -2 --separate-stderr bridge gemini pre-tool 'not json'
  [[ "$stderr" == *"so the call was not checked."* ]]
  run -0 --separate-stderr bridge gemini post-tool 'not json'
  [ -z "$output" ]
}

@test "post-tool carries a feedback hook's text back in the field each agent reads" {
  # post-commit reports what a commit carried: the one feedback hook that needs no project tools.
  echo one >"$P/src/app/a.txt"
  git -C "$P" add src/app/a.txt
  local head
  head="$(git -C "$P" rev-parse HEAD)"
  run -0 bridge codex pre-tool "$(bash_payload "$P" "git commit -m one -- src/app/a.txt" t1)"
  git -C "$P" commit -q -m one -- src/app/a.txt
  [ "$(git -C "$P" rev-parse HEAD)" != "$head" ]
  run -0 bridge codex post-tool "$(bash_payload "$P" "git commit -m one -- src/app/a.txt" t1)"
  if [ -n "$output" ]; then
    [ "$(field "$output" 'd["hookSpecificOutput"]["hookEventName"]')" = PostToolUse ]
    [[ "$(field "$output" 'd["hookSpecificOutput"]["additionalContext"]')" == *"src/app/a.txt"* ]]
  fi
  run -0 bridge cursor post-tool "{\"hook_event_name\": \"postToolUse\", \"tool_name\": \"Shell\", \"tool_input\": {\"command\": \"ls\", \"working_directory\": \"$P\"}, \"cwd\": \"$P\"}"
  [ -z "$output" ]
  echo two >"$P/src/app/a.txt"
  run -0 bridge grok pre-tool "$(grok_payload run_terminal_command '{"command": "git commit -m two -- src/app/a.txt"}')"
  git -C "$P" commit -q -m two -- src/app/a.txt
  run -0 bridge grok post-tool "$(grok_payload run_terminal_command '{"command": "git commit -m two -- src/app/a.txt"}')"
  if [ -n "$output" ]; then
    [ "$(field "$output" 'd["hookSpecificOutput"]["hookEventName"]')" = PostToolUse ]
    [[ "$(field "$output" 'd["hookSpecificOutput"]["additionalContext"]')" == *"src/app/a.txt"* ]]
  fi
}

@test "install prints one agent's hook configuration and the shim, and --write creates only what is missing" {
  run -0 "$BRIDGE" install codex --project "$P"
  [[ "$output" == *"  create   scripts/agent/bridge.sh"* && "$output" == *"  create   .codex/hooks.json"* ]]
  [[ "$output" == *"Nothing was written."* ]]
  [ ! -e "$P/.codex" ] && [ ! -e "$P/scripts/agent" ]
  run -0 "$BRIDGE" install codex --project "$P" --write
  [[ "$output" == *"  wrote    scripts/agent/bridge.sh"* && "$output" == *"  wrote    .codex/hooks.json"* ]]
  [ -x "$P/scripts/agent/bridge.sh" ]
  [ "$(json_q "$P/.codex/hooks.json" 'd["hooks"]["PreToolUse"][0]["matcher"]')" = 'Bash|apply_patch|Edit|Write|mcp__.*' ]
  [[ "$(json_q "$P/.codex/hooks.json" 'd["hooks"]["PreToolUse"][0]["hooks"][0]["command"]')" == *'scripts/agent/bridge.sh" codex pre-tool' ]]
  # A second agent shares the shim; a configuration that exists is never overwritten.
  printf '{"mine": true}\n' >"$P/.cursor.json"
  mkdir -p "$P/.agents" && printf '{"mine": {}}\n' >"$P/.agents/hooks.json"
  run -0 "$BRIDGE" install antigravity --project "$P" --write
  [[ "$output" == *"  keep     scripts/agent/bridge.sh"* && "$output" == *"  by-hand  .agents/hooks.json"* ]]
  [[ "$output" == *'"matcher": "run_command|write_file|edit_file|call_mcp_tool|mcp_.*"'* ]]
  [ "$(cat "$P/.agents/hooks.json")" = '{"mine": {}}' ]
  for agent in cursor grok gemini; do
    run -0 "$BRIDGE" install "$agent" --project "$P" --write
  done
  [ "$(json_q "$P/.cursor/hooks.json" 'd["hooks"]["preToolUse"][0]["failClosed"]')" = true ]
  [ "$(json_q "$P/.gemini/settings.json" 'd["hooks"]["BeforeTool"][0]["hooks"][0]["timeout"]')" = 20000 ]
  # Grok Build's terminal version reads a group with its own list of hooks. No matcher: every tool is judged.
  local grok="$P/.grok/hooks/agent-config-kit.json"
  [ "$(json_q "$grok" 'sorted(d["hooks"]["PreToolUse"][0])')" = '["hooks"]' ]
  [ "$(json_q "$grok" 'd["hooks"]["PreToolUse"][0]["hooks"][0]["command"]')" = 'scripts/agent/bridge.sh grok pre-tool' ]
  [ "$(json_q "$grok" 'd["hooks"]["PreToolUse"][0]["hooks"][0]["failClosed"]')" = true ]
  run -64 "$BRIDGE" install claude
  run -64 "$BRIDGE" nonsense
}

@test "the shim finds the kit, and without it refuses a pre-tool call in the calling agent's own form" {
  "$BRIDGE" install codex --project "$P" --write >/dev/null
  local shim="$P/scripts/agent/bridge.sh" payload
  payload="$(bash_payload "$P" "git push --force origin main")"
  run -0 env AGENT_CONFIG_KIT_HOME="$KIT_ROOT" "$HOOK_BASH" "$shim" codex pre-tool <<<"$payload"
  [ "$(field "$output" 'd["hookSpecificOutput"]["permissionDecision"]')" = deny ]
  run -0 env AGENT_CONFIG_KIT_HOME="$BATS_TEST_TMPDIR/nowhere" "$HOOK_BASH" "$shim" codex pre-tool <<<"$payload"
  [ "$(field "$output" 'd["hookSpecificOutput"]["permissionDecision"]')" = deny ]
  [[ "$output" == *"the kit is not at $BATS_TEST_TMPDIR/nowhere"* ]]
  run -0 env AGENT_CONFIG_KIT_HOME="$BATS_TEST_TMPDIR/nowhere" "$HOOK_BASH" "$shim" antigravity pre-tool <<<"$payload"
  [ "$(field "$output" 'd["decision"]')" = deny ]
  run -0 env AGENT_CONFIG_KIT_HOME="$BATS_TEST_TMPDIR/nowhere" "$HOOK_BASH" "$shim" cursor pre-tool <<<"$payload"
  [ "$(field "$output" 'd["permission"]')" = deny ]
  local agent
  for agent in gemini grok; do
    run -2 --separate-stderr env AGENT_CONFIG_KIT_HOME="$BATS_TEST_TMPDIR/nowhere" "$HOOK_BASH" "$shim" "$agent" pre-tool <<<"$payload"
    [[ "$stderr" == *"the kit is not at"* ]]
  done
  run -2 env AGENT_CONFIG_KIT_HOME="$BATS_TEST_TMPDIR/nowhere" GROK_HOOK_EVENT=pre_tool_use "$HOOK_BASH" "$shim" cursor pre-tool <<<"$payload"
  # A feedback call never blocks.
  run -0 env AGENT_CONFIG_KIT_HOME="$BATS_TEST_TMPDIR/nowhere" "$HOOK_BASH" "$shim" codex post-tool <<<"$payload"
  [ -z "$output" ]
}

@test "the bridge opens no network connection and holds no guard rule of its own" {
  run ! grep -nE 'urllib|http\.client|socket|requests|curl|wget' "$CORE/libexec/agentbridge.py"
  run ! grep -nE 'push --force|reset --hard|no-verify' "$CORE/libexec/agentbridge.py"
}
