---
name: inline-comments
description: Post review findings as inline comments on a GitHub pull request, as one review, after the user approves the drafts. Use when the user asks to post, write, or draft inline comments or review comments on a PR.
argument-hint: "[finding numbers] [PR number]"
---

# Inline review comments

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| repo | `git rev-parse --show-toplevel` succeeds in the working directory. | Run the skill in Claude Code or a Code tab session, in the repo. |
| gh | `gh auth status` succeeds. | Install the GitHub CLI and run `gh auth login`. |

Each finding becomes one comment with an **anchor**: a file and a line inside the PR diff. All comments go out together as one review, so the author gets one notification.

## Steps

1. **PR.** Take the PR number from the user or the conversation. Otherwise use the PR of the current branch.

   ```bash
   gh pr view <number> --json number,url,headRefOid,headRefName
   ```

2. **Anchor each finding.** Write down the numbers of the findings that the user chose. Those findings, and no others, are the work list.

   To see the lines of a file that can take a comment, run this from inside the repo:

   ```bash
   python3 "${CLAUDE_SKILL_DIR}/scripts/check_anchors.py" <number> --show <path>
   ```

   It prints each line of the diff for that file with its side and line number. The script is in `scripts/` beside this file.

   - `path`: relative to the repo root.
   - `line`: the line number in the PR version of the file, with `"side": "RIGHT"`.
   - A range: add `start_line` for the first line; `line` is the last line.
   - A removed line: the line number in the base version, with `"side": "LEFT"`.
   - A finding with no line in the diff (the whole PR, a missing file) goes in the review `body`.
   - **Hold** a finding when the diff contradicts its claim, or when you cannot find the line that it is about. A held finding stays out of `review.json`. Tell the user the reason in step 5.

   Done when each chosen finding is anchored, in the `body`, or held, and `review.json` will contain no other finding.

3. **Write `review.json`** in the scratch directory:

   ```json
   {
     "commit_id": "<headRefOid>",
     "event": "COMMENT",
     "body": "<legend, then findings with no line>",
     "comments": [
       { "path": "docs/example.md", "line": 44, "side": "RIGHT", "body": "🔴 <comment text>" }
     ]
   }
   ```

   Comment text:
   - The finding only: what is wrong, and the evidence (the rule, the line it conflicts with, the case that fails).
   - One to three sentences. Add a fix suggestion only when the user asks for one.
   - Self-contained: the PR author reads this comment alone. Use names that exist in the PR. Finding numbers, session notes, and local file paths stay out.
   - Style: the style that the CLAUDE.md Defaults name for PR text. Load that writing skill before you write. Code identifiers go in backticks.
   - Severity: when the finding has a mark from `code-review`, start the text with its marker. `hard` is 🔴. `judgement` is ⚠️.

   Review body: when any finding has a marker, start the `body` with this legend. Keep only the lines for the markers that the review uses.

   ```text
   🔴 Hard finding: the change breaks a spec requirement or a documented rule of this repo. Address each one before merge.
   ⚠️ Judgement call: my technical opinion. Feel free to challenge it; reply with your reasoning.
   ```

   After the legend, add each finding that has no line in the diff, with its marker.

4. **Check the anchors** from inside the repo:

   ```bash
   python3 "${CLAUDE_SKILL_DIR}/scripts/check_anchors.py" <number> <path to review.json>
   ```

   Each `ok` line ends with the text of the anchored line. Done when every comment prints `ok` and that text is the line the finding is about. For a comment that prints `NOT IN DIFF`, move the anchor to a line in the ranges the script prints, or move the finding to the review `body`. Then run the script again.

5. **Show the drafts** to the user: the review `body`, then one entry for each chosen finding: `Finding <n>`, `path:line`, then the text. Mark each anchor that differs from the line in the finding. List each held finding with its reason. Wait for approval. Apply the edits the user gives, and repeat step 4 if an anchor changed.

   If you are a subagent, return the drafts and the path of `review.json` to the caller, and stop here. The caller shows the drafts and posts after approval.

6. **Post** after the approval:

   ```bash
   gh api "repos/{owner}/{repo}/pulls/<number>/reviews" --method POST --input review.json --jq '.html_url,.state'
   ```

   `gh` fills `{owner}` and `{repo}` from the current repo. The expected state is `COMMENTED`.

7. **Report** the review URL and the number of comments posted.

`event` is always `COMMENT`. Approval and change requests stay with the user.
