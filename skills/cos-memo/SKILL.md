---
name: cos-memo
description: Write a proposal memo that asks for one decision, as a dated private Doc, with options, a recommendation, and a source for each fact.
argument-hint: "<topic>"
disable-model-invocation: true
---

# Proposal memo

The memo asks one reader for one decision. It is one dated Doc, "YYYY-MM-DD Memo <topic>". The memo stays private. When the reader decides, the user captures the decision for the wiki.

## Steps

1. **Load the rules.** Read `../cos-capture/references/COMMON.md` from the base directory of this skill. Load the Config Doc as it says. Find the wiki as `COMMON.md` says. Load `google-dev-docs` as "Writing style" in `COMMON.md` says.

   Done when you have Setting `User` and `User time zone`, the section "People", and the wiki folder or "Wiki not available".

2. **Get the scope.** Get these items from the words of the user. Ask for each item that is missing, one question at a time:
   - The decision: one question with a yes or no answer, or a choice between options.
   - The reader: the person who decides. Use the role from "People".
   - The deadline of the decision, and the reason for it.
   - The options that the user already has in mind.

   Done when you have the decision, the reader, and the deadline.

3. **Create the Doc skeleton.** Find or create the dated Doc as `COMMON.md` says. Put one pending block for each section of "Memo sections".

   Done when the Doc exists and you have its link.

4. **Collect the facts.**
   - The wiki: `wiki/index.md`, then the topic pages, the system pages, the decisions in `docs/adr/`, and the rows of `wiki/open-questions.md` about the topic.
   - The live tools: the current status of each ticket, change, or thread that the memo names.
   - Mark each fact without a source as `Unverified`.

   Done when each fact that the options need has a link or the mark `Unverified`.

5. **Compare the options.** Write 2 to 4 options. Include "no change" when it is possible. For each option, give: what changes, the cost or the effort, the risk, and who is affected. Recommend one option, with the reason in 2 sentences or fewer.

   Done when each option has each of the four items, and one option is recommended.

6. **Fill the sections.** Fill each pending block, one section for each call. Apply "Private items and personal data" in `COMMON.md`.

   Done when the Doc has no pending block.

7. **Review the memo.** Read the memo as the reader. Delete each sentence that the decision does not need. Make sure that the first section gives the decision, the recommendation, and the deadline.

   Done when the first section is complete and each remaining sentence supports the decision.

8. **Report** as `COMMON.md` says. Tell the user that the memo stays private. When the reader decides, the user can run `/cos-capture` with the decision.

## Memo sections

| Section | Content |
| --- | --- |
| Summary | The decision asked, the recommendation, the reader, and the deadline. 4 sentences or fewer. |
| Context | The facts that the reader needs, with links. 2 paragraphs or fewer. |
| Options | A table: option, what changes, cost or effort, risk, who is affected. |
| Recommendation | The option and the reason. |
| Risks and mitigations | A table: risk, likelihood, mitigation. |
| Next steps | The steps after a yes: owner and date for each step. |
| Open questions | The facts marked `Unverified`, and who can answer each. |
| Sources | The links that the memo uses. |
