---
name: pr
description: Commit, push, and open or update a GitHub pull request with the user's branch, title, and description conventions. Use when the user asks to commit, push, create or open a PR, or update a PR description.
argument-hint: "[commit] [push] [create | update] [draft] [base <branch>]"
---

# Commit, push, pull request

Do only the verbs the user asked for:

| The user said | Run steps |
| --- | --- |
| commit | 1 to 3 |
| commit and push, or push | 1 to 4 |
| create or open a PR | 1 to 9 (step 3 only if the user also said commit) |
| update the PR description | 1, 5, 7, 8, 9 |

Changes that the user did not mention stay as they are. List them in the report.

**Repo rules win.** Where the repo states its own rule for a branch name, commit message, PR title, label, or changelog, follow the repo. Look before step 2:

```bash
grep -n -iE 'commit message|pull request|pr title|branch nam|changelog|label' AGENTS.md CONTRIBUTING.md 2>/dev/null | head -30
```

Read each section that the matches point to. No match, or no such files, means the defaults in this skill apply.

## Steps

1. **State.**

   ```bash
   git status --short
   git branch --show-current
   git symbolic-ref --short refs/remotes/origin/HEAD
   ```

   The last command prints the default branch as `origin/<name>`.

2. **Branch.** If the current branch is the default branch, create a branch before you commit: `git switch -c task/<KEY>-<slug>`.
   - `<KEY>`: the Jira key from the user or the conversation, in capitals (`REP-1234`). Use `NOJIRA` when there is none.
   - `<slug>`: two to five lowercase words joined by hyphens that name the change.
   - Use `feature/` in place of `task/` only when the user calls the work a feature.

3. **Commit.**
   - Stage by path, and only the files that belong to the change: `git add <path> ...`. Session files stay unstaged: `handoff.md`, plans, notes, scratch output.
   - Run `git diff --cached --stat`. Done when every staged file belongs to the change.
   - Subject: copy the pattern of `git log -8 --format=%s`. If the log shows no pattern, use `<KEY>: <Imperative sentence>`, 72 characters or fewer. Add a body only when the subject cannot carry the reason.
   - One commit for each logical change. End the message with the attribution trailer that the session provides.

4. **Push.** `git push -u origin HEAD`. After a history rewrite that the user asked for, use `git push --force-with-lease`.

5. **Existing PR.** `gh pr view --json number,url,state,title,baseRefName,isDraft`. If the branch has an open PR, this run is an update: keep its base and go to step 7. The message `no pull requests found` means there is no PR; continue with step 6. Any other error (authentication, unknown host) stops the run: report the error text.

6. **Base.** A base that the user stated wins. Otherwise run the script in `scripts/` beside this file:

   ```bash
   bash "${CLAUDE_SKILL_DIR}/scripts/guess-base.sh"
   ```

   It prints the branch that the work was cut from. If that is the default branch, use it. If it is a different branch, ask the user to confirm the base, and create the PR after the answer. If the script fails, report its error and ask the user for the base.

7. **Title.** The branch name decides the form:

   | Branch | Title |
   | --- | --- |
   | `feature/<KEY>-...` | `<KEY>: <Sentence>` |
   | any other branch that contains a key | `<KEY>: [task] <Sentence>` |
   | no key in the branch | `NOJIRA: [task] <Sentence>` |

   `<Sentence>`: imperative, sentence case, names the result, no final period. Examples:
   - `REP-4811: Authenticate PR CI against helm-snapshots`
   - `REP-4811: [task] Disable the sizing data platform version test`
   - `NOJIRA: [task] Fix the 2.19.0 changelog`

   For an update, keep the current title unless the user asks for a new one.

8. **Body.** Write it to a file in the scratch directory.
   - Source: `git log --format='%s%n%b' origin/<base>..HEAD` and `git diff --stat origin/<base>...HEAD`. Include commits that are not pushed yet. Describe the net change against the base, as the reviewer sees it.
   - Style: the style that the CLAUDE.md Defaults name for PR text. Load that writing skill before you write, and take its rules for sentences and word choice. The headings and the shape come from this skill.
   - Shape. Use the first row that fits:
     - One commit that does one thing: one to three sentences that say what changed and why. No headings.
     - A fix for a bug or a failed build: `## Problem`, `## Change`, `## Verify`.
     - Anything larger: one or two sentences that say what changed and why. Then the examples (next bullet). Then, only if the reviewer needs a map, one line for each new file or component, in backticks. Then `## Testing`: what ran, the result, and what was not tested, as short bullets.
   - **Show, do not describe.** Prose carries only the reason. Show the behaviour with examples:
     - A change in behaviour: a table of example inputs and the result of each, with the real output or error text in code font. Shorten a long message with `...`.
     - A changed command, config, or output: a short before and after block.
     - A changed flow between components: a small Mermaid diagram.

     Do not list in prose what the table already shows. Example:

     ```markdown
     The Demoter now checks `channels` before `ptk rollback-release --yes` runs. Before, a blank value demoted the release on every channel.

     | `channels` | Result |
     | --- | --- |
     | blank | `channels is blank. ... List each channel.` |
     | `nightly` | `channel(s) not found: nightly. Valid channels: ...` |
     | `Unstable, unstable` | Demotes on `unstable`, once. |
     ```
   - Add `## After merge` when a person must act after the merge (run Terraform, cherry-pick, update another PR).
   - A stacked PR starts with `Part <n> of <m> for <KEY>. Stacked on #<number>.`
   - Every path that the body names is in the diff or on the base branch. Local plans, handoff files, and uncommitted work stay out.
   - End with the attribution line that the session provides.

9. **Create or update, then report.**

   ```bash
   gh pr create --base <base> --title "<title>" --body-file <file>
   gh pr edit <number> --title "<title>" --body-file <file>
   ```

   Add `--draft` to `gh pr create` only when the user said draft. Report the PR URL, the base, the title, draft or ready, and every change left uncommitted. Review, approval, and merge stay with the user.
