---
name: load-handoff
description: Find and load the handoff file for the current branch, then report where the work stopped.
argument-hint: "[path]"
disable-model-invocation: true
---

# Load handoff

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| folder | The session has a working folder that the user opened: Claude Code, a Code tab session, or a Cowork folder. A chat code sandbox does not count, because its files are lost when the chat ends. | Run the skill in Claude Code, or in Cowork with the project folder. |

A handoff file is a summary of an earlier session. The `dev:handoff` skill writes it. This skill loads the file and reports. The user decides if the work continues.

## Steps

1. **Find the file.** Read `../handoff/references/LOCATION.md` from the base directory of this skill. Find the path with it.
   - If the path does not exist, or no source gives a path (detached HEAD), list the handoff files, newest first:

     ```bash
     find <main checkout>/.agents/handoffs -type f -name '*.md' -exec ls -t {} +
     ```

   - If the list has files, ask the user which file to load. Recommend the first file.
   - If the list is empty or the folder does not exist, tell the user that no handoff file exists. Then end the turn.

   Done when you have one path that exists.

2. **Read the file** from the start to the end.

3. **Load the skills** under "Suggested skills" with the Skill tool. If the file has no "Suggested skills" section, go to step 4.

   Done when each skill is loaded, or you told the user which skill is not available.

4. **Report** these items, then end the turn:
   - The topic, from the first heading.
   - The "Written" date.
   - The first action, from "Start here".
   - The run order, from `## Task graph`, with the model and the effort of each batch in wave 1. If the section has `None.`, give the model and the effort of task 1.
   - If no batch in wave 1 uses the model of this session, one line: the recommended model, and that the user can change it with `/model` before the work starts. For a `fable` batch, also give the `opus` fallback and its effort.
   - If the file has no `## Task graph` section, one line: "This file has no task graph. Run `/think:task-graph <path>` to add one."
