---
name: cos-sync
description: At the desk, move the new rows of the private Capture Doc to the wiki inbox as user-notes sources, or to the private People Doc. The user decides the split.
disable-model-invocation: true
---

# Sync the capture

Sync empties the Capture Doc. The user decides for each row: shared or private.

- A shared row goes to the wiki as a user-notes source in `.agents/inbox/`. The `wiki-ingest` skill of the wiki reviews it later.
- A private row goes to the People Doc.

The wiki is a team repo. The files that sync writes there never name the private Docs.

## Steps

1. **Load the rules.** Read `../cos-capture/references/COMMON.md` from the base directory of this skill. Load the Config Doc as it says. Find the wiki as `COMMON.md` says.
   - If the session is not at the desk, stop. Tell the user that `cos-sync` runs only at the desk.

   Done when you have the wiki folder, Setting `User` and `User time zone`, and the titles of the Capture Doc and the People Doc.

2. **Read the rules of the wiki.** Read `AGENTS.md` of the wiki: the source rules, the personnel rule, and the folders. Read the newest file that matches `raw/documents/*-user-notes*.md`. It is the model for the frontmatter and the body. Read the "Review format" in `.claude/skills/wiki-collect/SKILL.md` of the wiki.

   Done when you know the frontmatter fields, the name pattern of the files, and the review format.

3. **Read the new rows.** Read the table of the Capture Doc. Keep each row with Status `new`.
   - If no row has Status `new`, tell the user and end the run.

   Done when you have the list of new rows, with numbers.

4. **Propose the split.** For each row, propose `shared` or `private`:
   - If the row has a value in "Shared or private", use it.
   - Propose `private` for a `User view:` line, a judgement about a person, hiring details, or a role proposal for a named person.
   - Propose `shared` for the other rows: facts, decisions, interview answers, commitments, and done items.

   Done when each row has a proposal.

5. **Get the decision of the user.** Show the rows in a table: number, date, kind, text, proposal. Ask the user to agree, or to give the change for each number. Continue only when the user answers.

   Done when each row has the decision of the user: `shared`, `private`, or `skip`.

6. **Write the shared rows to the wiki inbox.** Make one source file for each date of the shared rows.
   - Name: the pattern of the user-notes sources, with the next free number. Look for numbers in `raw/documents/` and in `.agents/inbox/`.
   - Frontmatter: the fields of the model file. `participants` is Setting `User`. `origin` is `Capture from the chief-of-staff skills, rows of <date>`.
   - Body: one section for each row. Write the exact text of the row in quotation marks. For an `interview` row, write the question and the answer on separate lines.
   - Apply the personnel rule of `AGENTS.md` before you save the file.
   - Add one item for each file to `.agents/inbox/review.md`, in the review format. Continue the numbers if the file exists. The target folder is `raw/documents/`.

   Done when each shared row is in one source file, and `review.md` has one item for each file.

7. **Write the private rows to the People Doc.** Add one row for each private row:

   | Column | Value |
   | --- | --- |
   | Person | The person that the row is about. Ask if the row names no person or two people. |
   | Date | The date of the Capture row |
   | Note | The text of the Capture row |
   | Source | `Capture <date>` |

   Done when the People Doc has one row for each private row.

8. **Mark the rows.** Set Status to `synced` for each row that went to the wiki or to the People Doc. Leave the skipped rows at `new`.

   Done when each moved row shows `synced`.

9. **Report** as `COMMON.md` says. Add the path of each new file in `.agents/inbox/`. Tell the user to run `wiki-ingest` in the wiki next. Sync makes no commit.
