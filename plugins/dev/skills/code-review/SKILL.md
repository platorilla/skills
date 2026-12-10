---
name: code-review
description: "Review the changes since a fixed point (commit, branch, tag, or PR base) along two axes: Standards (does the code follow this repo's documented standards?) and Spec (does the code do what the ticket or spec asked for?). Use when the user wants to review a branch, a PR, work-in-progress changes, or asks to \"review since X\"."
argument-hint: "[PR number | fixed point] [spec path or ticket key]"
---

# Two-axis code review

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| repo | `git rev-parse --show-toplevel` succeeds in the working directory. | Run the skill in Claude Code or a Code tab session, in the repo. |
| gh, only when the target is a PR | `gh auth status` succeeds. | Install the GitHub CLI and run `gh auth login`. |

Review the diff between a **fixed point** and `HEAD` on two axes. Each axis runs in its own subagent, so one axis does not colour the other.

- **Standards:** does the code follow the documented standards of this repo?
- **Spec:** does the code do what the ticket or spec asked for?

The output is a list of numbered **findings**. A finding is a claim with a location and evidence. It is not a fix.

## Steps

1. **Target and fixed point.**
   - A PR number or URL: read the PR, then review it in a worktree, as the CLAUDE.md Defaults say. The fixed point is `origin/<baseRefName>`.

     ```bash
     gh pr view <number> --json number,title,body,baseRefName,headRefName,headRefOid
     git fetch origin <baseRefName>
     git fetch origin pull/<number>/head
     git worktree add --detach <scratch dir>/review-<number> <headRefOid>
     ```

   - A ref from the user (SHA, branch, tag, `HEAD~5`): that ref is the fixed point. Review in the current checkout.
   - Nothing: use the base of the PR of the current branch. If the branch has no PR, use the default branch. Name the fixed point in the report.

   The diff command is `git diff <fixed point>...HEAD` (three dots: the comparison is against the merge base). The commit list is `git log --oneline <fixed point>..HEAD`. To include uncommitted work, use `git diff $(git merge-base <fixed point> HEAD)`. Leave lock files, generated files, and vendored code out with pathspecs.

   Done when `git rev-parse <fixed point>` resolves and the diff command prints changes. A bad ref or an empty diff stops the review here.

2. **Spec source.** The first source that exists wins:
   1. A path or a ticket key from the user.
   2. A ticket key in the branch name, the PR title, or a commit subject. Read a Jira key with the Atlassian MCP tools. Read `#123` with `gh issue view 123`.
   3. A spec or design file that the ticket or the PR body names, or one under `docs/` or `specs/` that matches the branch.
   4. The PR body, as the statement of intent from the author. Label the axis `Spec (PR body only)`.

   If none exists, ask the user one time. If the user has no spec, skip the Spec axis and say so in the report.

3. **Standards sources.** List each file that says how code is written here: `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, `CODING_STANDARDS.md`, and the files they point to. Note which rules a linter, a formatter, or CI enforces: the reviewers skip those.

   Then map each changed file to its smell packs with the table in "Smell packs" at the end of this file. When a standards file points to a repo smell file, apply that file to the map and to the packs. Read the text of each pack that the map uses.

   Done when each changed file has its list of packs. The list can be empty.

4. **Start both reviewers in parallel.** Follow the model set for reviewer subagents. A reviewer sees only its brief, so each brief contains:
   - The directory to work in, the diff command, and the commit list.
   - Its sources: the standards files, the map of files to packs, and the full text of each pack in the map after the repo smell file changes it. For the Spec reviewer: the spec text or path.
   - The "Rules of evidence" below, in full.
   - Its task:
     - **Standards:** report each place where the diff breaks a documented standard, with the file and the rule, as `hard`. Report each smell from the packs of a file, by name, as `judgement`. Report only the smells in those packs. A documented standard of the repo overrides a pack smell.
     - **Spec:** report three things, and quote the spec line for each:
       - a requirement that is missing or partial
       - a behaviour in the diff that the spec did not ask for
       - a requirement that the diff implements incorrectly

5. **Check each finding.** A finding from a reviewer is a claim. Open its `path:line`. Keep the finding when that line shows what the claim says and the evidence is real. Drop it when the line does not. When both reviewers report the same line and the same claim, keep it one time, under Spec.

   Done when you have opened the line of each finding that you keep.

6. **Report** in the form below.

7. **Triage the judgement findings.** Skip this step when the report has no `judgement` finding. Show one `judgement` finding at a time, in number order: its number, `path:line`, claim, evidence, and the lines of code that it is about. Then wait for the user to say include or drop. When the user asks about the finding, answer, then ask again. `hard` findings stay in without triage.

   Done when each `judgement` finding has an include or a drop from the user. Then show the **kept set**: each `hard` finding and each included `judgement` finding, by number.

8. **Post.** When the target is a PR, give the kept set, with the `hard` or `judgement` mark of each finding, to the `dev:inline-comments` skill. That skill shows the drafts and posts only after the user approves them. When the target is not a PR, stop after step 7.

   When the review ends, remove the worktree: `git worktree remove <scratch dir>/review-<number>`.

## Rules of evidence

Give this block to each reviewer.

```text
- Report only what the diff changed. Code that the diff did not touch is in scope only when the change makes it wrong.
- Each finding has one location: path:line in the new version of the file. For a removed line, give the line in the base version and add "(removed)".
- Each finding has evidence: the rule and where it is written, the spec line in quotation marks, or the input that fails. No evidence, no finding.
- Each finding is one sentence that says what is wrong and what happens because of it.
- Mark each finding hard or judgement. hard: a documented rule or a spec line decides it. judgement: a reasonable reviewer can disagree.
- Give no fix and no rewrite.
- Skip what a linter, a formatter, or CI enforces. Skip praise and personal style.
- Zero findings is a valid result. Say what you checked.
- Output one line for each finding: path:line | hard or judgement | claim | Evidence: ...
```

## Report

```text
Review: <PR or branch>, <fixed point>..<short head SHA>, <n> commits, <n> files
Spec source: <key, path, "PR body only", or "none: Spec axis skipped">

## Standards
1. `path:line` [hard] <claim>. Evidence: <file and rule>.
2. `path:line` [judgement] Possible <smell>: <claim>. Evidence: <what the hunk shows>.

## Spec
3. `path:line` [hard] <claim>. Evidence: "<spec line>".

Summary: Standards <n> hard, <n> judgement. Spec <n> hard, <n> judgement. Dropped <n> after the check.
Worst in Standards: <number>. Worst in Spec: <number>.
```

- Numbers run through both axes and do not restart. Within an axis, `hard` comes first. A number keeps its finding for the rest of the conversation, because the user refers to findings by number.
- The two axes stay in two sections. Name the worst finding in each axis. Do not rank one axis against the other.
- With zero findings, write `No findings.` under the heading and say what the reviewer checked.

## What a finding is

| | Example | Why |
| --- | --- | --- |
| Weak | `pkg/server/server.go`: error handling could be improved. | No line, no evidence, and it points at a fix. |
| Strong, Standards | `pkg/server/server.go:88` [hard] `compile` drops the error from `os.WriteFile`, so a failed write reports success. Evidence: `AGENTS.md`, "Return every error to the caller". | A line, a consequence, a written rule. |
| Strong, Spec | `cmd/cli/main.go:41` [hard] `--strict` defaults to false, so drift passes the build unless the caller sets the flag. Evidence: JIRA-1234, "Drift fails the build by default". | The spec line and the behaviour that differs. |
| Judgement | `pkg/server/server.go:120` [judgement] Possible Data Clumps: `cpu`, `memory`, and `disk` travel together through four signatures. Evidence: lines 120, 141, 163, 190. | A smell is a label on a heuristic, never a violation. |

Some claims have no line, for example a file that the spec requires and the diff does not contain. Put each such claim in the summary as one sentence.

## After the report

- **Fix** only when the user asks, and only the findings that the user names ("fix findings 1, 3, and 4"). Each number keeps its meaning.
- **Explain a fix** when the user asks how to fix a finding. Until then, the report contains no fix.

## Smell baseline

A fixed set of code smells from Fowler, _Refactoring_, chapter 3. Each one is a `judgement` finding, written as "Possible <name>".

- **Mysterious Name:** a function, variable, or type whose name does not say what it does or holds.
- **Duplicated Code:** the same logic appears in more than one hunk or file of the change.
- **Feature Envy:** a method that uses the data of another object more than its own.
- **Data Clumps:** the same few fields or parameters travel together.
- **Primitive Obsession:** a primitive or a string stands in for a domain concept.
- **Repeated Switches:** the same `switch` or `if` cascade on the same type appears in several places.
- **Shotgun Surgery:** one logical change needs edits in many files.
- **Divergent Change:** one file changes for several unrelated reasons.
- **Speculative Generality:** an abstraction, a parameter, or a hook for a need that the spec does not have.
- **Message Chains:** a long `a.b().c().d()` walk that the caller depends on.
- **Middle Man:** a class or function that only delegates.
- **Refused Bequest:** a subclass that ignores or overrides most of what it inherits.

## Smell packs

A pack is a closed list of smells for one kind of file. The smell baseline above is the `code` pack. A changed file gets the pack of each row that matches it, so a file can get more than one pack. Paths are relative to the repo root.

| Pack | Matches | Text |
| --- | --- | --- |
| `code` | A source file that no other row matches, except YAML, JSON, and markdown. Also `src/**/*.groovy` when `vars/` exists at the repo root. | "Smell baseline" above |
| `hcl-iac` | `*.tf`, `*.tofu`, `*.tfvars` | [`references/smells-hcl-iac.md`](references/smells-hcl-iac.md) |
| `opentofu` | `*.tf` and `*.tofu`, when the diff has a `*.tofu` file or the repo smell file sets `tool: opentofu` | [`references/smells-opentofu.md`](references/smells-opentofu.md) |
| `terragrunt` | `terragrunt.hcl`, `root.hcl`, `terragrunt.stack.hcl` | [`references/smells-terragrunt.md`](references/smells-terragrunt.md) |
| `helm` | `Chart.yaml`, and `values*.yaml` and `templates/**` in a directory that has a `Chart.yaml` | [`references/smells-helm.md`](references/smells-helm.md) |
| `k8s-manifest` | `templates/*.yaml` of a chart. `*.yaml` and `*.yml` under `k8s/`, `manifests/`, or `deploy/`. `kustomization.yaml` and the files it lists. A YAML file that has top-level `apiVersion:` and `kind:` keys. | [`references/smells-k8s-manifest.md`](references/smells-k8s-manifest.md) |
| `jenkins` | `Jenkinsfile`, `Jenkinsfile.*`, `*.Jenkinsfile`. `vars/**/*.groovy` and `src/**/*.groovy` when `vars/` exists at the repo root. | [`references/smells-jenkins.md`](references/smells-jenkins.md) |
| `prose` | `*.md` under `docs/`, `adr/`, `decisions/`, or `architecture/` at any depth, and `CONTEXT.md`. Never `README.md`, `CHANGELOG.md`, `AGENTS.md`, `CLAUDE.md`, or `SKILL.md`. | [`references/smells-prose.md`](references/smells-prose.md) |

A changed YAML file has top-level `apiVersion:` and `kind:` keys when `grep -q '^apiVersion:' <file>` and `grep -q '^kind:' <file>` both succeed.

### Repo smell file

A repo can change the packs with a smell file, for example `REVIEW-SMELLS.md`. A standards file, such as `AGENTS.md`, points to it. The file is markdown. Each heading below is optional. Apply them in this order:

1. `## Packs`: one line for each change to the Matches column. `<pack>: <globs>` replaces the globs of that pack. `tool: opentofu` gives the `opentofu` pack to each `*.tf` file.
2. `## Replace <pack>`: the smells under this heading replace all the smells of that pack.
3. `## Disable`: one line for each smell to remove, as `<pack>: <smell name>`.
4. `## Add <pack>`: smells to add to that pack, in the same `**Name:** definition` form as the packs. To add a new pack, also give its globs under `## Packs`.
