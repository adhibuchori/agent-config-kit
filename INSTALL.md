# Install agent-config-kit

The short version, for a person or for an agent asked to "install this". The
[README](README.md) is the full reference and is long: read this page to install, and open the
README only for the part you need.

## Claude Code

1. Add the marketplace, once per machine:

   ```bash
   claude plugin marketplace add adhibuchori/agent-config-kit
   ```

2. Install agent-core and the one plugin for your stack, inside Claude Code:

   ```text
   /plugin install agent-core@agent-config-kit
   /plugin install agent-fe-nextjs@agent-config-kit
   ```

   | Your repo | Plugin |
   | --- | --- |
   | Next.js app | `agent-fe-nextjs` |
   | Next.js static or marketing site | `agent-fe-nextjs-static` |
   | Bun + Hono + Drizzle API | `agent-be-hono` |
   | FastAPI + LLM service | `agent-ai-fastapi` |
   | Nextra docs site | `agent-docs-nextra` |
   | SwiftUI iOS app | `agent-ios-swiftui` |
   | Go or Rust + Axum service (experimental) | `agent-be-go`, `agent-be-axum` |
   | Anything else | `agent-core` alone |

3. Run setup in the repo, for the plugin you installed:

   ```text
   /agent-fe-nextjs:setup
   ```

   It asks a few questions, shows every file it would write, and writes only when the user
   replies **go**. An agent never replies go for the user.

## Which profile

Setup's first question. Both are measured in [docs/measured.md](docs/measured.md).

| Profile | Installs | Adds to every session |
| --- | --- | --- |
| **lite** (recommended) | The guards' side only: permissions, the `.env` and unlock helpers, one short `CLAUDE.md` block | about 630 tokens |
| **full** | Also the rules, check scripts and gates, CI callers and the `CLAUDE.md`, `AGENTS.md` and `SSOT.md` starters | about 5,270 tokens, more as rules load |

Installed plugins add about 1,220 tokens of their own in either profile, and answering yes to the
sandbox question adds about 4,740 of Claude Code's own. A guard costs nothing until it refuses a
command. Move from lite to full later with `/<plugin>:sync --answer profile=full`.

## Codex, Grok Build, Antigravity, Gemini CLI

These get the guards through a bridge: [docs/agents.md](docs/agents.md) has the four steps (clone
the kit, run setup from the clone, `agent-bridge install <agent> --write`, commit). For Grok Build,
which was called Cursor until 30 November 2026, `<agent>` is still `cursor` in the desktop app and
`grok` in the terminal version.

## After installing

- Commit the new files with `.claude/agent-config-kit.lock`; the lock turns the hooks on.
- `/<plugin>:sync --check` should end with `result: in sync`.
- A command a guard refuses is run by the user with `!` when it is really meant.
