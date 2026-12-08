---
name: cos-brief
description: Write today's daily brief as a dated private Doc from the calendar, commitments, meetings, chat, mail, and tickets.
argument-hint: "[unattended]"
disable-model-invocation: true
---

# Daily brief

The brief tells the user what needs them today. It is one dated Doc, "YYYY-MM-DD Daily brief". A scheduled task runs this skill on workdays with the word `unattended`. The user can also run it on the phone or at the desk.

## Steps

1. **Load the rules.** Read `../cos-capture/references/COMMON.md` from the base directory of this skill. Load the Config Doc as it says.

   Done when you have Setting `User`, `User time zone`, `User Slack ID`, `Brief Slack channels`, and the titles of the Docs that stay.

2. **Find the window.** The window starts at the date of the newest "Daily brief" Doc. Find it with `list_artifacts` and the query `Daily brief`. If no brief exists, the window starts 24 hours ago. On a Monday, the window starts on the Friday before or earlier. The window ends now.

   Done when you have the start and the end of the window, in Setting `User time zone`.

3. **Create the Doc skeleton.** Find or create the dated Doc "YYYY-MM-DD Daily brief" as `COMMON.md` says. Put one pending block for each section of "Brief sections".

   Done when the Doc exists and you have its link.

4. **Collect the items.** Read each source below. Keep each item with its time, its people, and its link.

   | Source | Read |
   | --- | --- |
   | Calendar | The events of today. For each event: the time, the title, the attendees, and the link. |
   | Commitments Doc | The rows that are not done. Mark each row that is due today, due in the next 2 workdays, or late. |
   | Capture Doc | The number of rows with Status `new`. |
   | Meetings | The Granola meetings in the window. For each meeting: the decisions and the actions for the user or for the people in "People" of the Config Doc. |
   | Chat | Slack messages in the window that mention Setting `User Slack ID`, the direct messages to the user, and the messages in Setting `Brief Slack channels`. |
   | Mail | Outlook mail in the window that is to the user and that asks for an action or an answer. |
   | Tickets | Jira issues assigned to the user and updated in the window: `assignee = currentUser() AND updated >= "<window start>"`. |
   | Wiki | If the wiki is available, the entries in `wiki/log.md` after the window start. |

   Done when each source has items, "nothing new", or a refusal line as `COMMON.md` says.

5. **Pick the top items.** Choose 3 items or fewer that need the user today. Rank by these rules, in this order:
   1. A commitment of the user that is late or due today.
   2. A question or a request to the user that is not answered.
   3. A meeting today that needs preparation. Add "Run `/cos-prep <meeting>`".
   4. A change that blocks other work.

   Done when the top list has 3 items or fewer, and each item has a reason and a link.

6. **Fill the sections.** Fill each pending block with its section, one section for each call. Apply "Private items and personal data" in `COMMON.md`.

   Done when the Doc has no pending block.

7. **Report** as `COMMON.md` says. In an unattended run, the report is the Doc link and the number of items in each section.

## Brief sections

Write the sections in this order. Leave out a section that has no items, except "Top items".

| Section | Content |
| --- | --- |
| Questions for the user | Only in an unattended run with open questions. See "Stop and ask" in `COMMON.md`. |
| Top items | The list from step 5. One line for each item: the action, the reason, the link. |
| Today | A table of the events: time, title, attendees, prep (a link to the "Meeting prep" Doc, or `/cos-prep` to run). |
| Commitments | A table of late and due rows: who, what, for whom, due date, link. Late rows first. |
| New since the last brief | Short lists for meetings, chat, mail, and tickets. One line for each item, with the link. |
| Waiting on others | Commitments of other people to the user that are open. |
| Inbox | The number of Capture rows with Status `new`. If the number is more than 0, add "Run `/cos-sync` at the desk". |
| Not checked | Each source that refused, with the error text. |
