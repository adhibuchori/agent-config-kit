#!/usr/bin/env bats
# The profile question: lite installs the guards' side only, full installs everything, a lock
# written before the question existed counts as full, and sync --answer moves a repo between them.

load ../helpers/common

setup() {
  kit_isolate "$BATS_TEST_TMPDIR/iso"
  # The engine's own default is under test here, not the suite's.
  unset AGENT_KIT_ANSWERS
  P="$BATS_TEST_TMPDIR/proj"
  new_repo "$P"
  printf '{\n  "name": "app"\n}\n' >"$P/package.json"
  NEXT="$KIT_ROOT/plugins/agent-fe-nextjs"
}

# shellcheck disable=SC2154 # output is set by bats' run
@test "lite is what a setup that names no profile installs: the helpers and one block, no rules or checks" {
  stack_args "$NEXT" fe-nextjs "$P"
  run -0 --separate-stderr setup_cli plan "${ARGS[@]}"
  [[ "$output" == *"  create   scripts/env/show.sh"* && "$output" == *"  create   scripts/ops/unlock.sh"* ]]
  [[ "$output" == *"  create   docs/unlock.md"* && "$output" == *"  alias    package.json"*"scripts.unlock"* ]]
  [[ "$output" != *".claude/rules/"* && "$output" != *"scripts/check/"* && "$output" != *".github/workflows/"* ]]
  [[ "$output" != *"AGENTS.md"* && "$output" != *"SSOT.md"* && "$output" != *".mcp.json"* && "$output" != *"by-hand"* ]]
  [[ "$output" != *"scripts.format"* && "$output" != *"scripts.lint"* ]]
  setup_now
  [ ! -e "$P/.claude/rules" ] && [ ! -e "$P/scripts/check" ] && [ ! -e "$P/AGENTS.md" ] && [ ! -e "$P/.mcp.json" ]
  [ -x "$P/scripts/env/show.sh" ] && [ -x "$P/scripts/ops/unlock.sh" ] && [ -f "$P/.claude/settings.json" ]
  [ "$(json_q "$P/.claude/agent-config-kit.lock" 'd["plugins"]["agent-core"]["answers"]["profile"]')" = lite ]
  [ "$(json_q "$P/.claude/agent-config-kit.lock" 'd["plugins"]["agent-fe-nextjs"]["answers"]["profile"]')" = lite ]
  # CLAUDE.md is the managed block alone: agent-core's lines and the stack's lite lines, no starter.
  [ "$(head -1 "$P/CLAUDE.md")" = "<!-- >>> agent-config-kit: managed by /agent-core:setup and sync; edit outside this block -->" ]
  grep -q "Lite profile: this plugin's rules, traps and check scripts are not installed here." "$P/CLAUDE.md"
  run ! grep -q "Rules in \`.claude/rules/\` load with a matching file" "$P/CLAUDE.md"
  [ "$(wc -c <"$P/CLAUDE.md")" -lt 2000 ]
  run -0 sync_cli check "${ARGS[@]}"
  [[ "$output" == *"result: in sync (0 findings; exit 0)"* ]]
}

@test "questions asks the profile first, and an answer leaves out what it settles" {
  stack_args "$NEXT" fe-nextjs "$P"
  run -0 --separate-stderr setup_cli questions "${ARGS[@]}" --json
  [ "$(python3 -c 'import json, sys; q = json.loads(sys.argv[1])["questions"]; print(q[0]["id"], q[0]["recommended"], sum(1 for x in q if x["id"] == "profile"), len(q))' "$output")" = "profile lite 1 13" ]
  run -0 --separate-stderr setup_cli questions "${ARGS[@]}" --answer profile=lite --json
  [ "$(python3 -c 'import json, sys; print(" ".join(q["id"] for q in json.loads(sys.argv[1])["questions"]))' "$output")" = "sandbox team-plugins" ]
  run -0 --separate-stderr setup_cli questions "${ARGS[@]}" --answer profile=full --json
  [ "$(python3 -c 'import json, sys; q = json.loads(sys.argv[1])["questions"]; print(len(q), "profile" in [x["id"] for x in q])' "$output")" = "12 False" ]
}

@test "full installs what setup always installed, and the two profiles differ only by the profile's own gate" {
  core_args "$P"
  run -0 --separate-stderr setup_cli plan "${ARGS[@]}" --answer profile=full
  [[ "$output" == *"  create   .claude/rules/common/folder-shape.md"* && "$output" == *"  create   scripts/check/gates.sh"* ]]
  [[ "$output" == *"  seed     .mcp.json"* && "$output" == *"  seed     .claude/rules/common/working-agreements.md"* ]]
  run -2 --separate-stderr setup_cli plan "${ARGS[@]}" --answer profile=medium
  [[ "$stderr" == *"--answer profile=medium: choose one of lite, full"* ]]
}

@test "AGENT_KIT_ANSWERS gives a setup its default answers, and a flag wins over it" {
  core_args "$P"
  AGENT_KIT_ANSWERS="profile=full nothing=here" run -0 --separate-stderr setup_cli plan "${ARGS[@]}"
  [[ "$output" == *"  create   scripts/check/gates.sh"* ]]
  AGENT_KIT_ANSWERS="profile=full" run -0 --separate-stderr setup_cli plan "${ARGS[@]}" --answer profile=lite
  [[ "$output" != *"scripts/check/gates.sh"* ]]
  AGENT_KIT_ANSWERS="profile=huge" run -2 --separate-stderr setup_cli plan "${ARGS[@]}"
  [[ "$stderr" == *"--answer profile=huge: choose one of lite, full"* ]]
}

@test "a lock from before the profile question counts as full: sync reports nothing removed" {
  core_args "$P"
  setup_now --answer profile=full
  python3 - "$P/.claude/agent-config-kit.lock" <<'PY'
import json, sys
lock = json.load(open(sys.argv[1]))
del lock["plugins"]["agent-core"]["answers"]["profile"]
open(sys.argv[1], "w").write(json.dumps(lock, indent=2, sort_keys=True) + "\n")
PY
  run -0 sync_cli check "${ARGS[@]}"
  [[ "$output" != *"removed-upstream"* && "$output" != *"missing"* ]]
  run -0 --separate-stderr sync_cli plan "${ARGS[@]}"
  [[ "$output" != *"  drop "* && "$output" != *"  create "* ]]
  sync_now
  [ "$(json_q "$P/.claude/agent-config-kit.lock" 'd["plugins"]["agent-core"]["answers"]["profile"]')" = full ]
  [ -f "$P/scripts/check/gates.sh" ]
}

@test "sync --answer profile=full moves a lite repo up after a draft, and back down drops nothing from disk" {
  stack_args "$NEXT" fe-nextjs "$P"
  setup_now
  run -0 --separate-stderr sync_cli plan "${ARGS[@]}" --answer profile=full
  [[ "$output" == *"  create   scripts/check/gates.sh"* && "$output" == *"  create   .claude/rules/web/ui-conventions.md"* ]]
  [[ "$output" == *"  seed     AGENTS.md"* && "$output" == *"scripts.format"* ]]
  digest="$(digest_of "$output")"
  # Without the answer the draft is another one, so its digest is refused.
  run -3 --separate-stderr sync_cli apply "${ARGS[@]}" --digest "$digest"
  run -0 --separate-stderr sync_cli apply "${ARGS[@]}" --answer profile=full --digest "$digest"
  [ -f "$P/scripts/check/gates.sh" ] && [ -f "$P/AGENTS.md" ] && [ -f "$P/.claude/rules/web/ui-conventions.md" ]
  [ "$(json_q "$P/.claude/agent-config-kit.lock" 'd["plugins"]["agent-fe-nextjs"]["answers"]["profile"]')" = full ]
  grep -q "Rules in \`.claude/rules/\` load with a matching file" "$P/CLAUDE.md"
  run -0 sync_cli check "${ARGS[@]}"
  [[ "$output" == *"result: in sync (0 findings; exit 0)"* ]]
  # Down again: the files stay where they are and leave the lock.
  run -0 --separate-stderr sync_cli plan "${ARGS[@]}" --answer profile=lite
  [[ "$output" == *"  drop     scripts/check/gates.sh"*"not part of these answers: left in place, dropped from the lock"* ]]
  [[ "$output" != *"  create "* ]]
  [ -f "$P/scripts/check/gates.sh" ]
}

@test "a plugin set up later starts from the profile the lock already holds" {
  core_args "$P"
  setup_now --answer profile=full
  stack_args "$NEXT" fe-nextjs "$P"
  run -0 --separate-stderr setup_cli questions "${ARGS[@]}" --json
  [ "$(python3 -c 'import json, sys; q = json.loads(sys.argv[1])["questions"][0]; print(q["plugin"], q["id"], q["recommended"])' "$output")" = "agent-fe-nextjs profile full" ]
  run -0 --separate-stderr setup_cli plan "${ARGS[@]}"
  [[ "$output" == *"  create   .claude/rules/web/ui-conventions.md"* ]]
}

@test "setup.json: a question's legacy value and fragment file are checked, and two plugins must agree on a shared question" {
  local core plugin
  core="$(copy_core "$BATS_TEST_TMPDIR/core")"
  python3 - "$core/templates/common/_kit/setup.json" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
cfg["questions"][0]["legacy"] = "huge"
open(sys.argv[1], "w").write(json.dumps(cfg))
PY
  ENGINE_CORE="$core" core_args "$P"
  ENGINE_CORE="$core" run -2 --separate-stderr setup_cli plan "${ARGS[@]}"
  [[ "$stderr" == *"question profile has a legacy value outside its choices"* ]]
  plugin="$BATS_TEST_TMPDIR/agent-x"
  fake_stack "$plugin" agent-x 1.0.0 x
  python3 - "$plugin/templates/x/_kit/setup.json" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1]))
cfg["questions"].insert(0, {"id": "profile", "ask": "Profile?", "why": "A test.", "choices": ["lite", "full", "max"],
                            "recommended": "lite", "fragment": {"lite": "missing.md"}})
open(sys.argv[1], "w").write(json.dumps(cfg))
PY
  stack_args "$plugin" x "$P"
  run -2 --separate-stderr setup_cli plan "${ARGS[@]}"
  [[ "$stderr" == *"question profile fragment missing.md is missing"* ]]
  printf 'lite lines\n' >"$plugin/templates/x/_kit/missing.md"
  run -2 --separate-stderr setup_cli plan "${ARGS[@]}"
  [[ "$stderr" == *"question profile: agent-core and agent-x offer different choices or recommend different values"* ]]
}
