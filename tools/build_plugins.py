#!/usr/bin/env python3
"""Build the gino-skills plugins from plugins.json and plugins.local.json.

Writes plugins/<plugin>/ and .claude-plugin/marketplace.json. For each skill it:
- picks the source: skills/<name>, else vendor-overrides/*/<name>, else vendor/*/<name>
- copies the skill folder
- puts the plugin prefix on calls to other skills (`/name` and `name` skill)
- adds a "Preflight" section when the skill has checks

The check skill comes from tools/check-skill.md with tables from plugins.json.

Usage:
  tools/build_plugins.py          build in place
  tools/build_plugins.py --check  exit 1 if the committed output is out of date
"""

import filecmp
import json
import re
import shutil
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "plugins.json"
LOCAL_CONFIG = ROOT / "plugins.local.json"
CHECK_TEMPLATE = ROOT / "tools" / "check-skill.md"
IGNORE = shutil.ignore_patterns(".DS_Store", "__pycache__")
GENERATED_NOTE = (
    "# Generated plugins\n\n"
    "`tools/build_plugins.py` writes this folder from `plugins.json`. "
    "Do not edit it. Edit the sources in `skills/`, `vendor-overrides/`, or "
    "`vendor/`, then run `tools/build_plugins.py`.\n"
)


def fail(message):
    sys.exit(f"build_plugins: {message}")


def load_config():
    """Read plugins.json, then merge plugins.local.json if it exists.

    The local file is for a fork. Its "marketplace" keys replace the base keys,
    its "checks" are added, and its "plugins" add skills to a base plugin or add
    a new plugin.
    """
    config = json.loads(CONFIG.read_text())
    if not LOCAL_CONFIG.is_file():
        return config
    local = json.loads(LOCAL_CONFIG.read_text())
    config["marketplace"].update(local.get("marketplace", {}))
    for key, spec in local.get("checks", {}).items():
        if key in config["checks"]:
            fail(f"check {key} is in plugins.json and plugins.local.json")
        config["checks"][key] = spec
    for plugin, spec in local.get("plugins", {}).items():
        base = config["plugins"].get(plugin)
        if base is None:
            config["plugins"][plugin] = spec
            continue
        for name, checks in spec.get("skills", {}).items():
            if name in base["skills"]:
                fail(f"skill {name} is in plugins.json and plugins.local.json")
            base["skills"][name] = checks
        if "description" in spec:
            base["description"] = spec["description"]
    return config


def find_source(name):
    tiers = [
        [ROOT / "skills" / name],
        sorted(ROOT.glob(f"vendor-overrides/*/{name}")),
        sorted(ROOT.glob(f"vendor/*/{name}")),
    ]
    for tier in tiers:
        found = [p for p in tier if (p / "SKILL.md").is_file()]
        if len(found) > 1:
            fail(f"skill {name} has more than one source: {found}")
        if found:
            return found[0]
    fail(f"skill {name} has no source with a SKILL.md")


def normalize_checks(raw):
    checks = []
    for item in raw:
        if isinstance(item, str):
            item = {"check": item}
        checks.append(item)
    return checks


def check_row(item, checks):
    if "skill" in item:
        target = item["skill"]
        plugin = target.split(":", 1)[0]
        return (
            f"skill `{target}`",
            f"The skill list of this session has `{target}`.",
            f"Switch on the `{plugin}` plugin.",
        )
    spec = checks.get(item["check"])
    if spec is None:
        fail(f"unknown check {item['check']}")
    label = item["check"]
    if "when" in item:
        label = f"{label}, only when {item['when']}"
    return label, spec["pass"], spec["fix"]


def preflight_section(items, checks):
    lines = [
        "## Preflight",
        "",
        "Do each check below before the work starts. Do a check that has a "
        "condition only when its condition is true. If a check fails, stop "
        "before the work starts. Give the user the check, its error text, and "
        "its fix. `/gino-skills:check` shows the state of each skill on this "
        "surface.",
        "",
        "| Check | Pass when | Fix |",
        "| --- | --- | --- |",
    ]
    for item in items:
        lines.append("| {} | {} | {} |".format(*check_row(item, checks)))
    return "\n".join(lines) + "\n"


def insert_preflight(text, section):
    if not text.startswith("---\n"):
        fail("SKILL.md has no frontmatter")
    end = text.index("\n---\n", 4) + len("\n---\n")
    head, body = text[:end], text[end:]
    stripped = body.lstrip("\n")
    lead = body[: len(body) - len(stripped)]
    first, sep, rest = stripped.partition("\n")
    if first.startswith("# "):
        return f"{head}{lead}{first}\n\n{section}\n{rest.lstrip(chr(10))}"
    return f"{head}{lead}{section}\n{stripped}"


def namespace_calls(text, owners):
    for name, plugin in owners.items():
        text = re.sub(rf"(?<=`)/{re.escape(name)}(?=[`\s])", f"/{plugin}:{name}", text)
        text = re.sub(rf"(?<=`){re.escape(name)}(?=` skill)", f"{plugin}:{name}", text)
    return text


def markdown_table(header, rows):
    lines = ["| " + " | ".join(header) + " |", "|" + " --- |" * len(header)]
    lines += ["| " + " | ".join(row) + " |" for row in rows]
    return "\n".join(lines)


def check_skill_text(config):
    checks = config["checks"]
    check_rows = [[f"`{key}`", spec["pass"], spec["fix"]] for key, spec in checks.items()]
    skill_rows = []
    for plugin, spec in config["plugins"].items():
        for name, raw in spec["skills"].items():
            parts = []
            for item in normalize_checks(raw):
                if "skill" in item:
                    parts.append(f"skill `{item['skill']}`")
                elif "when" in item:
                    parts.append(f"`{item['check']}` (only when {item['when']})")
                else:
                    parts.append(f"`{item['check']}`")
            skill_rows.append([f"`{plugin}`", f"`{name}`", ", ".join(parts) or "none"])
    text = CHECK_TEMPLATE.read_text()
    text = text.replace("{{CHECKS_TABLE}}", markdown_table(["Check", "Pass when", "Fix"], check_rows))
    text = text.replace("{{SKILLS_TABLE}}", markdown_table(["Plugin", "Skill", "Checks"], skill_rows))
    return text


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2) + "\n")


def build(out):
    config = load_config()
    market = config["marketplace"]
    owners = {"check": "gino-skills"}
    for plugin, spec in config["plugins"].items():
        for name in spec["skills"]:
            if name in owners:
                fail(f"skill {name} is in two plugins")
            owners[name] = plugin

    plugins_dir = out / "plugins"
    plugins_dir.mkdir(parents=True)
    (plugins_dir / "README.md").write_text(GENERATED_NOTE)
    entries = []
    for plugin, spec in config["plugins"].items():
        pdir = plugins_dir / plugin
        write_json(pdir / ".claude-plugin" / "plugin.json", {
            "name": plugin,
            "description": spec["description"],
            "author": {"name": market["owner"]},
            "repository": market["repository"],
        })
        entries.append({"name": plugin, "source": f"./plugins/{plugin}", "description": spec["description"]})
        for name, raw in spec["skills"].items():
            dest = pdir / "skills" / name
            shutil.copytree(find_source(name), dest, ignore=IGNORE)
            for md in dest.rglob("*.md"):
                md.write_text(namespace_calls(md.read_text(), owners))
            items = normalize_checks(raw)
            if items:
                skill_md = dest / "SKILL.md"
                section = preflight_section(items, config["checks"])
                skill_md.write_text(insert_preflight(skill_md.read_text(), section))

    check_dir = plugins_dir / "gino-skills" / "skills" / "check"
    check_dir.mkdir(parents=True)
    (check_dir / "SKILL.md").write_text(check_skill_text(config))

    write_json(out / ".claude-plugin" / "marketplace.json", {
        "name": market["name"],
        "owner": {"name": market["owner"]},
        "description": market["description"],
        "plugins": entries,
    })


def tree_diff(a, b, rel=""):
    cmp = filecmp.dircmp(a, b, ignore=[".DS_Store"])
    diffs = [f"{rel}{n}" for n in cmp.left_only + cmp.right_only + cmp.diff_files + cmp.funny_files]
    for sub in cmp.common_dirs:
        diffs += tree_diff(Path(a) / sub, Path(b) / sub, f"{rel}{sub}/")
    return diffs


def main():
    if sys.argv[1:] == ["--check"]:
        with tempfile.TemporaryDirectory() as tmp:
            tmp = Path(tmp)
            build(tmp)
            diffs = tree_diff(ROOT / "plugins", tmp / "plugins") if (ROOT / "plugins").is_dir() else ["plugins/"]
            market = ROOT / ".claude-plugin" / "marketplace.json"
            if not market.is_file() or market.read_text() != (tmp / ".claude-plugin" / "marketplace.json").read_text():
                diffs.append(".claude-plugin/marketplace.json")
        if diffs:
            print("Out of date. Run tools/build_plugins.py. Files:\n  " + "\n  ".join(diffs))
            sys.exit(1)
        print("plugins/ is up to date.")
        return
    if sys.argv[1:]:
        fail("usage: build_plugins.py [--check]")
    shutil.rmtree(ROOT / "plugins", ignore_errors=True)
    build(ROOT)
    print("Built plugins/ and .claude-plugin/marketplace.json.")


if __name__ == "__main__":
    main()
