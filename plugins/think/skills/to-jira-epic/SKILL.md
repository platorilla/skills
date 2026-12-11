---
name: to-jira-epic
description: Create or reconcile the child issues of an existing Jira epic from a design doc, a handoff, or a plan, with batch labels, Blocks links, and rank. Use when the user asks to fill an epic, to create issues from a design, or to fix the batches, labels, or order of an epic's children.
argument-hint: "<epic key> [design doc or handoff path] [preview]"
---

# To Jira epic

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| folder | The session has a working folder that the user opened: Claude Code, a Code tab session, or a Cowork folder. A chat code sandbox does not count, because its files are lost when the chat ends. | Run the skill in Claude Code, or in Cowork with the project folder. |
| atlassian | A Jira tool of the Atlassian MCP server, such as `getJiraIssue`, is in the session, loaded or deferred. | Connect the Atlassian connector, or add the Atlassian MCP server, then start a new session. |

The epic must exist. This skill writes its children, their `batch-N` labels, their Blocks links, their rank, and the batch index of the epic description. Every write goes into one preview, and the user approves the preview once.

## Terms

- **Item**: one unit of work in the input. It is a row of a pieces table, a task of a handoff, or a step of a plan.
- **Child**: an issue whose parent is the epic.
- **Open**: a child whose status category is not Done.
- **Batch**: the label `batch-N` on an open child. N is 1 when no open child blocks it. Otherwise, N is 1 plus the highest N of the open children that block it. `batch-1` means "can start now". A closed child gets no label and is not part of the chain.
- **Marker**: the text `piece <N>` at the end of the Design line of a body. Reconcile mode matches children to items with it.
- **Preview**: one file that lists every write, in the order of step 8.

If the user gives `preview`, stop after step 7. Make no write to Jira.

## Steps

### 1. Read the epic

1. Get the `cloudId` from `getAccessibleAtlassianResources`, or use the site hostname of a link that the user gave.
2. Read the epic with `getJiraIssue`. Its project is the project of the children.
3. Read the children with `searchJiraIssuesUsingJql`. Use the JQL `parent = <EPIC> ORDER BY rank ASC`, `view: "full"`, and the fields `summary`, `status`, `labels`, `issuelinks`, `description`, `issuetype`.
4. Find the issue type. Use the type of the existing children. If the epic has no children, use `Task` when `listJiraProjectIssueTypesMetadata` lists it. If it does not list `Task`, ask the user.

Done when: you have the epic description, the project key, the issue type, and each child with its status, labels, and Blocks links.

### 2. Read the input

| Input | Items | Dependencies | Repo |
| --- | --- | --- | --- |
| Design doc | Each row of the pieces table in the delivery section | The `Depends on` column | The `Repo` column |
| Handoff file | Each task under `## Next tasks`, except the delete task | The `Depends on:` lines | The files of the task, or the `Repo:` line of the handoff |
| Plan in the conversation | Each numbered step | The plan, if it gives them | The plan |

- If the input has an `Owner` column, read it.
- A dependency that is a Jira key becomes a Blocks link to that key.
- A dependency that is a node in the diagram of the design doc (for example a release gate) gets the dependencies of that node.
- Put each other dependency on the unresolved list of the preview.
- The Design line links only to a design doc that is on the default branch of its remote. Find the default branch with `git symbolic-ref refs/remotes/origin/HEAD`. Make sure that `git log origin/<default branch> -- <path>` prints a commit. If it prints nothing, put the doc on the unresolved list. For a handoff or a plan, the body has no Design line.

Done when: each item has a number, a title, one or more repos, a list of dependencies, and its design section, if it has one.

### 3. Make the issue list

- Make one issue for each item in each repo. The issues of one item share the dependencies of that item. An item that depends on a split item depends on each of its issues.
- An item that the input or the user assigns to another epic gets no issue. If the user gives its key, add a Blocks link. The epic description gets one line about it (see step 6).
- Give each issue a title with the task rule of the `write:writing-tech-descriptions` skill. The title of a split issue names the part of the work in its repo.

Done when: each item has its issues, or is on the list of items in another epic.

### 4. Match the children

Do this step only when the epic has children.

1. Match a child to an issue when the design doc, the marker, and the repo are the same.
2. Match each remaining child to an issue with the same title.
3. Put each child and each issue that has no match on the pairing list of the preview. The user pairs them, or keeps them separate.

Done when: each child is matched, or is on the pairing list.

### 5. Find the links and the batches

1. Make the target set of Blocks links from the dependencies of the issues.
2. Compare the target set with the Blocks links of the children. A link that is in the target set and not in Jira goes on the add list. A link that is in Jira and not in the target set goes on the extra list. The user decides for each extra link.
3. Calculate the batch of each open issue from the target set and the extra links that the user keeps.
4. Find the rank order. Sort the open issues by batch, then by item order in the input. The closed children keep their rank.

`createJiraIssueLink` with `linkType: "Blocks"` reads "`inwardIssue` blocks `outwardIssue`". The blocker is the inward issue.

Done when: each open issue has one batch and one position in the rank order.

### 6. Write the bodies and the epic description

Load the `write:writing-tech-descriptions` skill. Give it this template as the caller rule. It writes Summary and Acceptance criteria from `references/task.md`.

```markdown
Repo: <repo> · Owner: <team>

Summary: <one to three sentences>

Acceptance criteria:
- <3 to 6 checks>

Design: [<doc ID> § <section title>](<blob URL of the doc on the default branch>#<anchor>) · piece <N>
```

- The owner comes from the `Owner` column. If the input has no `Owner` column, the preview asks for one owner for each repo. If the user gives no owner, write `Repo: <repo>` only.
- A dependency is a Blocks link, not text in the body.
- In reconcile mode, keep the summary and the body of each matched child. The preview shows each difference, and the user selects the children to rewrite.

Write the batch index of the epic. Use one line for each batch, and one line for each item in another epic:

```markdown
Tasks by batch:

Each child task has a batch label, set from the Blocks links on the tasks. A batch can start when every batch before it is done. Tasks in the same batch do not block each other and can run in parallel. Each label below opens that batch's tasks.

1. [batch-1](https://<site>/issues/?jql=parent%20%3D%20<EPIC>%20AND%20labels%20%3D%20batch-1%20ORDER%20BY%20rank)

<KEY> also belongs in batch <N>. It is a child of <OTHER EPIC>, so it has no batch label.
```

- If the epic description is empty, write the full epic with `references/epic.md` of `writing-tech-descriptions`, and put the batch index before the Design links.
- If the epic description has text, replace its batch index. If it has no batch index, add the batch index before the Design links, or at the end.
- The epic keeps its labels. The children get only their `batch-N` label.

Done when: each new issue has a body, and the epic has a new batch index.

### 7. Write the preview

Write the preview to a file in the scratch directory. Show the user the file path and these sections, in order:

1. **Questions**: the owner of each repo, the pairing list, the unresolved list.
2. **Creates**: a table of the new issues, with title, repo, batch, and blocked by.
3. **Labels**: each child whose labels change, with the old and the new labels.
4. **Links to add**: each link, as `<blocker> blocks <blocked>`.
5. **Extra links**: each link that the input does not give. The default is to delete it. The user can keep each one.
6. **Body differences**: each matched child whose body differs from the input. The default is to keep the body.
7. **Rank**: the final order of the open issues, with their batch.
8. **Epic description**: the new batch index, or the full new description.

When the user answers a question or changes a decision, calculate the affected sections again and show them again.

Done when: the user approves the preview, or the user gave `preview`.

### 8. Apply the preview

CAUTION: Make only the writes that the approved preview lists. A write that is not in the preview needs a new approval.

1. Create the new issues in rank order with `createJiraIssue`. Use `parent: "<EPIC>"`, the project key, the issue type, `labels: ["batch-N"]`, and `contentFormat: "markdown"`.
2. Set the labels of each changed child with `editJiraIssue`. Send the full list of labels.
3. Rewrite the bodies that the user selected.
4. Add each link of the add list. Run `discover` to get `createJiraIssueLink`, then call it with `executeWrite`.
5. Delete the extra links that the user did not keep. The Atlassian MCP has no operation to delete an issue link. Run `discover` for one. If it finds none, give the user the list to delete in Jira by hand.
6. Rank the open issues. For each issue after the first, call `editJiraIssue` with `rankAfterIssue` set to the issue before it. Skip each issue that is already in its position.
7. Write the epic description with `editJiraIssue` and `contentFormat: "markdown"`.

If a write fails, stop. Report the writes that are complete and the error. A new run of this skill matches the new children and continues from there.

Done when: each write of the preview is complete, or the user has the list of links to delete by hand.

### 9. Check the result

Read the children again with the JQL of step 1. Compare the labels and the rank order with the preview. Report the epic URL, the number of creates, edits, links, and rank changes, and each difference from the preview.
