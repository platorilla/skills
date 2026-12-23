#!/usr/bin/env python3
"""List the outages in the probe files of one cluster.

Usage: outage.py DIR FROM_EPOCH TO_EPOCH

A service is down in a 5-second interval when no probe of any host reaches it.
"""
import csv
import datetime
import glob
import sys

STEP = 5
WEB_OK = {"200", "301", "302", "303", "307", "308"}
SERVICES = (
    ("web console", 2, WEB_OK),
    ("sign-in", 3, {"200"}),
    ("Kubernetes API", 4, {"200", "401", "403"}),
)


def read(folder, start, end):
    """Return {(node, service): {interval: up}} and the number of rows."""
    up, rows = {}, 0
    for path in glob.glob(folder + "/*.csv"):
        with open(path, newline="") as f:
            for r in csv.reader(f):
                if len(r) != 5 or not r[0].isdigit() or not start <= int(r[0]) <= end:
                    continue
                rows += 1
                i = (int(r[0]) - start) // STEP
                for name, column, ok in SERVICES:
                    for node in (r[1], "any node"):
                        seen = up.setdefault((node, name), {})
                        seen[i] = seen.get(i, False) or r[column] in ok
    return up, rows


def windows(seen):
    """Return the outages as [first interval, interval of the recovery]."""
    result, first = [], None
    for i in sorted(seen):
        if not seen[i] and first is None:
            first = i
        elif seen[i] and first is not None:
            result.append((first, i))
            first = None
    if first is not None:
        result.append((first, max(seen) + 1))
    return result


def main():
    folder, start, end = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
    up, rows = read(folder, start, end)
    if not rows:
        sys.exit("INVALID: no probe data in this window")
    have = len(up[("any node", SERVICES[0][0])])
    print(f"{rows} probes, data in {have} of {(end - start) // STEP + 1} intervals of {STEP} s")

    def clock(i):
        return datetime.datetime.fromtimestamp(start + i * STEP, datetime.timezone.utc).strftime("%H:%M:%S")

    for name, _, _ in SERVICES:
        out = windows(up[("any node", name)])
        print(f"{name}: down {sum(b - a for a, b in out) * STEP} s in total")
        for a, b in out:
            print(f"   {clock(a)} to {clock(b)} UTC ({(b - a) * STEP} s)")
    for node in sorted({n for n, _ in up if n != "any node"}):
        parts = [f"{name} {sum(b - a for a, b in windows(up[(node, name)])) * STEP} s" for name, _, _ in SERVICES]
        print(f"through {node}: down " + ", ".join(parts))


if __name__ == "__main__":
    main()
