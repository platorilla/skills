---
name: check
description: Show which gino-skills skills can run on this surface, and the fix for each one that cannot. Use when a gino-skills skill is missing, stops at its preflight, or when the user sets up a new surface.
---

# Check

Check runs each capability check one time, then gives each skill of the gino-skills marketplace one state. Check only reads. The one exception: a check command can make a temporary file of its own tool.

The build script writes the two tables below from `plugins.json`. Edit `plugins.json`, not this file.

## Steps

1. **Run the checks.** Do each check in the table "Checks" one time. Record `pass`, or `fail` with the error text. If the session has no tool that can run a command, record `fail: no shell` for each check that runs a command.

   Done when each check has a result.

2. **Give each skill a state.** For each row in the table "Skills":
   - `off`: the skill list of this session has no skill with the name `<plugin>:<skill>`. The fix is to switch on the plugin.
   - `ready`: each check of the skill passes.
   - `ready, except when <condition>`: only conditional checks fail.
   - `cannot run here: <check>`: a check without a condition fails.

   Done when each row has one state.

3. **Find duplicates.** If the skill list has a skill with the same name both with and without a plugin prefix (for example `pr` and `dev:pr`), record `duplicate: <name>`. The copy without a prefix comes from `~/.claude/skills/` or a project `.claude/skills/` folder.

   Done when each skill name is compared.

4. **Report.** Print one line for each skill, grouped by plugin:

   ```text
   <plugin>:<skill>: <state>
   ```

   After the lines, print each failed check with its error text and its fix from the table "Checks". Then print each duplicate with the fix "Remove the copy without a prefix."

   Done when each skill has one line, and each `fail` and each duplicate has a fix.

## Checks

{{CHECKS_TABLE}}

## Skills

{{SKILLS_TABLE}}
