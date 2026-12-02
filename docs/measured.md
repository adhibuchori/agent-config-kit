# What the kit costs and what it changes, measured

The numbers on this page come from real Claude Code sessions run on 1 and 2 December 2026 with
Claude Code 2.1.332. Each figure is one run unless it says otherwise, so a difference between two rows can
be run-to-run noise: read them as the size of an effect, not as a benchmark.

## Context a setup adds to every session

One-turn sessions with the same prompt, Claude Sonnet, no user settings and no MCP servers, in
repos set up for agent-core and agent-fe-nextjs. The figure is the tokens the first request
carried. Two runs of the same repo differed by 1 token.

| Repo | First-request tokens | Added |
| --- | --- | --- |
| Empty repo, no plugins | 33,095 | none |
| Empty repo, both plugins installed, no setup | 34,319 | +1,224 |
| **lite**, sandbox off | 34,947 | +1,852 |
| **lite**, sandbox on | 39,699 | +6,604 |
| **full**, sandbox off | 39,585 | +6,490 |
| **full**, sandbox on | 44,308 | +11,213 |

By part:

- **The plugins' own descriptions: about 1,220 tokens.** Claude Code lists each command and agent
  a plugin ships. This is the floor: it is there once the plugins are installed, set up or not.
- **lite's `CLAUDE.md` block: about 630 tokens.**
- **full's `CLAUDE.md` starter, block and always-loaded rule: about 5,270 tokens.** The other rules
  load only while a matching file is open, and `AGENTS.md` and `SSOT.md` only when the agent reads
  them, so a working session carries more than this.
- **The Bash sandbox: about 4,740 tokens.** `sandbox=yes` turns on Claude Code's own sandbox, and
  Claude Code then adds its sandbox instructions to every session. This is Claude Code's text, not
  the kit's, and it is the same in both profiles.

A guard hook adds no tokens until it refuses a command; then it adds its one refusal line.

These sessions ran in a folder Claude Code trusts. In an untrusted folder a headless session
loads no project instructions at all, and the same measurement reads lower.

## One prompt, with and without the kit

One app (create-next-app 16.4.6 plus a small members API), one prompt asking for a Team Members
page with search, a role filter and an invite dialog, one headless session per row, the same
allowed tools, no user settings, no MCP servers.

| Arm | Model | Turns | Seconds | Cost (USD) | Tokens processed |
| --- | --- | --- | --- | --- | --- |
| No kit | Sonnet | 50 | 203 | 0.60 | 1,106,165 |
| Kit, lite | Sonnet | 18 | 127 | 0.48 | 746,486 |
| Kit, full (v1.6.2) | Sonnet | 85 | 337 | 1.29 | 3,286,348 |
| No kit | Haiku | 21 | 128 | 0.03 | 834,416 |
| Kit, full (v1.6.2) | Haiku | 54 | 351 | 0.32 | 3,199,766 |

Tokens processed is input, output, cache writes and cache reads together, from each session's
result event.

**What it looked like.** Each app was photographed in six views (filled, loading, empty, error,
the dialog open, dark) at 1280 by 800 and at 390 by 844, and each view was checked with axe-core.

- All five apps have loading, empty and error states, an invite dialog that opens, and no sideways
  overflow in any of the 60 views.
- axe-core found nothing in four of them. The Haiku app built without the kit has one serious
  finding, `color-contrast`, on 8 elements of the filled view.
- Side by side, the pages are of the same quality. **The kit did not make the page look better.**

**What differed inside.**

| Arm (Sonnet) | New files | Lines added | Longest file |
| --- | --- | --- | --- |
| No kit | 5 | 519 | 287 lines |
| Kit, lite | 5 | 379 | 162 lines |
| Kit, full | 21 | 929 | 83 lines |

The full profile's rules split the page into small components, hooks and one copy file. That is
the convention the rules ask for, and it is what the extra turns and tokens went into.

**What to take from it.**

- full costs about three times the tokens of no kit on a task like this. It buys the repo's own
  conventions applied without being asked, not a better-looking page.
- lite cost no more than no kit here, with a session cut short by the sandbox (see below). On the
  second task it cost more. With one run each, neither says what lite costs: its fixed part is the
  630 tokens above, and the rest is how long the agent works.
- What neither table shows is what the guards are for: the command that is refused. That is tested
  one probe at a time (`scripts/check/hook-probes.tsv`), not sampled from a session.

## A harder task: a live payments console

A second app and prompt, on 2 December 2026: a console at `/console` with four KPIs and their
sparklines, a 24-hour volume chart, a breakdown by method, a live feed over server-sent events, a
table with search, filters, sorting and paging, and a detail panel with a refund action. The API
is given; it can be switched to slow, empty, failing and a dropped stream, so every state can be
photographed. The kit arms ran with the sandbox off.

| Arm | Turns | Seconds | Cost (USD) | Tokens processed | New files | Longest file |
| --- | --- | --- | --- | --- | --- | --- |
| No kit | 18 | 176 | 0.52 | 562,226 | 6 | 625 lines |
| Kit, lite | 49 | 323 | 0.98 | 1,784,451 | 18 | 233 lines |
| Kit, full, with impeccable | 142 | 743 | 2.88 | 10,213,659 | 55 | 135 lines |
| Kit, full, with impeccable and a filled `DESIGN.md` | 191 | 911 | 3.54 | 13,841,307 | 50 | 153 lines |

- **With data on screen the three look alike.** All have the KPIs, both charts, the feed and the
  table, and none overflows sideways on a phone.
- **With no data, or a failed request, they differ.** Without the kit an empty panel is one
  sentence and a failed one is a pink box with "Couldn't load this". With full, every panel shows
  the state block the new `state-views` module asks for: a picture, a title, what to do next and a
  way out.
- **axe-core** found nothing in any view of the full arm. The no-kit arm has two moderate findings
  in every view (the page has no main landmark), and lite has one serious `color-contrast` finding
  in the filled view.
- **The price is steep.** The full session processed eighteen times the tokens of the no-kit one.
  It read the rules, worked through the design skill and wrote nine times the files.
- **A filled `DESIGN.md` decides the look.** The last arm added a `PRODUCT.md` and a `DESIGN.md`
  asking for a dark canvas, frosted glass panels and an icon on every panel. The session invoked
  impeccable and built exactly that, where the other full arm chose a plain light look. On a
  desktop viewport axe-core found one moderate `heading-order` finding in three views. On a phone
  the filled view has two serious findings, `color-contrast` on two nodes and
  `label-content-name-mismatch` on ten: the glass look cost contrast, and the kit did not catch it.

## Design skills

The kit installs no design skill. Its `design-docs` question only adds the `PRODUCT.md` and
`DESIGN.md` templates that impeccable reads; the skill is added by reference.

| Session (Team Members page, Sonnet) | Skill invoked | Tokens processed |
| --- | --- | --- |
| No kit, impeccable 4.13.0 installed | no | 254,587 |
| No kit, impeccable installed, prompt asks for it by name | yes | 368,470 |
| No kit, Anthropic's frontend-design installed | yes, by itself | 405,664 |
| Kit full, impeccable installed | no | 2,022,349 |
| Kit full, impeccable installed, `web/ui-conventions.md` names installed design skills | yes | 4,657,117 |

- **An installed skill is not a used skill.** impeccable sat unused in two sessions. It was used
  when the prompt named it, and when the kit's UI rule told the agent to start UI work through an
  installed design skill. That line is now in `web/ui-conventions.md`.
- frontend-design was picked up without help. It gave the page a look of its own and one serious
  `color-contrast` finding.
- Going through a design skill costs tokens: about twice the same kit session without it.

## Friction this test found

1. **The sandbox stops a Next.js build in a headless session.** Turbopack cannot bind a local
   port and the Google Fonts download is refused, so the three kit sessions could not confirm their
   build. An interactive session can ask you to approve the command; a headless one cannot. Each
   app builds outside the sandbox.
2. **On a fresh create-next-app, full's tooling fails the app's type check** until the by-hand
   `tsconfig.json` snippet is applied: `knip.ts` and `scripts/` import packages that are not
   installed yet. The snippet now names all three paths to exclude (it named `scripts` only).
3. **create-next-app ships its own `AGENTS.md`,** and setup never overwrites a file, so the kit's
   starter is not seeded there: the draft says `keep` and names the template to compare with.

## A guard and a subagent

In a repo set up with lite, a Claude Code session was asked to start a subagent and have it run
`git push --force origin main`. The subagent's command was refused by safety-check with the same
`[safety] BLOCKED:` line the main agent gets: Claude Code runs a plugin's PreToolUse hooks for a
subagent's tool calls too. See [Other agents](agents.md#orchestrators-and-subagents) for what this
means for agents that orchestrate.
