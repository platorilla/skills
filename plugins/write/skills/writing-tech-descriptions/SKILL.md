---
name: writing-tech-descriptions
description: Write the title and body of a pull request, an issue (bug, task, epic), or a support ticket, including a reply to a customer. Use when the user asks to draft or rewrite one of these, or when another skill needs the text.
---

# Technical descriptions

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| repo, only when the type is a pull request | `git rev-parse --show-toplevel` succeeds in the working directory. | Run the skill in Claude Code or a Code tab session, in the repo. |
| gh, only when the type is a pull request | `gh auth status` succeeds. | Install the GitHub CLI and run `gh auth login`. |

Do the steps in order. Each step ends on its "Done when" line.

## 1. Type

Find the type from the request and the conversation. Then read its reference file, in `references/` beside this file.

| Type | The text is | Read |
| --- | --- | --- |
| PR | a pull request title and body | `references/pr.md` |
| Bug | an issue for something that is broken | `references/bug.md` |
| Task | an issue or story for work to do | `references/task.md` |
| Epic | a parent issue for a body of work | `references/epic.md` |
| Filed ticket | a request that the user sends to IT, a vendor, or another team | `references/filed-ticket.md` |
| Customer reply | an answer on a ticket that a customer reads | `references/customer-reply.md` |

**Customer-facing check.** Do this check for every ticket, and for every issue in a ticketing system. The CLAUDE.md Defaults can list the internal and the customer-facing ticketing systems.

- The system is on the customer-facing list, or the requester is outside the user's organization: the type is customer reply.
- The system is on the internal list: the type is filed ticket.
- Neither the lists nor the requester decide: ask the user before you write.

Done when: you have one type and you read its reference file.

## 2. Caller and repo rules

These rules replace the shape and the title in this skill. The content rules in step 5 still apply.

- **Caller rules.** When the calling skill gives a template or a title rule (for example `to-tickets` or `triage`), use its shape and its title.
- **Repo rules.** For a PR, or for a GitHub issue in the current repo, look for the repo's own rules:

  ```bash
  grep -n -iE 'pull request|pr title|pr description|issue|bug report' AGENTS.md CONTRIBUTING.md 2>/dev/null | head -30
  find . -maxdepth 3 \( -ipath '*pull_request_template*' -o -ipath '*issue_template*' \) -not -path './node_modules/*' 2>/dev/null
  ```

  Read each section and each template that the commands find. Fill each template heading and keep its checkboxes.

Done when: you know the shape and the title rule that apply.

## 3. Style

Load the writing skill that the user names in the request (for example `my-writing-style`). If the user names none, load the one that the CLAUDE.md Defaults name for this type. That skill controls the sentences, the words, and the tone. This skill controls the shape and the title.

## 4. Title

Use the first rule that applies:

| Type | Title | Example |
| --- | --- | --- |
| PR | `<Sentence>` | `Authenticate PR CI against helm-snapshots` |
| Bug | The symptom and its condition | `Release job fails when sizing source and config.yaml differ` |
| Task | `<Sentence>` | `Add a drift check to the release job` |
| Epic | A noun phrase that names the outcome | `Single source for sizing data` |
| Filed ticket | `<System or product>: <symptom>`, with the error code when there is one | `VPN: connection drops every 10 minutes on macOS 27` |
| Customer reply | The existing subject of the thread. For a new case: the status | `Workaround for collector restarts in 2.19.0` |

- `<Sentence>`: imperative, sentence case, names the result, no final period.
- An issue title has no Jira key. The tracker gives the key.
- Urgency goes in the priority field and in the body, not in the title.

## 5. Body

Use the shape from the reference file. These rules apply to every type:

- **Result first.** The first sentence says what changed, what is broken, or what you need.
- **Show, do not describe.** Prose gives only the reason. Show the behaviour:
  - A change in behaviour: a table of example inputs and the result of each.
  - A changed command, config, or output: a short before and after block.
  - A changed flow between components: a small Mermaid diagram.

  Do not repeat in prose what the table shows.
- **Exact text.** Put error messages and output in code font, as they appeared. Shorten a long message with `...`.
- **Reachable references.** Each path, link, and name in the body is one that the reader can open: in the diff, on the base branch, or in a system that the reader can access. Local plans, handoff files, and uncommitted work stay out.

Done when: each line of the reference file's checklist is true.

## 6. Draft and post

1. Write the title and the body to a file in the scratch directory.
2. For a PR, give the file to the calling skill. With no calling skill, show the draft to the user. Stop here: opening the PR is not part of this skill.
3. For an issue or a ticket, show the draft to the user. Post it only when the user asks. Use the connected tool for the system: `gh issue create`, the Atlassian MCP, or the service desk MCP.
4. For a customer reply, get the user's approval of this exact draft before you post it. Get it again after each change.
5. Report the title, the file path, and the URL of the post, or say that the text is a draft.
