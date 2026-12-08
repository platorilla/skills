---
name: cos-capture
description: Save a quick note, a new commitment, or a finished commitment to the private chief-of-staff Docs. Use when the user says capture, note this, I promised, they promised, or a commitment is done.
argument-hint: "<note | commitment | done> <text>"
---

# Capture

Capture saves one item from the user to the Docs that stay. It works on the phone and at the desk. It writes only to Claude Docs.

## Steps

1. **Load the rules.** Read `references/COMMON.md` in the base directory of this skill. Load the Config Doc as it says.

   Done when you have the titles of the Capture Doc and the Commitments Doc, and Setting `User time zone`.

2. **Sort the item.** Give it one kind:
   - `note`: a fact, an idea, a decision, or an opinion.
   - `commitment`: a person agreed to do something. The person can be the user or another person.
   - `done`: a commitment is complete.

   If the words of the user give no kind, ask. If the text has more than one item, sort each item.

   Done when each item has one kind.

3. **Get the fields.**
   - For a `commitment`, get: who, what, for whom, the due date, and the source link. Use the words of the user. Write `Unverified` for each field that the user does not give. Ask only for "who" and "what" when they are missing.
   - For a `done`, read the Commitments table. Find the open rows that match the words of the user. If two or more rows match, ask which row. If no row matches, tell the user and save the item as a `note`.
   - For a `note`, mark Shared or private only when the user says it. A line that starts with `User view:` is `private`.

   Done when each item has all its fields, or `Unverified` in a field.

4. **Write the Commitments Doc.**
   - For a `commitment`, add one row. Set Status to the first dropdown option that means open.
   - For a `done`, set Status of the matched row to the dropdown option that means done.

   Done when the Doc shows the row or the new status. Skip this step for a `note`.

5. **Write the Capture Doc.** Add one row for each item:

   | Column | Value |
   | --- | --- |
   | Date | Today in Setting `User time zone` |
   | Kind | The kind from step 2 |
   | Text | The words of the user. Apply "Private items and personal data" in `COMMON.md`. |
   | Shared or private | From step 3, or empty |
   | Status | `new` |

   The `cos-sync` skill reads this row later and the user decides the shared or private split then.

   Done when the Capture Doc has one new row for each item.

6. **Report** as `COMMON.md` says. Keep it to one line for each item.
