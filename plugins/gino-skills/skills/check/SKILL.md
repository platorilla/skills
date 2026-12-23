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

| Check | Pass when | Fix |
| --- | --- | --- |
| `repo` | `git rev-parse --show-toplevel` succeeds in the working directory. | Run the skill in Claude Code or a Code tab session, in the repo. |
| `gh` | `gh auth status` succeeds. | Install the GitHub CLI and run `gh auth login`. |
| `folder` | The session has a working folder that the user opened: Claude Code, a Code tab session, or a Cowork folder. A chat code sandbox does not count, because its files are lost when the chat ends. | Run the skill in Claude Code, or in Cowork with the project folder. |
| `atlassian` | A Jira tool of the Atlassian MCP server, such as `getJiraIssue`, is in the session, loaded or deferred. | Connect the Atlassian connector, or add the Atlassian MCP server, then start a new session. |
| `kubectl` | `command -v kubectl` succeeds. | Run the skill in Claude Code on a machine with `kubectl`. |
| `replicated` | `command -v replicated` succeeds. | Run the skill in Claude Code on a machine with the Replicated CLI. |
| `mcp-jenkins` | A `mcp__mcp-jenkins__*` tool is in the session, loaded or deferred. | Run the skill in Claude Code with the `mcp-jenkins` MCP server. |
| `jq` | `command -v jq` succeeds. | Install `jq`, for example with `brew install jq`. |

## Skills

| Plugin | Skill | Checks |
| --- | --- | --- |
| `write` | `asd-ste100` | none |
| `write` | `google-dev-docs` | none |
| `write` | `writing-for-agents` | none |
| `write` | `writing-tech-descriptions` | `repo` (only when the type is a pull request), `gh` (only when the type is a pull request) |
| `write` | `my-writing-style` | none |
| `think` | `ask-matt` | none |
| `think` | `grilling` | none |
| `think` | `grill-me` | none |
| `think` | `grill-with-docs` | `folder` |
| `think` | `teach` | `folder` |
| `think` | `wait-what` | none |
| `think` | `to-questionnaire` | `folder` |
| `think` | `to-spec` | `folder`, `gh` (only when the issue tracker is GitHub) |
| `think` | `to-tickets` | `folder`, `gh` (only when the issue tracker is GitHub) |
| `think` | `task-graph` | none |
| `think` | `to-jira-epic` | `folder`, `atlassian` |
| `think` | `wayfinder` | `folder`, `gh` (only when the issue tracker is GitHub) |
| `think` | `research` | `folder` |
| `think` | `prototype` | `folder` |
| `think` | `domain-modeling` | `folder` |
| `think` | `codebase-design` | none |
| `dev` | `code-review` | `repo`, `gh` (only when the target is a PR) |
| `dev` | `tdd` | `folder` |
| `dev` | `implement` | `repo` |
| `dev` | `diagnosing-bugs` | `folder` |
| `dev` | `resolving-merge-conflicts` | `repo` |
| `dev` | `improve-codebase-architecture` | `repo` |
| `dev` | `setup-matt-pocock-skills` | `repo` |
| `dev` | `triage` | `folder`, `gh` (only when the issue tracker is GitHub) |
| `dev` | `handoff` | `folder`, skill `think:task-graph` |
| `dev` | `load-handoff` | `folder` |
| `dev` | `ship-upstream` | `repo`, `gh` |
| `dev` | `wizard` | `folder` |
| `dev` | `pr` | `repo`, `gh`, skill `write:writing-tech-descriptions` |
| `dev` | `inline-comments` | `repo`, `gh` |
| `itrs-ops` | `get-kubeconfig-from-cmx-embedded-cluster` | `replicated`, `kubectl` |
| `itrs-ops` | `install-iax-in-cmx-embedded-cluster` | `replicated`, `kubectl` |
| `itrs-ops` | `jenkins-failure` | `mcp-jenkins` |
| `itrs-ops` | `ec-test-hosts` | `replicated` (only when the run uses CMX VMs or downloads a bundle), `jq` |
| `itrs-ops` | `ec-run-lifecycle` | skill `itrs-ops:ec-test-hosts`, `jq` |
| `itrs-ops` | `ec-verify-cluster` | skill `itrs-ops:ec-test-hosts`, `jq` |
