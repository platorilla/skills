"""Count the tool calls of each session that match each pattern.

Usage: python3 -I bysession.py --since YYYY-MM-DD NAME=REGEX [NAME=REGEX ...]

A tool call matches when REGEX finds the tool name or the first 400
characters of its JSON input. For each pattern, the script prints the
number of sessions and calls, then the 8 sessions with the most calls:
(project, first date, session id prefix, calls).
"""

import argparse
import collections
import datetime
import glob
import json
import os
import re


def project_name(path):
    prefix = os.path.expanduser("~").replace("/", "-") + "-"
    name = os.path.basename(os.path.dirname(path))
    return name[len(prefix):] if name.startswith(prefix) else name


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--since", required=True, help="YYYY-MM-DD")
    parser.add_argument("patterns", nargs="+", help="NAME=REGEX")
    args = parser.parse_args()
    cutoff = datetime.datetime.fromisoformat(args.since).timestamp()
    pats = {}
    for item in args.patterns:
        name, sep, regex = item.partition("=")
        if not sep:
            parser.error(f"pattern {item!r} is not NAME=REGEX")
        pats[name] = re.compile(regex)

    rows = []
    for path in glob.glob(os.path.expanduser("~/.claude/projects/*/*.jsonl")):
        if os.path.getmtime(path) < cutoff:
            continue
        counts, first = collections.Counter(), None
        for line in open(path, errors="ignore"):
            if first is None:
                m = re.search(r'"timestamp":"([^"]+)"', line)
                first = m and m.group(1)
            if '"tool_use"' not in line:
                continue
            try:
                d = json.loads(line)
            except ValueError:
                continue
            if d.get("isSidechain"):
                continue
            for c in (d.get("message") or {}).get("content") or []:
                if isinstance(c, dict) and c.get("type") == "tool_use":
                    text = c.get("name", "") + " " + json.dumps(c.get("input"))[:400]
                    for name, pat in pats.items():
                        if pat.search(text):
                            counts[name] += 1
        if counts:
            rows.append((project_name(path)[:40], (first or "")[:10], os.path.basename(path)[:8], counts))

    for name in pats:
        hits = [(r[0], r[1], r[2], r[3][name]) for r in rows if name in r[3]]
        print(f"\n## {name}: {len(hits)} sessions, {sum(h[3] for h in hits)} calls")
        for hit in sorted(hits, key=lambda h: -h[3])[:8]:
            print("  ", hit)


if __name__ == "__main__":
    main()
