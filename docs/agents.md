# Other agents: Codex, Grok Build, Antigravity and Gemini CLI

The kit is a Claude Code plugin marketplace, and its guards are Claude Code hooks. Four more agents
call a hook before a tool runs, each with its own payload and its own way to refuse. A bridge runs
the kit's hooks for them, so the same guard judges the same command whichever agent proposes it
([ADR 0008](adr/0008-one-guard-engine-many-agents.md)).

Cursor has been called Grok Build since 30 November 2026, and Grok Build is two programs with two
kinds of hooks. The desktop app still reads `.cursor/hooks.json`, and the bridge still calls it
`cursor`. The terminal version is `grok`, for the bridge too. Install both if you use both.

## What each agent gets

| | Claude Code | Codex CLI | Grok Build, desktop | Grok Build, terminal | Antigravity | Gemini CLI |
| --- | --- | --- | --- | --- | --- | --- |
| Guards (safety-check, db-guard, mcp-guard, generated-guard, migration-guard) | yes | yes | yes | yes | yes | yes |
| Feedback hooks (post-edit, post-commit) | yes | yes | yes | yes | no | yes |
| Rules in `.claude/rules/` | yes | no | no | no | no | no |
| `AGENTS.md` (full profile) | through `CLAUDE.md` | yes | yes | yes | yes | with `context.fileName` |
| Commands, review agents, skills | yes | no | no | no | no | no |
| The pre-commit gate and CI | yes | yes | yes | yes | yes | yes |
| Run end to end with the agent | yes | not yet | not yet | not yet | not yet | not yet |

"Not yet" in the last row is meant literally. The kit's tests send each agent the payload its
documentation describes and read the answer in the form its documentation gives
(`tests/hooks/bridge.bats`). For Grok Build's terminal version the tests also follow its
[published source](https://github.com/xai-org/grok-build), as it stood on 29 September 2026. None of
the four has been driven through a real session with the bridge installed. If a refusal does not
reach your agent, open a hook bug with the agent's version and the payload.

The last functional row is the one that does not depend on any agent: the pre-commit gate runs in
git, and the quality gate runs in CI. A change that got past an agent's hooks still meets both.

## Install

1. **Clone the kit** where the shim looks for it:

   ```bash
   git clone https://github.com/adhibuchori/agent-config-kit ~/.agent-config-kit
   ```

   Another folder works with `AGENT_CONFIG_KIT_HOME` set to it. Update with `git pull`.

2. **Run setup in your repo**, with the engine from the clone. It shows the draft and writes
   nothing:

   ```bash
   KIT=~/.agent-config-kit/plugins
   "$KIT/agent-core/bin/agent-setup" plan --templates "$KIT/agent-fe-nextjs/templates" --stack fe-nextjs --project .
   ```

   Swap `agent-fe-nextjs` and `fe-nextjs` for your stack, or use `agent-core` and `common` for the
   guards alone. The default profile is lite; add `--answer profile=full` for the rules, the gates
   and the `AGENTS.md` starter. To write exactly that draft, run the same line with `apply` instead
   of `plan` and `--digest <the digest the draft printed>`.

3. **Wire your agent's hooks.** This prints the configuration and the shim; `--write` creates the
   files that do not exist and never overwrites one:

   ```bash
   "$KIT/agent-core/bin/agent-bridge" install codex --project . --write
   ```

   `codex`, `cursor` (Grok Build's desktop app), `grok` (its terminal version), `antigravity` or
   `gemini`. Run it once per agent that works in the repo; they share one shim,
   `scripts/agent/bridge.sh`.

4. **Commit** the new files with `.claude/agent-config-kit.lock`. The lock is what turns the hooks
   on, here as in Claude Code.

Needs bash 3.2 or newer, git and python3 3.8 or newer. Nothing is downloaded by the shim or the
bridge.

## Per agent

**Codex CLI** reads `.codex/hooks.json` in a trusted project, and asks you to review a hook before
it runs it (`/hooks`); a changed hook file needs the review again. A refusal is sent as
`permissionDecision: deny`. An `apply_patch` is judged file by file from the patch's own headers.

**Grok Build's desktop app** reads `.cursor/hooks.json`. The entry is `preToolUse` with
`failClosed`, so a hook that crashes or times out refuses the call. The app also loads Claude Code
hooks from `.claude/settings.json`, but the kit's hooks are wired by its plugins, not there, which
is why the bridge is used. Cloud agents run the project's hooks; they do not run MCP hooks.

**Grok Build's terminal version**, `grok`, reads `.grok/hooks/agent-config-kit.json`, the file
`install grok` writes. It skips a project's hooks, without a word, until you trust the folder: run
`/hooks-trust` once, or start it with `--trust`, and see the kit's hooks listed under `/hooks`. A
refusal is `decision: deny` with exit code 2.

- **`.cursor/hooks.json` does not guard it.** Its documentation says it reads that file too, but its
  published source does not load the short form the desktop app uses. It also has its own tool names
  (`run_terminal_command`, `search_replace`), which the bridge knows since agent-core 1.6.0: before
  that, every call passed unchecked.
- **A call over 128 KiB is refused.** Grok Build cuts it before a hook sees it, so the bridge cannot
  tell what it does.
- **A hook that fails is another matter.** The entry sets `failClosed`, which the documentation
  describes and the published source does not know. A version without it lets the call pass when the
  hook times out or cannot start, so commit the shim with the hook file.

**Antigravity** reads `.agents/hooks.json`. A refusal is `decision: deny`; anything else is
answered with `allow`, which hands the call to the next hook and to Antigravity's own permission
policy (it does not approve the call for you). Its PostToolUse returns nothing to the model, so the
feedback hooks are not wired there.

**Gemini CLI** reads `.gemini/settings.json` and treats a changed project hook as untrusted until
you accept it. A refusal is exit code 2 with the reason on stderr. Its documentation says Gemini
CLI was replaced by Antigravity CLI on 18 June 2026; the entry stays for those still on it. It
reads `GEMINI.md` unless `context.fileName` lists `AGENTS.md`.

## What stays Claude Code's

- **Rules.** `.claude/rules/*.md` and their `paths:` lists are a Claude Code feature. Other agents
  read `AGENTS.md`, which the full profile seeds; the rules it points to are plain Markdown they can
  open when it says so. (Grok Build's terminal version does read `.claude/rules/`, but its
  documentation speaks of neither `paths:` nor subfolders, where the kit keeps most of them.)
- **Commands, review agents and skills.** `/agent-core:review` and the rest are plugin components.
  The scripts they call (`scripts/check/gates.sh`, `scripts/ops/pr-ready.sh`) are plain shell and
  run for anyone.
- **Unlock.** `scripts/ops/unlock.sh env` and `db` are run by you in a terminal. safety-check
  refuses any agent that tries, through the bridge as through Claude Code.
- **The Bash sandbox.** `sandbox=yes` configures Claude Code's sandbox. Use your agent's own.

## Orchestrators and subagents

Install the kit once, in the repository. It is not installed into an agent, an orchestrator or a
subagent: its three layers sit under all of them.

1. **A hook judges a tool call, not a conversation.** Whoever proposes `git push --force origin
   main` (the main agent, an orchestrator or a subagent it started), the call goes through the
   agent's hook runner. In Claude Code this is measured: a subagent's command was refused by
   safety-check with the same line ([measured](measured.md#a-guard-and-a-subagent)). Grok Build's
   terminal version says its hooks run in a subagent's session too, and names the subagent in the
   payload. For Codex, Grok Build's desktop app and Antigravity the documentation does not say, so
   treat it as unknown until you have seen a refusal in a subagent there.
2. **The instructions are files in the repo.** A subagent starts with a clean context (Claude
   Code's and Antigravity's documentation say so), so it does not inherit what the orchestrator was
   told. It reads `AGENTS.md` or `CLAUDE.md` only if the agent loads them for subagents. Do not rely on an orchestrator's
   prompt to carry a rule: a rule that must hold is a guard or a gate.
3. **The pre-commit gate and CI do not know which agent wrote the change.** They are the layer
   that holds when the first two are unknown.

Three cases worth checking in your setup:

- **A subagent in its own git worktree.** The lock is a committed file, so a worktree has it and
  the hooks run there. `.claude/agent-config.json` and the shim must be committed too, or the
  worktree has neither.
- **Two agents in one repo.** Each reads its own hook configuration and calls the same shim, so
  the guards agree. Claude Code keeps using the plugins' hooks directly: do not also wire the
  bridge into `.claude/settings.json`, or each hook runs twice there.
- **Cloud and background agents.** A hook runs only where the agent runs it. An agent that works
  on a remote machine without the kit cloned there is refused by the shim (it fails closed) or, if
  it does not run project hooks at all, is not checked: the gate and CI are then the only layers.
