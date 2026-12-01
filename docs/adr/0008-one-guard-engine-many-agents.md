# 8. One guard engine, a bridge per agent, and a lite profile

- Status: accepted
- Date: 2026-12-01

## Context

The kit was built for Claude Code, and two things kept people from using it.

It was heavy. A fresh setup with the recommended answers added about 11,200 tokens to every
session (agent-core and agent-fe-nextjs, measured on Claude Code 2.1.332), and one page built from
one prompt took about three times the tokens with the kit as without it
([measured](../measured.md)). The page did not look better for it: the tokens went into the repo
conventions the rules ask for. A person who wanted only the guards paid for all of it.

It was one agent's. Codex, Cursor, Antigravity and Gemini CLI each run a hook before a tool call,
with their own payload and their own way to refuse. A repo where one of them works got nothing
from the kit, while the guard rules themselves (the hook scripts, and the 885 probe rows that pin what safety-check must block and allow)
have nothing to do with which agent proposes a command.

## Decision

- **The guard rules stay in one place:** the hook scripts the plugins ship. Nothing is ported.
- **A bridge translates.** `agent-bridge <agent> pre-tool|post-tool` reads the calling agent's
  payload, builds the payload Claude Code would send, runs the hooks the plugins wire in their
  `hooks.json` (agent-core's, and those of each plugin the project's lock names), and answers in the
  calling agent's protocol. It holds no rule of its own, so a refusal is the hook's own line.
- **The bridge fails closed where the project opted in.** A payload it cannot read, a hook that
  times out and a missing kit or python3 all refuse a pre-tool call. A project without the lock is
  left alone, as with the plugin hooks.
- **A repo holds a shim, not the kit.** `scripts/agent/bridge.sh` finds the kit in
  `AGENT_CONFIG_KIT_HOME` (default `~/.agent-config-kit`, a git clone) and hands the call over. The
  hook configuration names the shim by a repo-relative path, so it can be committed. `agent-bridge
  install` writes both and never overwrites a file.
- **Setup asks for a profile first.** lite installs the permissions, the `.env` and unlock
  helpers, the pull-request readiness check and one short `CLAUDE.md` block. full installs what
  setup installed before. lite is the recommended answer; a lock written before the question
  existed counts as full; `agent-sync plan --answer profile=full` moves a repo up after a draft.

## Consequences

- A person who wants only the guards gets them for about 630 tokens of repo text a session, on top
  of the plugins' own descriptions, and can move up later.
- The four other agents get the guards and the feedback hooks. They do not get the rules, the
  commands, the review agents or the skills, which are Claude Code components
  ([Other agents](../agents.md)).
- The bridge is tested against the payloads each agent's documentation describes. It has not been
  run end to end in any of the four, and the documentation is silent on several points (Antigravity
  and Codex on hook failures, all of them on subagent tool calls). The docs say so, and the
  pre-commit gate and CI remain the layer that does not depend on an agent.
- An agent whose hook contract changes needs its translator updated: one function per agent in
  `libexec/agentbridge.py`, with its tests.
- Recommending lite changes what a new user gets from "ok, ok, ok". The unattended default is set
  with `AGENT_KIT_ANSWERS`, which the kit's own tests use to keep exercising full.
