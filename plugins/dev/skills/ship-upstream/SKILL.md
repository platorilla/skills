---
name: ship-upstream
description: Commit a fork Checkout's changes in a separate upstream Checkout with the upstream identity, push them, then sync the fork.
argument-hint: "[<path to upstream Checkout>]"
disable-model-invocation: true
---

# Ship upstream

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| repo | `git rev-parse --show-toplevel` succeeds in the working directory. | Run the skill in Claude Code or a Code tab session, in the repo. |
| gh | `gh auth status` succeeds. | Install the GitHub CLI and run `gh auth login`. |

Terms:

- **Fork Checkout**: the current working tree. It is a clone of a GitHub fork. Its git identity (for example, a work identity from an `includeIf` rule in `~/.gitconfig`) must not appear on upstream commits.
- **Upstream Checkout**: a separate clone of the fork's parent repo. Its git identity is the correct one for upstream.
- **Local-only commits**: commits in the Fork Checkout that stay there. They never go upstream or to `origin`. Find them with `git log origin/<branch>..HEAD`.
- **Fork-only commits**: commits on the fork's `origin/<branch>` that upstream does not have. They stay on the fork and never go upstream.
- **Generated paths**: files that a build command writes from other files. The README or `AGENTS.md` of the repo names them and the build command. Example: `plugins/` and `.claude-plugin/marketplace.json`, written by `tools/build_plugins.py`.
- **Fork-only paths**: files that the README names as for a fork only. Example: `plugins.local.json`. They never go upstream.

The Fork Checkout holds uncommitted edits until Step 4.

## Step 1: Resolve the setup

Run these in the Fork Checkout:

```bash
gh repo view --json nameWithOwner,parent,defaultBranchRef
git config user.email
```

1. `nameWithOwner` is the **fork**. `parent` is the **upstream**. If `parent` is null, stop and report: this Checkout is not a fork.
2. `defaultBranchRef.name` is the **branch**. Use it in place of `<branch>` below.
3. Find the Upstream Checkout. Use the argument if the user gave one. If not, look for a clone at the same path pattern as this Checkout, with the fork owner replaced by the upstream owner (for example, `~/github.com/<upstream-owner>/<repo>`). Confirm with `git -C <upstream> remote get-url origin` that `origin` points to the upstream repo. If you cannot find it, ask the user for the path.
4. Run `git log --oneline origin/<branch>..HEAD`. Record the output as the local-only commits.

Done when: you know the fork, the upstream, the branch, the Upstream Checkout path, and the list of local-only commits.

## Step 2: Edit

Edit files in the Fork Checkout with the user. Run `git commit` here only for a local-only commit, and only when the user asks. Go to Step 3 when the user says the work is done.

Done when: `git status` in the Fork Checkout lists every change that must ship, and the user confirms it.

## Step 3: Commit and push upstream

1. In the Upstream Checkout, confirm that `git status` is clean and that the current branch is `<branch>`. Run `git pull --ff-only`. If one of these fails, stop and report.
2. Compare `git config user.email` in the two Checkouts. If they are the same, stop and report. Show the upstream email to the user and continue only when they confirm it.
3. Transfer the changes. Keep the paths the same.

   ```bash
   git -C <fork-checkout> diff --binary HEAD | git -C <upstream-checkout> apply
   git -C <fork-checkout> ls-files --others --exclude-standard
   ```

   Copy each untracked file that the second command lists with `cp`. Record every transferred path for Step 4.

   Do not transfer generated paths or fork-only paths. Exclude them from both commands, for example `git diff --binary HEAD -- . ':!plugins'`. After the transfer, run the build command in the Upstream Checkout. Its output goes into the same commit as the sources.

   If `git apply` fails, or the changes touch a path that the Upstream Checkout does not have, stop and ask the user which changes go upstream. Transfer only those: `git diff --binary HEAD -- <path> ...`. The other changes stay in the Fork Checkout.
4. Read the commit rules of the upstream repo (`AGENTS.md`, `CONTRIBUTING.md`) and follow them. Search the staged diff for content that must not be public: private names, secrets, and absolute home paths. If you find some, stop and ask the user.
5. Commit in the Upstream Checkout. Put unrelated changes in separate commits.
6. Push: `git push origin <branch>` in the Upstream Checkout.

Done when: `git status -sb` in the Upstream Checkout shows `<branch>...origin/<branch>` with no ahead count, and `git log -1 --format='%an <%ae>'` shows the upstream identity.

## Step 4: Sync the fork

Run these in the Fork Checkout.

1. Run `git fetch origin`. Run `git restore` on only the tracked paths that Step 3 transferred, and delete the untracked files that Step 3 copied. Their content is now upstream. Restore or delete the generated paths in the same way: step 6 builds them again. Changes that remain did not go upstream: put them aside with `git stash push --include-untracked`.
2. Find the fork-only commits. `<upstream-url>` is the output of `git -C <upstream-checkout> remote get-url origin`.

   ```bash
   git fetch <upstream-url> <branch>
   git log --oneline FETCH_HEAD..origin/<branch>
   ```

3. Sync the fork on GitHub:
   - No fork-only commits: run `gh repo sync <fork> --branch <branch>`, then `git fetch origin`.
   - Fork-only commits: merge upstream into the fork, and keep the fork-only commits. A `gh repo sync --force` deletes them on GitHub.

     ```bash
     git switch --detach origin/<branch>
     git merge --no-edit -m "Merge <upstream> <branch>" FETCH_HEAD
     git push origin HEAD:<branch>
     git switch <branch>
     ```

     If each conflicting path is a generated path, run the build command, `git add` the generated paths, and run `git commit --no-edit`. Else, if the merge has a conflict, stop and ask the user.
4. Run `git pull --rebase`. This replays the local-only commits on top of the synced `<branch>`. If a conflict occurs, stop and ask the user. Keep the local-only commits in the Fork Checkout only: push nothing more from it.
5. If step 1 put changes aside, run `git stash pop`.
6. If the repo has a build command, run it. If the generated paths or the fork-only paths now differ from `origin/<branch>`, commit them as a fork-only commit with the identity of the Fork Checkout, and push to `origin`. Ask the user before the push.

Done when: `git status -sb` in the Fork Checkout is ahead of `origin/<branch>` by exactly the number of local-only commits and not behind, and lists only the changes from step 1 that are not in the step 6 commit. `git log origin/<branch>..HEAD` lists only the local-only commits.
