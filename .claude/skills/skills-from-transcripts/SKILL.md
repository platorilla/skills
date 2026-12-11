---
name: skills-from-transcripts
description: Survey the Claude Code transcripts since a date, find the repeated work that a new skill can do, and start the build of the skill that the user picks.
argument-hint: "[since YYYY-MM-DD]"
disable-model-invocation: true
---

# Skills from transcripts

A **candidate** is repeated work that a new skill, or a change to an existing skill, can do. A good candidate has **evidence**: session IDs, prompt counts, and the corrections that the user had to make. This skill finds the candidates, and the user picks one. The build of that skill continues in a new session from a handoff.

The transcripts contain private work. Keep the extracted prompts in the scratch directory and in the handoff folder. Do not send them to an external service.

## 1. Extract the prompts

The argument is the start date. If the user gives no date, use the first day of the current month.

```bash
python3 -I <skill dir>/scripts/extract.py --since <date> <scratch dir>/prompts.txt
```

The script prints the number of sessions, then the counts of skills, tools, and shell commands. Keep this output for step 4.

Read `prompts.txt` from the start to the end. If the file is larger than 150 KB, give each project to a `sonnet` subagent. Each subagent returns the repeated requests of its project, with the session IDs and one exact prompt for each.

Done when: you read each prompt, or each subagent returned its list.

## 2. List the existing skills

A pattern that an existing skill does already is not a candidate. Find the existing skills:

- The skill list of this session.
- Each `SKILL.md` below `~/github.com`, except `node_modules` and `vendor/`, and each skill in `~/.claude/skills`.

Done when: you have the name and the description of each skill.

## 3. Find the patterns

Look for these signals in the prompts:

| Signal | Example |
| --- | --- |
| The same request in many sessions | "do wave 2 of the handoff" in 25 prompts |
| A session that corrects the work of an earlier session | 50 label edits after 24 issues were created |
| The same set of tools in several sessions | `createJiraIssue` then `createJiraIssueLink` |
| An existing skill that the user starts with a manual prompt | a pasted Jenkins log, and `jenkins-failure` ran one time |

1. Count each request type with `grep -ciE '<regex>' prompts.txt`.
2. Count the tool calls of each signal in each session. Give each signal a name and a regex for the tool name or the tool input:

   ```bash
   python3 -I <skill dir>/scripts/bysession.py --since <date> 'jira_write=createJiraIssue|editJiraIssue' 'gh_reply=pulls/\d+/comments/\d+/replies'
   ```

3. For the strongest signals, read the tool calls of the top sessions with `jq`. The transcripts are in `~/.claude/projects/<project>/<session ID>.jsonl`.

Done when: each signal has a count of prompts or calls, and at least one session ID.

## 4. Sort the candidates

Put each pattern into one group:

- **Worth building**: the pattern occurs 3 times or more, or one occurrence cost a full session of corrections. The steps and the conventions are known from the evidence.
- **Change an existing skill**: an existing skill does the work, but its description does not trigger, or it stops too early. Give the skill and the change.
- **Wait for a second case**: the pattern occurred one time only.
- **Not worth it**: an existing skill does the work, or the pattern has 3 mentions or fewer.

Rank the worth-building candidates by the cost of each occurrence, then by the frequency.

Done when: each pattern from step 3 is in one group.

## 5. Report

Report the groups in the order of step 4. For each candidate, give:

- what the skill does, in one sentence
- the evidence: session IDs, counts, and exact prompts
- the skills that it uses, and why an existing skill does not do the work

Recommend one candidate, with the reason. Ask the user which candidate to build. End the turn.

## 6. Write the handoff

When the user picks a candidate, load the `dev:handoff` skill. Give it the full report of step 5, the scripts' output paths, and these next tasks:

1. Extract the conventions from the evidence sessions. Read only. Done when: a list of the conventions that the skill must keep.
2. Grill the design with `think:grilling`. Use the conventions as the input. Done when: the user approved a list of decisions.
3. Write the skill with `write:writing-for-agents` and `write:asd-ste100`. Add it to `plugins.json`, or to `plugins.local.json` for a fork-only skill. Run `python3 tools/build_plugins.py`. Done when: the build exits with 0.
4. Test the skill on one evidence case, with no external write. Done when: the output agrees with the result in the evidence.
5. Record the candidates that the user did not pick. Ask the user where: GitHub issues in this repo, or a file. Done when: each candidate has a link or a path.
6. Ship the skill with `dev:ship-upstream` if it is in `plugins.json`. Done when: `git status` is clean.

Copy `prompts.txt` to `.agents/handoffs/survey/` beside the handoff file. Git ignores that folder.

Done when: the handoff file exists and has a task graph.
