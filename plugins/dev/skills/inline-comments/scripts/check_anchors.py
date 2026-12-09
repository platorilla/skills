#!/usr/bin/env python3
"""Check that each comment in a review JSON file anchors to a line inside the PR diff.

Usage:
  check_anchors.py <pr-number> <review.json>     check every comment; print the anchored line
  check_anchors.py <pr-number> --show <path>     print the diff of one file with line numbers

Run from inside the repo. Needs the gh CLI. Read-only. Exit code 1 if any check fails.
"""
import json
import re
import subprocess
import sys

HUNK = re.compile(r"^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@")


def gh(*args):
    return subprocess.run(["gh", *args], check=True, capture_output=True, text=True).stdout


def diff_lines(pr):
    """Map path -> {"LEFT": {base line: text}, "RIGHT": {head line: text}} for lines inside hunks."""
    files, old_path, path, left, right = {}, None, None, 0, 0
    in_hunk = False
    for raw in gh("pr", "diff", pr).splitlines():
        if raw.startswith("diff --git "):
            in_hunk, old_path, path = False, None, None
        elif not in_hunk and raw.startswith("--- "):
            old_path = raw[6:] if raw.startswith("--- a/") else None
        elif not in_hunk and raw.startswith("+++ "):
            path = raw[6:] if raw.startswith("+++ b/") else old_path
            files.setdefault(path, {"LEFT": {}, "RIGHT": {}})
        elif (m := HUNK.match(raw)) and path is not None:
            in_hunk, left, right = True, int(m.group(1)), int(m.group(2))
        elif in_hunk and path is not None:
            if raw.startswith("+"):
                files[path]["RIGHT"][right] = raw
                right += 1
            elif raw.startswith("-"):
                files[path]["LEFT"][left] = raw
                left += 1
            elif raw.startswith(" ") or raw == "":
                files[path]["LEFT"][left] = raw
                files[path]["RIGHT"][right] = raw
                left += 1
                right += 1
    return files


def ranges(numbers):
    out, start, prev = [], None, None
    for n in sorted(numbers):
        if start is None:
            start = prev = n
        elif n == prev + 1:
            prev = n
        else:
            out.append((start, prev))
            start = prev = n
    if start is not None:
        out.append((start, prev))
    return ", ".join(f"{a}-{b}" if a != b else str(a) for a, b in out) or "none"


def show(files, path):
    if path not in files:
        sys.exit(f"{path} is not in the PR. Files: {', '.join(sorted(files))}")
    for n, text in sorted(files[path]["RIGHT"].items()):
        print(f"RIGHT {n:>5} {text[:160]}")
    for n, text in sorted(files[path]["LEFT"].items()):
        if text.startswith("-"):
            print(f"LEFT  {n:>5} {text[:160]}")


def main():
    if len(sys.argv) == 4 and sys.argv[2] == "--show":
        show(diff_lines(sys.argv[1]), sys.argv[3])
        return
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    pr, review_path = sys.argv[1], sys.argv[2]
    review = json.load(open(review_path))
    failed = False

    head = gh("pr", "view", pr, "--json", "headRefOid", "--jq", ".headRefOid").strip()
    if review.get("commit_id") != head:
        print(f"FAIL commit_id: is {review.get('commit_id')!r}, PR head is {head}")
        failed = True
    if review.get("event") != "COMMENT":
        print(f"FAIL event: is {review.get('event')!r}, must be 'COMMENT'")
        failed = True
    comments = review.get("comments", [])
    if not comments and not review.get("body"):
        print("FAIL empty: no comments and no body")
        failed = True

    files = diff_lines(pr)
    for i, c in enumerate(comments, 1):
        path, line, side = c.get("path"), c.get("line"), c.get("side", "RIGHT")
        where = f"{i}. {path}:{line} ({side})"
        if not c.get("body", "").strip():
            print(f"FAIL {where}: empty body")
            failed = True
            continue
        if path not in files:
            print(f"NOT IN DIFF {where}: file is not in the PR. Files: {', '.join(sorted(files))}")
            failed = True
            continue
        valid = files[path].get(side, {})
        wanted = [line] if c.get("start_line") is None else [c["start_line"], line]
        if all(n in valid for n in wanted):
            print(f"ok {where} | {valid[line][:120]}")
        else:
            print(f"NOT IN DIFF {where}: valid {side} lines are {ranges(valid)}")
            failed = True

    sys.exit(1 if failed else 0)


if __name__ == "__main__":
    main()
