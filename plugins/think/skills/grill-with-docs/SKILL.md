---
name: grill-with-docs
description: A relentless interview to sharpen a plan or design, which also creates docs (ADR's and glossary) as we go.
disable-model-invocation: true
---

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| folder | The session has a working folder that the user opened: Claude Code, a Code tab session, or a Cowork folder. A chat code sandbox does not count, because its files are lost when the chat ends. | Run the skill in Claude Code, or in Cowork with the project folder. |

Call the Skill tool twice, for "grilling" and "domain-modeling".
