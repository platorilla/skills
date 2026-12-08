---
name: cos-prep
description: Prepare for one meeting. Write a dated private Doc with the attendees, what changed since the last meeting, open commitments, and the questions to ask.
argument-hint: "[meeting title, time, or next]"
disable-model-invocation: true
---

# Meeting prep

The prep is one dated Doc, "YYYY-MM-DD Meeting prep <meeting title>". Its list of questions replaces a questionnaire for a meeting. After the meeting, `cos-debrief` compares the answers with this list.

## Steps

1. **Load the rules.** Read `../cos-capture/references/COMMON.md` from the base directory of this skill. Load the Config Doc as it says. Find the wiki as `COMMON.md` says.

   Done when you have Setting `User` and `User time zone`, the sections "People" and "Meeting series", and the titles of the Docs that stay.

2. **Find the meeting.** Search the calendar with the words of the user. If the user gives no words, use the next event of today that has other attendees.
   - If two or more events match, ask which event.
   - If the meeting has a past instance, find the newest one in Granola. Match by the title, or by the series in "Meeting series".

   Done when you have one event: the title, the start time, the attendees, the agenda text, and the past instance or "first meeting".

3. **Ask for the goal.** Ask the user one question: "What do you need from this meeting?" Give 2 to 4 options from the agenda and the open commitments. Skip this step if the user already gave the goal.

   Done when you have the goal in one sentence.

4. **Create the Doc skeleton.** Find or create the dated Doc as `COMMON.md` says. Put one pending block for each section of "Prep sections".

   Done when the Doc exists and you have its link.

5. **Collect the facts.** For each source, keep each fact with its link.
   - The attendees: the role of each person from "People" in the Config Doc. If the wiki has a person page, read it.
   - The past instance: its decisions and its actions, and which actions are still open.
   - The Commitments Doc: the open rows where an attendee is in "Who" or in "For whom".
   - The wiki: the rows of `wiki/open-questions.md` where "Who can answer" names an attendee. Read the topic pages that the agenda names.
   - The live tools: Slack threads, mail, and Jira issues with the attendees in the last 14 days that touch the agenda or the goal.

   Done when each source has facts, "nothing found", or a refusal line.

6. **Write the questions.** Write the questions that close the gap between the goal and the facts.
   - Order them by importance. The meeting can end early.
   - One idea for each question. Name the attendee who can answer it.
   - If the question comes from `wiki/open-questions.md`, link the row.
   - Add a one-line reason only where the question can be read in two ways.

   Done when each part of the goal has a question, or a fact that already answers it.

7. **Fill the sections.** Fill each pending block, one section for each call. Apply "Private items and personal data" in `COMMON.md`.

   Done when the Doc has no pending block.

8. **Report** as `COMMON.md` says. Add the three most important questions to the report.

## Prep sections

| Section | Content |
| --- | --- |
| Goal | The goal from step 3, and the decision that depends on it. |
| Attendees | A table: person, role, what the person can answer or decide. |
| Since last time | The decisions and the open actions of the past instance, and changes since then. |
| Open commitments | A table of the open rows from the Commitments Doc: who, what, for whom, due date. |
| Questions to ask | The numbered list from step 6. |
| Talking points | 5 or fewer points the user wants to make. Each point has a fact and a link. |
| Not checked | Each source that refused, with the error text. |
