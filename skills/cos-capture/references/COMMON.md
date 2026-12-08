# Common rules of the cos skills

Each `cos-*` skill reads this file first. The skills hold only the procedure. The names, channels, and facts of the work are in the Config Doc, never in a skill file.

## Terms

| Term | Meaning |
| --- | --- |
| Config Doc | The Claude Doc with the exact title "Chief of staff config". |
| Setting | A row of the table "Skill settings" in the Config Doc. "Setting `X`" is the value in the row with the key `X`. |
| Doc that stays | The Commitments Doc, the People Doc, or the Capture Doc. Their titles are in the settings. |
| Dated Doc | A Doc for one day and one job, for example "2026-12-10 Daily brief". |
| Desk | A session on the Mac of the user. The folder of Setting `Wiki local path` exists. |
| Cloud session | A session in the Code tab of the Claude app, on the phone or in the browser. |
| Unattended run | A run that a scheduled task starts. The prompt contains the word `unattended`. Nobody answers questions. |
| Skills repo | The repo that holds this file. Find it with `realpath <base directory of the skill>/../..`. |

## Load the Config Doc

1. Call the claude-artifacts `list_artifacts` tool with the query `Chief of staff config`.
2. Keep the entry whose title is exactly "Chief of staff config". If no entry matches, stop. See "Stop and ask".
3. Call the Claude Docs `read` tool with `ref` `{"object":"project","id":"<slug>"}`. The result gives the body id of the tab in `files[0].content.id`.
4. Read the body with `engine` `prose` and `payload` `{"kind":"view"}`.
5. Apply each rule in the section "Shared rules".

Done when you have the value of each setting that the skill needs. If a value that the skill needs is empty or `Unverified`, see "Stop and ask".

Other sections of the Config Doc: "People" (names and roles), "Watched sources", "Meeting series". Read them when a step names them.

## Read and write Docs

- Before the first Docs write in a session, call the Claude Docs `guide` tool with the items `topic.index` and `topic.editing`. The guide gives the exact shape of each call.
- To find a Doc by title, use `list_artifacts` with the title as the query. Keep the exact title match. If two entries match, use the newest and tell the user about the other.
- Save each edit directly. Leave out the `suggest` flag. The Docs belong to the user, and the skills write them for the user.
- To add a row to a table, insert the row at the end of the table. Read the table first to get its id.
- If a person changed a block after your read, their text wins. Read the block again and work with what it says now.

### Shapes of the Docs that stay

| Doc | Table columns | Values |
| --- | --- | --- |
| Commitments | Who, What, For whom, Due date, Source link, Status | Status is a dropdown. Read its options from a cell of the table. Write `Unverified` in a cell that no source fills. |
| Capture | Date, Kind, Text, Shared or private, Status | Kind is `note`, `commitment`, `done`, or `interview`. Shared or private is `shared`, `private`, or empty. Status is `new` or `synced`. |
| People | Person, Date, Note, Source | One row for each private note about one person. |

### Dated Docs

The title is `YYYY-MM-DD <Kind>`, or `YYYY-MM-DD <Kind> <subject>`. The date is today in Setting `User time zone`.

| Kind | Skill | Example title |
| --- | --- | --- |
| Daily brief | `cos-brief` | 2026-12-10 Daily brief |
| Weekly status | `cos-status` | 2026-12-10 Weekly status |
| Meeting prep | `cos-prep` | 2026-12-10 Meeting prep Design review |
| Meeting debrief | `cos-debrief` | 2026-12-10 Meeting debrief Design review |
| Memo | `cos-memo` | 2026-12-10 Memo Backup policy |
| Drafts | `cos-draft` | 2026-12-10 Drafts |

1. Find the title with `list_artifacts`. If the Doc exists, change that Doc. Make one Doc for each title.
2. If the Doc does not exist, create it with the Claude Docs `batch` tool, as the guide says: the skeleton first, then one section for each call.
3. Give the link of the Doc in the report.

## Find the wiki

1. If the folder of Setting `Wiki local path` contains `AGENTS.md`, the session is at the desk. The wiki is that folder.
2. Else, look for a folder with the last part of Setting `Wiki GitHub name` as its name. Look in the working directories and in their parent folders. If you find it, the wiki is that folder.
3. Else, the wiki is not available. Continue with the live tools. Write "Wiki not available" at the top of the output.

Before you read pages, read `AGENTS.md` and `wiki/index.md` of the wiki. In a Doc, link a wiki file as `https://github.com/<Wiki GitHub name>/blob/main/<path>`. The link opens on the phone.

## Live tools

Read time-sensitive facts from the live tools: dates, status, who said what, what is open.

| Need | Tools |
| --- | --- |
| Calendar | Microsoft 365 `outlook_calendar_search` |
| Mail | Microsoft 365 `outlook_email_search` |
| Meetings | Granola `search_meetings`, `get_meetings`, `search_transcripts`, `get_meeting_transcript` |
| Chat | Slack `slack_search_public_and_private`, `slack_read_channel`, `slack_read_thread` |
| Tickets and pages | Atlassian `searchJiraIssuesUsingJql`, `searchConfluence`, `getConfluenceContent` |
| Docs | claude-artifacts `list_artifacts`, Claude Docs `read`, `update`, `batch`, `guide` |
| Drafts | Slack `slack_send_message_draft`, Microsoft 365 `outlook_create_draft`, `outlook_create_reply_draft` |

- Give each time in Setting `User time zone`.
- If a tool refuses or is not in the session, write `<tool>: <error text>` in the output. Continue with the next tool.
- Give each fact a link to its source: a Slack permalink, a Granola note URL, a Jira key, an Outlook web link, or a wiki link.

## Writes that a skill can do

The skills write to these places only:

- The Claude Docs of the user.
- Native drafts in Slack and Outlook.
- At the desk only: new files in `.agents/inbox/` of the wiki.

CAUTION: Make a draft and stop. A skill never sends, posts, schedules, forwards, or reacts. It never accepts an invite and never changes a Jira issue, a Confluence page, or a Granola note. The user sends each draft.

If a Slack draft fails with `attached_draft_exists`, tell the user that the channel already has a draft. Give the text in the report.

## Private items and personal data

- A `User view:` line or a judgement about a person goes only to the People Doc. Put it nowhere else: not in the wiki inbox, a status, a brief, or a draft.
- For a person, save only the name, the role, and the hiring status. Replace pay, CV details, performance comments, health, and other personal data with `[redacted: personnel]`.

## Writing style

- A message (Slack or email): use the `my-writing-style` skill. First read its profile, `<skills repo>/skills/my-writing-style/references/style-profile.md`. The profile is empty if its status is "not yet seeded" or "Source samples" has no text. If the profile is empty, use `google-dev-docs`. Then mark the draft "not in your voice yet" in the Doc and in the report. Keep the mark out of the message text.
- A memo: use `google-dev-docs`.
- A dated Doc: the first sentence of each section gives the result. Short sentences, a link for each fact.
- If the Skill tool does not have `my-writing-style` or `google-dev-docs`, read the `SKILL.md` of the skill from the skills repo: `skills/my-writing-style/` or `vendor-overrides/writing-skills/google-dev-docs/`.

## Stop and ask

Stop and ask the user in these cases:

- The Config Doc or a Doc that stays does not exist.
- A setting that the step needs is empty or `Unverified`.
- An item can be shared or private, and the user did not say which.
- Two or more items match, for example two commitments or two meetings.
- Before each native draft, except where the skill says otherwise.
- A step needs a write that "Writes that a skill can do" does not list.

Ask one question at a time. Use the AskUserQuestion tool when it is available. Put the recommended option first.

In an unattended run, do not wait for an answer:

1. Skip the item that needs the answer.
2. Add the question to a section "Questions for the user" at the top of the dated Doc.
3. Continue with the next item.

## Report

End each run with these items:

- The link of each Doc that the run created or changed.
- One line for each change: the Doc and the row or the section.
- One line for each draft: the channel or the recipient, and the link.
- Each tool that refused, with the error text.
