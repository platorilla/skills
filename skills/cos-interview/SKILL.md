---
name: cos-interview
description: Interview the user one question at a time about the open questions that the user can answer, and save each answer to the private Capture Doc.
argument-hint: "[topic] [number of questions]"
disable-model-invocation: true
---

# Decision interview

The interview asks the user the open questions that only the user can answer. It asks one question at a time. Each answer becomes a Capture row with the kind `interview`. Later, `cos-sync` stages the answers for the wiki.

## Steps

1. **Load the rules.** Read `../cos-capture/references/COMMON.md` from the base directory of this skill. Load the Config Doc as it says. Find the wiki as `COMMON.md` says.

   Done when you have Setting `User`, the title of the Capture Doc, and the wiki folder. If the wiki is not available, ask the user for a topic and use the questions of the user.

2. **Pick the questions.** Read `wiki/open-questions.md`. Keep each open row where "Who can answer" names Setting `User`, by the full name or the first name.
   - If the user gave a topic, keep only the rows under that topic or that name it.
   - Leave out a question that a Capture row with the kind `interview` already answers.
   - Put first each question that blocks a decision or a commitment. Keep the other questions in the order of the file.
   - Keep the number that the user gave. The default is 5.

   Done when you have the list of questions, or you told the user that no open question names them.

3. **Prepare each question.** Read the page that the "Raised in" link of the row points to. Write 2 to 4 answer options from the facts on the page. Put the option that the facts support first and mark it "(Recommended)". If the facts support no option, mark none.

   Done when each question has its options and the link of its row.

4. **Ask the questions.** Ask one question at a time with AskUserQuestion. Give the context in one sentence and the options. The user can choose "Other" and type an answer.
   - After each answer, save it at once. See step 5.
   - If the user says stop, end the loop.

   Done when each question has an answer, a skip, or the user said stop.

5. **Save each answer.** Add one Capture row for each answer, as step 5 of `../cos-capture/SKILL.md` says, with these values:

   | Column | Value |
   | --- | --- |
   | Kind | `interview` |
   | Text | `Q: <question> A: <answer>`. If the user chose an option, add the full text of the option. Add the wiki path of the question row. |
   | Shared or private | Empty, unless the user says it |

   Done when each answer has one Capture row.

6. **Report** as `COMMON.md` says. Add the number of answers and the number of skipped questions. Tell the user to run `/cos-sync` at the desk.
