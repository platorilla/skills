"""Write the user prompts of each Claude Code session, and count skills, tools, and shell commands.

Usage: python3 -I extract.py --since YYYY-MM-DD OUT_FILE

Reads ~/.claude/projects/*/*.jsonl that changed on or after --since.
Subagent sidechains are skipped. Each session in OUT_FILE starts with:
=== <project> | <first prompt timestamp> | <session id prefix>
"""

import argparse
import collections
import datetime
import glob
import json
import os
import re

SHELL_TOOLS = ("Bash", "mcp__lean-ctx__ctx_shell", "mcp__lean-ctx__shell")
TWO_WORD_COMMANDS = (
    "git", "gh", "kubectl", "make", "tofu", "terraform", "aws", "replicated",
    "helm", "jq", "npm", "go", "uv", "python3", "docker",
)
SKIP_PREFIXES = (
    "<local-command", "<system-reminder", "[Request interrupted",
    "Base directory for this skill", "This session is being continued",
)


def project_name(path):
    prefix = os.path.expanduser("~").replace("/", "-") + "-"
    name = os.path.basename(os.path.dirname(path))
    return name[len(prefix):] if name.startswith(prefix) else name


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--since", required=True, help="YYYY-MM-DD")
    parser.add_argument("out")
    args = parser.parse_args()
    cutoff = datetime.datetime.fromisoformat(args.since).timestamp()
    root = os.path.expanduser("~/.claude/projects")

    skills, tools, shell = collections.Counter(), collections.Counter(), collections.Counter()
    sessions = 0
    with open(args.out, "w") as out:
        for path in sorted(glob.glob(f"{root}/*/*.jsonl")):
            if os.path.getmtime(path) < cutoff:
                continue
            prompts, first_ts = [], None
            for line in open(path, errors="ignore"):
                try:
                    d = json.loads(line)
                except ValueError:
                    continue
                if d.get("isSidechain"):
                    continue
                kind = d.get("type")
                if kind == "assistant":
                    for c in (d.get("message") or {}).get("content") or []:
                        if not (isinstance(c, dict) and c.get("type") == "tool_use"):
                            continue
                        name = c.get("name", "")
                        tools[name] += 1
                        inp = c.get("input") or {}
                        if name == "Skill":
                            skills[inp.get("skill", "")] += 1
                        if name in SHELL_TOOLS:
                            words = (inp.get("command") or "").split()
                            if words:
                                key = " ".join(words[:2]) if words[0] in TWO_WORD_COMMANDS else words[0]
                                shell[key] += 1
                    continue
                if kind != "user" or d.get("isMeta"):
                    continue
                content = (d.get("message") or {}).get("content")
                if isinstance(content, str):
                    texts = [content]
                elif isinstance(content, list):
                    texts = [c.get("text", "") for c in content if isinstance(c, dict) and c.get("type") == "text"]
                else:
                    texts = []
                for text in texts:
                    text = text.strip()
                    if not text or text.startswith(SKIP_PREFIXES) or "<task-notification>" in text[:200]:
                        continue
                    command = re.search(r"<command-name>(.*?)</command-name>", text)
                    if command:
                        skills["/" + command.group(1).strip("/")] += 1
                        cargs = re.search(r"<command-args>(.*?)</command-args>", text, re.S)
                        text = f"[{command.group(1)}] " + (cargs.group(1).strip() if cargs else "")
                    first_ts = first_ts or d.get("timestamp")
                    prompts.append(re.sub(r"\s+", " ", text)[:600])
            if not prompts:
                continue
            sessions += 1
            out.write(f"\n=== {project_name(path)} | {first_ts} | {os.path.basename(path)[:8]}\n")
            for prompt in prompts:
                out.write(f"- {prompt}\n")

    print("sessions", sessions)
    print("SKILLS", skills.most_common(60))
    print("TOOLS", tools.most_common(70))
    print("SHELL", shell.most_common(60))


if __name__ == "__main__":
    main()
