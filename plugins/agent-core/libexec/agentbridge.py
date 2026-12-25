#!/usr/bin/env python3
"""The bridge that runs agent-config-kit's hooks for a coding agent other than Claude Code.

    agent-bridge <agent> pre-tool      (stdin: the agent's own hook payload)
    agent-bridge <agent> post-tool
    agent-bridge install <agent> [--project DIR] [--write]
    agent-bridge agents

<agent> is codex, cursor, grok, gemini or antigravity. Each of them calls a hook before and after a
tool runs, with its own payload and its own way to refuse. cursor is Grok Build's desktop app, by the
name it had until November 2026; grok is its terminal version, which reads another hook file, names
its tools differently and refuses differently. The bridge translates one call into the payload Claude
Code would send, runs the very hooks the kit's plugins wire in their hooks.json (agent-core's, and
those of each plugin the project's lock names), and answers in the calling agent's protocol. No guard
rule lives here: a refusal is the hook's own, word for word.

pre-tool fails closed. In a project that opted in (.claude/agent-config-kit.lock or
.claude/agent-config.json), a payload the bridge cannot read is refused, as a guard that crashes
is. A project that did not opt in is left alone: nothing runs and the call is allowed.
post-tool fails open: it only carries the feedback hooks' text back, where the agent has a field
for it.

`install` prints the hook configuration for one agent and the shim it calls, and with --write
creates the files that do not exist yet. It never overwrites one: for a file that exists it prints
what to merge by hand.

Exit codes: 0 answered (the answer is on stdout, or the call is allowed); 2 refused, for the agents
that read a refusal from the exit code and stderr; 64 usage.
Standard library only; python3 3.8 or newer; run as `python3 -I`. Opens no network connection.
"""
import json
import os
import re
import shlex
import subprocess
import sys

AGENTS = ("codex", "cursor", "grok", "gemini", "antigravity")
LOCK = ".claude/agent-config-kit.lock"
CONFIG = ".claude/agent-config.json"
SHIM = "scripts/agent/bridge.sh"
EVENTS = {"pre-tool": "PreToolUse", "post-tool": "PostToolUse"}
SESSION_KEYS = ("session_id", "sessionId", "conversation_id", "conversationId")
PLUGIN = re.compile(r"^[a-z0-9][a-z0-9-]{0,63}$")
PATCH_FILE = re.compile(r"^\*\*\* (?:Add File|Update File|Delete File|Move to): (.+?)\s*$", re.M)
GROK_SHELLS = ("run_terminal_command", "run_terminal_cmd", "bash", "monitor", "Shell")
GROK_EDITS = ("search_replace", "hashline_edit", "edit", "write")
SHELLS = {"bash", "sh", "zsh", "/bin/bash", "/bin/sh", "/bin/zsh", "/usr/bin/bash", "/usr/bin/env"}
HERE = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))  # plugins/agent-core
PLUGINS = os.path.dirname(HERE)


class Unreadable(Exception):
    """The agent's payload is not what its documentation describes."""


def text(value):
    return value if isinstance(value, str) else ""


def obj(value):
    """A JSON object, also when the agent sends it as a JSON string."""
    if isinstance(value, str):
        try:
            value = json.loads(value)
        except ValueError:
            return {}
    return value if isinstance(value, dict) else {}


def shell_command(value):
    """The command line of a shell call. Codex may send argv; `bash -lc <script>` is its script."""
    if isinstance(value, str):
        return value
    if isinstance(value, list) and all(isinstance(x, str) for x in value):
        argv = list(value)
        if len(argv) >= 3 and argv[0] in SHELLS and argv[1] in ("-c", "-lc", "-ic", "-lic"):
            return argv[2]
        return " ".join(shlex.quote(x) for x in argv)
    return ""


def mcp_name(server, tool):
    return f"mcp__{server}__{tool}"


def split_mcp(name, prefix):
    """`mcp_<server>_<tool>` as Claude Code's `mcp__<server>__<tool>`. The first underscore after
    the prefix ends the server name: the agents that use this spelling give no better boundary."""
    rest = name[len(prefix):]
    server, _, tool = rest.partition("_")
    return mcp_name(server, tool) if tool else mcp_name(rest, "")


# ── one translator per agent: its payload -> [(tool name, tool input)] in Claude Code's terms ──


def from_codex(data):
    name, tool_input = text(data.get("tool_name")), obj(data.get("tool_input"))
    if name in ("Bash", "shell", "local_shell", "exec_command", "unified_exec"):
        return [("Bash", {"command": shell_command(tool_input.get("command") or tool_input.get("cmd"))})]
    if name in ("apply_patch", "Edit", "Write"):
        if text(tool_input.get("file_path")):
            return [("Edit", {"file_path": tool_input["file_path"]})]
        patch = shell_command(tool_input.get("command")) or text(tool_input.get("patch")) or text(tool_input.get("input"))
        files = PATCH_FILE.findall(patch)
        if not files:
            raise Unreadable("an apply_patch call names no file")
        return [("Edit", {"file_path": f}) for f in files]
    if name.startswith("mcp__"):
        return [(name, tool_input)]
    return []


def from_cursor(data):
    event = text(data.get("hook_event_name"))
    name, tool_input = text(data.get("tool_name")), obj(data.get("tool_input"))
    if event in ("beforeShellExecution", "afterShellExecution"):
        return [("Bash", {"command": text(data.get("command"))})]
    if event in ("beforeMCPExecution", "afterMCPExecution"):
        return [(mcp_name(text(data.get("mcp_server_name")) or "unknown", name), tool_input)]
    if event == "afterFileEdit":
        return [("Edit", {"file_path": text(data.get("file_path"))})]
    if name == "Shell":
        return [("Bash", {"command": text(tool_input.get("command"))})]
    if name in ("Write", "Edit", "StrReplace", "MultiEdit", "Delete"):
        path = text(tool_input.get("file_path")) or text(tool_input.get("path")) or text(tool_input.get("target_file"))
        if not path:
            raise Unreadable(f"a {name} call names no file")
        return [("Edit" if name != "Write" else "Write", {"file_path": path})]
    if name.startswith("MCP:"):
        return [(mcp_name(text(data.get("mcp_server_name")) or "unknown", name[4:]), tool_input)]
    return []


def from_grok(data):
    """Grok Build's terminal version: its own tools, or a set that keeps another agent's names. Hooks see
    an MCP call as `<server>__<tool>`, with the input of `use_tool`, which passes it on, around it."""
    name = text(data.get("toolName")) or text(data.get("tool_name"))
    tool_input = obj(data.get("toolInput") or data.get("tool_input"))
    if data.get("toolInputTruncated") is True:
        raise Unreadable("Grok Build cuts a call over 128 KiB before a hook sees it (use smaller parts)")
    if name == "use_tool" or tool_input.get("tool_name") == name:
        if "tool_input" not in tool_input:
            raise Unreadable(f"a {name} call does not show its arguments")
        name, tool_input = text(tool_input.get("tool_name")), obj(tool_input["tool_input"])
    if not name:
        raise Unreadable("the payload names no tool")
    if "__" in name:
        return [(name if name.startswith("mcp__") else mcp_name(*name.split("__", 1)), tool_input)]
    command = shell_command(tool_input.get("command"))
    if command:
        return [("Bash", {"command": command})]
    if name in GROK_SHELLS:
        raise Unreadable(f"a {name} call holds no command")
    if name == "apply_patch":
        files = PATCH_FILE.findall(text(tool_input.get("patch")))
    elif name in GROK_EDITS:
        files = [f for f in (tool_input.get("file_path"), tool_input.get("filePath")) if text(f)]
    else:
        return from_cursor({"tool_name": name, "tool_input": tool_input})
    if not files:
        raise Unreadable(f"a {name} call names no file")
    return [("Write" if name == "write" else "Edit", {"file_path": f}) for f in files]


def from_gemini(data):
    name, tool_input = text(data.get("tool_name")), obj(data.get("tool_input"))
    if name == "run_shell_command":
        return [("Bash", {"command": text(tool_input.get("command"))})]
    if name in ("write_file", "replace"):
        if not text(tool_input.get("file_path")):
            raise Unreadable(f"a {name} call names no file")
        return [("Write" if name == "write_file" else "Edit", {"file_path": tool_input["file_path"]})]
    if name.startswith("mcp_"):
        context = obj(data.get("mcp_context"))
        server = text(context.get("server_name")) or text(context.get("serverName"))
        tool = text(context.get("tool_name")) or text(context.get("toolName"))
        return [(mcp_name(server, tool) if server and tool else split_mcp(name, "mcp_"), tool_input)]
    return []


def from_antigravity(data):
    call = obj(data.get("toolCall"))
    name, args = text(call.get("name")), obj(call.get("args"))
    if name == "run_command":
        return [("Bash", {"command": text(args.get("CommandLine"))})]
    if name in ("write_file", "edit_file"):
        if not text(args.get("Path")):
            raise Unreadable(f"a {name} call names no file")
        return [("Write" if name == "write_file" else "Edit", {"file_path": args["Path"]})]
    if name == "call_mcp_tool":
        return [(mcp_name(text(args.get("ServerName")) or "unknown", text(args.get("ToolName"))), obj(args.get("Arguments")))]
    if name.startswith("mcp_"):
        return [(split_mcp(name, "mcp_"), args)]
    return []


TRANSLATE = {"codex": from_codex, "cursor": from_cursor, "grok": from_grok, "gemini": from_gemini,
             "antigravity": from_antigravity}


def caller(agent, data=None):
    """Grok Build's terminal version may start the hooks in .cursor/hooks.json too. It is told by its
    payload or, when that cannot be read, by the variable it sets, and gets its own form of answer."""
    terminal = "toolName" in data if data else "GROK_HOOK_EVENT" in os.environ
    return "grok" if agent == "cursor" and terminal else agent


def working_dir(agent, data):
    if agent == "cursor":
        return text(obj(data.get("tool_input")).get("working_directory")) or text(data.get("cwd")) or os.getcwd()
    return text(data.get("cwd")) or os.getcwd()


def project_dir(agent, data, cwd):
    """The repo the hooks judge: the agent's own project variable, its workspace list, or the git
    top level of the call's working directory."""
    for var in ("CLAUDE_PROJECT_DIR", "CURSOR_PROJECT_DIR", "GEMINI_PROJECT_DIR"):
        if os.path.isdir(os.environ.get(var, "")):
            return os.environ[var]
    roots = data.get("workspace_roots") if agent == "cursor" else data.get("workspacePaths")
    if isinstance(roots, list):
        real = os.path.realpath(cwd)
        for root in roots:
            if isinstance(root, str) and os.path.isdir(root) and (real + os.sep).startswith(os.path.realpath(root) + os.sep):
                return root
    try:
        top = subprocess.run(["git", "-C", cwd, "rev-parse", "--show-toplevel"], capture_output=True, text=True, timeout=5)
        if top.returncode == 0 and top.stdout.strip():
            return top.stdout.strip()
    except (OSError, subprocess.SubprocessError):
        pass
    return cwd


def opted_in(project):
    return os.path.isfile(os.path.join(project, LOCK)) or os.path.isfile(os.path.join(project, CONFIG))


def plugins_for(project):
    """agent-core, then each plugin the lock names that this checkout holds."""
    names = ["agent-core"]
    try:
        with open(os.path.join(project, LOCK), encoding="utf-8") as fh:
            locked = json.load(fh).get("plugins", {})
        names += sorted(n for n in locked if isinstance(n, str) and PLUGIN.match(n) and n != "agent-core")
    except (OSError, ValueError, AttributeError):
        pass
    return [n for n in names if os.path.isfile(os.path.join(PLUGINS, n, "hooks", "hooks.json"))]


def wired(plugin, event, tool):
    """The hook commands one plugin wires for this event and tool: (argv, timeout in seconds)."""
    root = os.path.join(PLUGINS, plugin)
    try:
        with open(os.path.join(root, "hooks", "hooks.json"), encoding="utf-8") as fh:
            groups = json.load(fh).get("hooks", {}).get(event, [])
    except (OSError, ValueError, AttributeError):
        return []
    out = []
    for group in groups if isinstance(groups, list) else []:
        matcher = group.get("matcher", "") if isinstance(group, dict) else ""
        if matcher not in ("", "*") and not re.fullmatch(matcher, tool):
            continue
        for hook in group.get("hooks", []):
            command = hook.get("command", "") if isinstance(hook, dict) else ""
            found = re.search(r'bash "\$\{CLAUDE_PLUGIN_ROOT\}/(scripts/[A-Za-z0-9._-]+\.sh)"', command)
            if hook.get("type") == "command" and found:
                out.append((["bash", os.path.join(root, found.group(1))], int(hook.get("timeout", 60)), root))
    return out


def context_of(stdout):
    """The text a feedback hook hands back: Claude Code's additionalContext or systemMessage."""
    try:
        data = json.loads(stdout)
    except ValueError:
        return ""
    if not isinstance(data, dict):
        return ""
    return text(obj(data.get("hookSpecificOutput")).get("additionalContext")) or text(data.get("systemMessage"))


def run_hooks(event, project, cwd, session, calls):
    """Runs every wired hook for each translated call. Returns (refusal or None, [context])."""
    notes = []
    for tool, tool_input in calls:
        payload = json.dumps({"session_id": session, "hook_event_name": event, "cwd": cwd, "tool_name": tool,
                              "tool_use_id": "", "tool_input": tool_input})
        for plugin in plugins_for(project):
            for argv, timeout, root in wired(plugin, event, tool):
                env = dict(os.environ, CLAUDE_PROJECT_DIR=project, CLAUDE_PLUGIN_ROOT=root)
                try:
                    done = subprocess.run(argv, input=payload, capture_output=True, text=True, timeout=timeout, env=env,
                                          cwd=cwd if os.path.isdir(cwd) else project)
                except subprocess.TimeoutExpired:
                    if event == "PreToolUse":
                        return f"[agent-config-kit] BLOCKED: {os.path.basename(argv[1])} did not finish in {timeout} s, so the call was not checked.", notes
                    continue
                except OSError as err:
                    if event == "PreToolUse":
                        return f"[agent-config-kit] BLOCKED: {os.path.basename(argv[1])} could not run ({err}), so the call was not checked.", notes
                    continue
                if done.returncode == 2 and event == "PreToolUse":
                    return done.stderr.strip() or f"[agent-config-kit] BLOCKED by {os.path.basename(argv[1])}.", notes
                note = context_of(done.stdout)
                if note:
                    notes.append(note)
    return None, notes


# ── the answer, in the calling agent's protocol ──


def answer(agent, phase, refusal, notes):
    """Prints the agent's own form of the verdict and returns the exit code."""
    context = "\n\n".join(notes)
    if phase == "pre-tool":
        if agent == "codex":
            if refusal:
                print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "deny",
                                                         "permissionDecisionReason": refusal}}))
            elif context:
                print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "additionalContext": context}}))
            return 0
        if agent == "cursor":
            if refusal:
                print(json.dumps({"permission": "deny", "user_message": refusal, "agent_message": refusal}))
            else:
                print(json.dumps({"permission": "allow"}))
            return 0
        if agent == "grok":
            # allow means "not blocked": the user is still asked where Grok Build would have asked.
            print(json.dumps({"decision": "deny", "reason": refusal} if refusal else {"decision": "allow"}))
            return 2 if refusal else 0
        if agent == "antigravity":
            # allow hands the call to the next hook and the agent's own permission policy.
            print(json.dumps({"decision": "deny", "reason": refusal} if refusal else {"decision": "allow"}))
            return 0
        if refusal:  # gemini: exit 2, the reason on stderr
            print(refusal, file=sys.stderr)
            return 2
        return 0
    if agent == "antigravity":
        print("{}")  # its PostToolUse has no field that reaches the model
    elif context and agent in ("codex", "grok"):
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse", "additionalContext": context}}))
    elif context and agent == "cursor":
        print(json.dumps({"additional_context": context}))
    elif context and agent == "gemini":
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "AfterTool", "additionalContext": context}}))
    return 0


def bridge(agent, phase):
    raw = sys.stdin.read()
    try:
        data = json.loads(raw)
        if not isinstance(data, dict):
            raise ValueError("not an object")
    except ValueError:
        data = None
    agent = caller(agent, data)
    cwd = working_dir(agent, data or {})
    project = project_dir(agent, data or {}, cwd)
    if not opted_in(project):
        return answer(agent, phase, None, [])
    if data is None:
        refusal = "[agent-config-kit] BLOCKED: the hook payload is not a JSON object, so the call was not checked."
        return answer(agent, phase, refusal if phase == "pre-tool" else None, [])
    try:
        calls = TRANSLATE[agent](data)
    except Unreadable as err:
        refusal = f"[agent-config-kit] BLOCKED: {err}, so the call was not checked."
        return answer(agent, phase, refusal if phase == "pre-tool" else None, [])
    session = next((text(data.get(k)) for k in SESSION_KEYS if text(data.get(k))), "bridge")
    refusal, notes = run_hooks(EVENTS[phase], project, cwd, session, calls)
    return answer(agent, phase, refusal, notes)


# ── install: the hook configuration of one agent, and the shim it calls ──

SHIM_TEXT = r'''#!/usr/bin/env bash
# agent-config-kit's bridge shim: this repo's hook configuration for Codex, Grok Build, Gemini CLI or
# Antigravity calls it, and it hands the call to the kit's bridge, which runs the same guard hooks
# Claude Code runs. Written by `agent-bridge install`; the same file serves every agent.
#   scripts/agent/bridge.sh <agent> pre-tool|post-tool
# The kit is read from AGENT_CONFIG_KIT_HOME (default ~/.agent-config-kit): a git clone of
# https://github.com/adhibuchori/agent-config-kit. Nothing is downloaded here.
# A guard that cannot run is not a guard: when the kit or python3 is missing, pre-tool refuses the
# call and says how to fix it, in the calling agent's own form.
set -u
agent="${1:-}" phase="${2:-}"
home="${AGENT_CONFIG_KIT_HOME:-$HOME/.agent-config-kit}"
bridge="$home/plugins/agent-core/bin/agent-bridge"
refuse() {
  [ "$phase" = pre-tool ] || exit 0
  # Grok Build's terminal version sets this, and may start cursor's entry too: it reads exit 2.
  [ -z "${GROK_HOOK_EVENT:-}" ] || agent=grok
  case "$agent" in
  codex) printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$1" ;;
  cursor) printf '{"permission":"deny","user_message":"%s","agent_message":"%s"}\n' "$1" "$1" ;;
  antigravity) printf '{"decision":"deny","reason":"%s"}\n' "$1" ;;
  *) printf '%s\n' "$1" >&2 && exit 2 ;;
  esac
  exit 0
}
[ -x "$bridge" ] || refuse "[agent-config-kit] BLOCKED: the kit is not at $home, so this call was not checked. Clone it there (git clone https://github.com/adhibuchori/agent-config-kit), or point AGENT_CONFIG_KIT_HOME at your clone."
command -v python3 >/dev/null 2>&1 || refuse "[agent-config-kit] BLOCKED: python3 is not installed, so this call was not checked."
exec "$bridge" "$agent" "$phase"
'''

PRE_TOOLS = {
    "codex": "Bash|apply_patch|Edit|Write|mcp__.*",
    "gemini": "run_shell_command|write_file|replace|mcp_.*",
    "antigravity": "run_command|write_file|edit_file|call_mcp_tool|mcp_.*",
}
POST_TOOLS = {"codex": "Bash|apply_patch|Edit|Write", "gemini": "run_shell_command|write_file|replace"}


def config_for(agent):
    """(path, JSON value) of the hook configuration `install` writes for one agent."""
    if agent == "codex":
        cmd = '"$(git rev-parse --show-toplevel)/' + SHIM + '" codex '
        return ".codex/hooks.json", {"hooks": {
            "PreToolUse": [{"matcher": PRE_TOOLS[agent], "hooks": [
                {"type": "command", "command": cmd + "pre-tool", "timeout": 20, "statusMessage": "agent-config-kit guards"}]}],
            "PostToolUse": [{"matcher": POST_TOOLS[agent], "hooks": [
                {"type": "command", "command": cmd + "post-tool", "timeout": 60}]}]}}
    if agent == "cursor":
        return ".cursor/hooks.json", {"version": 1, "hooks": {
            "preToolUse": [{"command": SHIM + " cursor pre-tool", "timeout": 20, "failClosed": True}],
            "postToolUse": [{"command": SHIM + " cursor post-tool", "timeout": 60}]}}
    if agent == "grok":
        # No matcher before a call: a tool that gets a new name still reaches the bridge.
        return ".grok/hooks/agent-config-kit.json", {"hooks": {
            "PreToolUse": [{"hooks": [
                {"type": "command", "command": SHIM + " grok pre-tool", "timeout": 20, "failClosed": True}]}],
            "PostToolUse": [{"matcher": "Bash|Edit|Write", "hooks": [
                {"type": "command", "command": SHIM + " grok post-tool", "timeout": 60}]}]}}
    if agent == "gemini":
        cmd = '"$GEMINI_PROJECT_DIR/' + SHIM + '" gemini '
        return ".gemini/settings.json", {"hooks": {
            "BeforeTool": [{"matcher": PRE_TOOLS[agent], "hooks": [
                {"name": "agent-config-kit-guards", "type": "command", "command": cmd + "pre-tool", "timeout": 20000}]}],
            "AfterTool": [{"matcher": POST_TOOLS[agent], "hooks": [
                {"name": "agent-config-kit-feedback", "type": "command", "command": cmd + "post-tool", "timeout": 60000}]}]}}
    return ".agents/hooks.json", {"agent-config-kit": {
        "PreToolUse": [{"matcher": PRE_TOOLS[agent], "hooks": [
            {"type": "command", "command": "./" + SHIM + " antigravity pre-tool", "timeout": 20}]}]}}


def create(project, rel, data, mode):
    """Creates one file only where nothing exists. Returns whether it was written."""
    full = os.path.join(project, *rel.split("/"))
    os.makedirs(os.path.dirname(full), exist_ok=True)
    try:
        fd = os.open(full, os.O_WRONLY | os.O_CREAT | os.O_EXCL, mode)
    except FileExistsError:
        return False
    with os.fdopen(fd, "w", encoding="utf-8") as fh:
        fh.write(data)
    return True


def install(argv):
    if not argv or argv[0] not in AGENTS:
        print(f"usage: agent-bridge install {{{'|'.join(AGENTS)}}} [--project DIR] [--write]", file=sys.stderr)
        return 64
    agent, rest = argv[0], argv[1:]
    write = "--write" in rest
    project = os.getcwd()
    if "--project" in rest:
        at = rest.index("--project")
        if at + 1 >= len(rest):
            print("agent-bridge install: --project needs a folder", file=sys.stderr)
            return 64
        project = rest[at + 1]
    project = os.path.realpath(project)
    if not os.path.isdir(project):
        print(f"agent-bridge install: {project} is not a folder", file=sys.stderr)
        return 64
    rel, config = config_for(agent)
    body = json.dumps(config, indent=2) + "\n"
    print(f"agent-bridge install · {agent} · project {project}")
    if not opted_in(project):
        print(f"  note     {LOCK}  not set up here yet: the hooks stay silent until agent-setup has run")
    for path, data, mode in ((SHIM, SHIM_TEXT, 0o755), (rel, body, 0o644)):
        exists = os.path.lexists(os.path.join(project, *path.split("/")))
        if exists and path == SHIM:
            print(f"  keep     {path}  (exists; the same shim serves every agent)")
        elif exists:
            print(f"  by-hand  {path}  (exists; never overwritten: merge these hooks into it)")
            print(body, end="")
        elif not write:
            print(f"  create   {path}")
            if path != SHIM:
                print(body, end="")
        else:
            print(f"  wrote    {path}" if create(project, path, data, mode) else f"  keep     {path}  (appeared; left alone)")
    if not write:
        print("Nothing was written. Run it again with --write to create the files marked create.")
    return 0


def main(argv):
    if argv[:1] == ["agents"]:
        print("\n".join(AGENTS))
        return 0
    if argv[:1] == ["install"]:
        return install(argv[1:])
    if len(argv) == 2 and argv[0] in AGENTS and argv[1] in EVENTS:
        try:
            return bridge(argv[0], argv[1])
        except Exception as err:  # noqa: BLE001 - a guard that crashes refuses
            refusal = f"[agent-config-kit] BLOCKED: the bridge failed ({type(err).__name__}), so the call was not checked."
            return answer(caller(argv[0]), argv[1], refusal if argv[1] == "pre-tool" else None, [])
    print(__doc__.split("\n\n")[1], file=sys.stderr)
    return 64


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
