---
name: jenkins-failure
description: Find why a Jenkins build failed and report the failing stage, the cause, and the log evidence. Use when the user gives a Jenkins build URL or asks why a pipeline, PR check, or Jenkins job failed.
argument-hint: "<Jenkins build URL>"
---

# Jenkins failure

## Preflight

Do each check below before the work starts. Do a check that has a condition only when its condition is true. If a check fails, stop before the work starts. Give the user the check, its error text, and its fix. `/gino-skills:check` shows the state of each skill on this surface.

| Check | Pass when | Fix |
| --- | --- | --- |
| mcp-jenkins | A `mcp__mcp-jenkins__*` tool is in the session, loaded or deferred. | Run the skill in Claude Code with the `mcp-jenkins` MCP server. |

Read the build with the `mcp-jenkins` tools (`mcp__mcp-jenkins__*`). If they are deferred, load them with ToolSearch first. The target is the **stopping error**: the one error that ended the build. Other error lines are noise before it or fallout after it.

## Steps

1. **Locate the build.** Turn the URL into `jobFullName` and `buildNumber`.

   | URL | `jobFullName` | `buildNumber` |
   | --- | --- | --- |
   | `.../job/delivery/job/ptk/job/release/job/main/5/` | `delivery/ptk/release/main` | 5 |
   | `.../job/delivery/job/archangel/job/staging-image/job/release%252Fv0.5.1/` | `delivery/archangel/staging-image/release%2Fv0.5.1` | omit (last build) |
   | `.../blue/organizations/jenkins/delivery%2Fptk%2Frelease/detail/main/4/pipeline/` | `delivery/ptk/release/main` | 4 |

   - Classic URL: drop every `job/` segment. A final integer is the build number. Write `%252F` as `%2F`.
   - Blue Ocean URL: the part after `jenkins/` is the job folder with `%2F` for `/`. The part after `detail/` is the branch, then the build number.
   - No URL: `gh pr checks <number>` prints the Jenkins URL of a PR. The first lines of a `Jenkinsfile` in these repos often hold the job URL in a comment.

   Call `getBuild`. Done when it returns a `result`. If `building` is true, or the result is `SUCCESS`, report that and stop.

2. **Read the end of the log.** Call `getBuildLog` with only the job and build (it returns the last 100 lines). The lines after `[Pipeline] End of Pipeline` name what stopped the build: an `ERROR:` line, or `script returned exit code <n>`.

3. **Find the failing stage.** Call `searchBuildLog` twice, each with `maxMatches: 50`:
   - pattern `[Pipeline] { (` lists each stage start with its line number.
   - pattern `skipped due to earlier failure` lists the stages that did not run.

   A skipped stage prints its own start line and then the "skipped" line. The failing stage is the stage that started just before the first skipped stage started. If no stage was skipped, it is the last stage that started before `Declarative: Post Actions`.

4. **Find the stopping error.** Call `searchBuildLog` with `useRegex: true`, `ignoreCase: true`, `contextLines: 3`, `maxMatches: 50`, and pattern:

   ```text
   error|failed|exception|exit code|denied|unauthorized|timed out|not found|killed
   ```

   Two places hold it:
   - Inside the failing stage: the first match that the build did not recover from. Read more of the stage with `getBuildLog` (`skip` and `limit`) when the context is too short.
   - After `[Pipeline] End of Pipeline` (from step 2): when the pipeline calls `error(...)`, the stage shows only `[Pipeline] error`, and Jenkins prints the message as `ERROR: <message>` at the end of the log.

   Quote both in the evidence when both exist. Matches in other stages are noise or fallout.

   Known noise: `error: no such object: <image>` at the start of a build. Jenkins inspects the agent image before it pulls it.

5. **Tests.** Call `getTestResults`. When it returns failing tests, record each test and its `age`: age 1 means the test first failed in this build; a higher age means it failed before this build. A job without a test report answers "no results were found"; that is not a test failure, so continue.

6. **Classify,** with evidence:
   - `change`: the error is in code or tests that the commits of this build changed. Check with `getBuildChangeSets` or the PR diff.
   - `flaky`: `getFlakyFailures` lists the test, or the same commit passed in another build.
   - `infra`: agent, network, registry, credential, disk, or timeout outside the code of the repo.
   - `pipeline`: the `Jenkinsfile`, a build parameter, or the job configuration. This class also applies when a commit of this build changed the `Jenkinsfile` and the error is in the pipeline itself.

   If the evidence fits two classes, name both and the check that decides between them.

7. **Report** in this form, then stop:

   ```text
   Build: <jobFullName> #<number> <result>
   Stage: <failing stage>
   Cause: <one sentence>
   Evidence:
     <log line number>: <quoted log line>      (8 lines at most)
   Class: change | flaky | infra | pipeline
   Next: <one action>
   Not verified: <each statement above that you inferred, or "nothing">
   ```

## After the report

- Fix the cause only when the user asked for a fix. Fix the stopping error, and say which build will confirm the fix.
- `rebuildBuild`, `replayBuild`, and `triggerBuild` write to Jenkins. Propose them under `Next`. Run them only when the user tells you to.
