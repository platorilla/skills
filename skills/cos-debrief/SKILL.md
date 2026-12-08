---
name: cos-debrief
description: Debrief one meeting from its Granola notes and transcript. Write a dated private Doc with decisions, commitments, and answers, then save the new commitments.
argument-hint: "[meeting title, or last]"
disable-model-invocation: true
---

# Meeting debrief

The debrief is one dated Doc, "YYYY-MM-DD Meeting debrief <meeting title>". The date is the date of the meeting. The debrief adds the new commitments to the Commitments Doc after the user agrees.

The wiki gets the meeting through its own collect of the meeting notes. The debrief sends only the remarks of the user to the Capture Doc.

## Steps

1. **Load the rules.** Read `../cos-capture/references/COMMON.md` from the base directory of this skill. Load the Config Doc as it says.

   Done when you have Setting `User` and `User time zone`, the section "People", and the titles of the Docs that stay.

2. **Find the meeting.** Search Granola with the words of the user. If the user gives no words, use the newest meeting that has ended. If two or more meetings match, ask which meeting.

   Done when you have one meeting ID, its title, its date, and its attendees.

3. **Read the meeting.** Get the notes with `get_meetings`. Get the full transcript with `get_meeting_transcript`. Continue with `next_offset` until the result has `truncated: false`.
   - If the transcript is not available, use the notes. Write "Transcript not available: <reason>" in the Doc.

   Done when you have the notes and the full transcript, or the reason that the transcript is missing.

4. **Find the prep.** Find the Doc "<date> Meeting prep <meeting title>" with `list_artifacts`. If it exists, read its "Questions to ask".

   Done when you have the list of prep questions, or "no prep".

5. **Extract the items.** Use the transcript for each fact. Use the notes only to find where to look.
   - Decisions: what was decided, and who decided.
   - Commitments: who agreed to do what, for whom, and by when. Include the commitments of the user and the commitments to the user.
   - Answers: for each prep question, the answer, "partly answered", or "not asked".
   - New open questions: the questions that nobody answered, and who can answer each.

   Done when each prep question has a result and each commitment has who and what.

6. **Create and fill the Doc.** Find or create the dated Doc as `COMMON.md` says. Fill one section for each call, in the order of "Debrief sections". Apply "Private items and personal data" in `COMMON.md`.

   Done when the Doc has no pending block.

7. **Confirm the commitments.** Show the user the list of commitments from step 5, with numbers. Ask which numbers to save. In an unattended run, save none and add the list to "Questions for the user".

   Done when the user chose the numbers, or the run is unattended.

8. **Save the commitments.** For each chosen number, add a row to the Commitments Doc, as step 4 of `../cos-capture/SKILL.md` says. Use the Granola note URL as the source link.

   Done when the Commitments Doc has one new row for each chosen number.

9. **Save the remarks of the user.** Ask the user if they want to add a remark about the meeting. Save each remark as a Capture row, as step 5 of `../cos-capture/SKILL.md` says.

   Done when each remark has a Capture row, or the user has no remark.

10. **Offer follow-ups.** If a commitment of the user is a message to send, offer `/cos-draft` with the recipient and the subject.

11. **Report** as `COMMON.md` says.

## Debrief sections

| Section | Content |
| --- | --- |
| Summary | 3 sentences or fewer: the result of the meeting against the goal of the prep. |
| Decisions | A list: the decision, who decided, the link to the transcript passage. |
| Commitments | A table: who, what, for whom, due date, saved (yes or no). |
| Answers to the prep questions | A table: question, answer, result (answered, partly answered, not asked). |
| New open questions | A table: question, who can answer. |
| Not checked | Each source that refused, with the error text. |
