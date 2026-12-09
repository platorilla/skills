---
name: research
description: Investigate a question against high-trust primary sources and capture the findings as a Markdown file in the repo. Use when the user wants a topic researched, docs or API facts gathered, or reading legwork delegated to a background agent.
---

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| folder | The session has a working folder that the user opened: Claude Code, a Code tab session, or a Cowork folder. A chat code sandbox does not count, because its files are lost when the chat ends. | Run the skill in Claude Code, or in Cowork with the project folder. |

Spin up a **background agent** to do the research, so you keep working while it reads.

Its job:

1. Investigate the question against **primary sources** (official docs, source code, specs, first-party APIs), not a secondary write-up of them. Follow every claim back to the source that owns it.
2. Write the findings to a single Markdown file, citing each claim's source.
3. Save it where the repo already keeps such notes; match the existing convention, and if there is none, put it somewhere sensible and say where.
