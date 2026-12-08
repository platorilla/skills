---
name: cos-status
description: Write the weekly status as a dated private Doc, and save the status message as a Slack draft to the status reader.
argument-hint: "[unattended]"
disable-model-invocation: true
---

# Weekly status

The status is one dated Doc, "YYYY-MM-DD Weekly status". The status reader presents it at the status meeting. The skill also saves a short status message as a Slack direct message draft to the status reader. The user sends the draft.

A scheduled task runs this skill on the day of the status meeting with the word `unattended`.

## Steps

1. **Load the rules.** Read `../cos-capture/references/COMMON.md` from the base directory of this skill. Load the Config Doc as it says. Find the wiki as `COMMON.md` says.

   Done when you have Setting `User`, `User time zone`, `Status reader`, `Status reader Slack ID`, `Status meeting`, and the titles of the Docs that stay.

2. **Find the window.** The window starts at the date of the newest "Weekly status" Doc. Find it with `list_artifacts` and the query `Weekly status`. If no status exists, the window starts 7 days ago. The window ends now.

   Done when you have the start and the end of the window.

3. **Create the Doc skeleton.** Find or create the dated Doc as `COMMON.md` says. Put one pending block for each section of "Status sections".

   Done when the Doc exists and you have its link.

4. **Collect the items.** Keep each item with its date and its link.

   | Source | Read |
   | --- | --- |
   | Capture Doc | The rows with the kind `done` in the window. |
   | Commitments Doc | The rows that are not done. Mark the late rows. |
   | Dated Docs | The "Daily brief", "Meeting debrief", and "Memo" Docs in the window. Read their top items, decisions, and asks. |
   | Wiki | The entries in `wiki/log.md` in the window. The new decision files in `docs/adr/`. |
   | Tickets | Jira issues assigned to the user, resolved or updated in the window. |

   Done when each source has items, "nothing new", or a refusal line.

5. **Fill the sections.** Fill each pending block, one section for each call. Write for the status reader, who presents the status to other people. Apply "Private items and personal data" in `COMMON.md`.

   Done when the Doc has no pending block.

6. **Write the message.** Write the status message to the status reader. Use "Writing style" in `COMMON.md`. The message has the headline, the asks, and the link of the Doc. Keep it to 15 lines or fewer. Put the message in the section "Message to the status reader".

   Done when the section has the message text.

7. **Make the Slack draft.** Call `slack_send_message_draft` with Setting `Status reader Slack ID` as `channel_id`.
   - In an unattended run, make the draft without a question. The draft is not sent.
   - In other runs, show the message to the user and get the approval first.
   - If the tool returns `attached_draft_exists`, write that in the report. The message text stays in the Doc.

   Done when the tool returned a link, or the report has the error.

8. **Report** as `COMMON.md` says. In an unattended run, the report is the Doc link and the draft link.

## Status sections

| Section | Content |
| --- | --- |
| Questions for the user | Only in an unattended run with open questions. |
| Headline | 3 sentences or fewer: the most important result, the biggest risk, the main ask. |
| Done | A list of the items completed in the window, with links. |
| In progress | A table: item, owner, next step, due date. |
| Next week | 5 items or fewer that the user plans. |
| Decisions | The decisions in the window, with links. |
| Risks and asks | A table: risk or ask, impact, what the user needs from the status reader. |
| Message to the status reader | The text of step 6. |
| Not checked | Each source that refused, with the error text. |
