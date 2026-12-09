---
name: task-graph
description: Add dependencies, a model and effort for each task, batches, a run order, and a mermaid diagram to a task list. Use when a handoff lists next tasks, or when the user asks which tasks depend on others, which can run in parallel or in one session, or which model or effort fits a task.
argument-hint: "[path of a handoff file]"
---

# Task graph

A task graph tells the reader the order of the work and the model for each part. It is a DAG: each edge goes from a task to a task that needs its result.

## Terms

- **Task**: one numbered item of the input. Its number is its node ID.
- **Batch**: tasks with the same model that one session does in a row. The session uses the highest effort of the tasks in the batch.
- **Wave**: the batches that can start when all earlier waves are complete. The batches in one wave run in parallel.

## Inputs

| Input | Dependencies come from | Output goes to |
| --- | --- | --- |
| A handoff file: the path argument, or the file that the `dev:handoff` skill writes | The `Depends on:` lines, if the file has them | The file |
| `to-tickets` output: local ticket files or tracker issues | The "Blocked by" field | The reply. The ticket files and the issues stay as they are. |
| A plan in the conversation | The plan, if it gives them | The reply |

## Steps

1. **List the tasks.** For each task, write its number, the files that it touches, and its dependencies.
   - Keep each dependency that the input gives. If one looks missing or wrong, add it to one `Check:` line. Do not change it.
   - If the input gives no dependencies, find them. Task B depends on task A when B needs a result of A: a file, a commit, or a decision.
   - In a handoff, the delete task depends on all other tasks.

   Done when each task has a list of files and a list of dependencies. A list can be empty.

2. **Pick the model and the effort** for each task with the rubrics below. Write one reason in one line. The delete task of a handoff gets no model and no effort.

3. **Count the tasks.** Do not count the delete task of a handoff. If the count is 2 or fewer, go to step 5. Write `None.` where the diagram and the run order go.

4. **Make the batches and the waves.**
   - Put tasks in one batch only when they have the same model.
   - A task can depend only on an earlier task in its own batch, or on a task in an earlier wave.
   - Put two batches in one wave only when neither depends on the other and the files that they touch do not overlap.
   - Name the batches `B1`, `B2`, and so on, in run order. The delete task of a handoff is in no batch.

   Done when each task, except the delete task, is in one batch, and each batch is in one wave.

5. **Write the output** in the format below, to the place that the inputs table gives. In a handoff file, replace the three fields of each task and all of `## Task graph`.

6. **Check the output.** Each line must be true. Fix each line that is false, then check again.
   - Each `Depends on:` entry has one edge in the diagram, and each edge has one entry. The edges to the delete task are an exception: they come from each task that has no dependent task.
   - All tasks in a batch have the same model.
   - Two batches in one wave touch different files.
   - The task numbers in the run order are the same as in the task list.

## Model rubric

Use the aliases below. Do not use full model IDs, because they go out of date.

| Model | Tasks |
| --- | --- |
| `haiku` | Mechanical edits, renames, test runs, commits. |
| `sonnet` | Implementation that has a clear spec and a clear "Done when" check. |
| `opus` | Hard work that is well defined: a change across modules, a fix for a bug with a known cause. |
| `fable` | Open-ended design, debugging after an attempt failed, a large change with unclear scope. |

`fable` is not always available. For each `fable` task, also give an `opus` fallback at one effort level higher. `max` stays `max`.

## Effort rubric

The levels in order are `low`, `medium`, `high`, `xhigh`, `max`.

| Effort | Tasks |
| --- | --- |
| `low` | One mechanical change. |
| `medium` | The default. |
| `high` | Several files, or several rules to keep at the same time. |
| `xhigh`, `max` | Design work with an unclear answer, or a task that failed one time. |

## Output format

Each task gets three lines below it. A handoff task keeps its `Files:` and `Done when:` text.

```markdown
3. <task>. Files: `<path:line>`. Done when: <check>.
   - Depends on: 1, 2.
   - Model: `fable`. Fallback: `opus`. Reason: <one line>.
   - Effort: `high`. Fallback: `xhigh`.
```

Write `Depends on: none.` for a task with no dependency. Write the fallbacks only for a `fable` task. The delete task gets only `Depends on: all other tasks.`

The diagram and the run order follow the task list. In a handoff file, they go under `## Task graph`.

````markdown
```mermaid
flowchart TD
  subgraph B1["B1: sonnet, medium"]
    T1["1. Add the parser"] --> T2["2. Connect the CLI"]
  end
  subgraph B2["B2: haiku, low"]
    T3["3. Update the README"]
  end
  subgraph B3["B3: opus, high"]
    T4["4. Migrate the callers"]
  end
  T2 --> T4
  T3 --> T4
  T4 --> T5["5. Delete the handoff file"]
```

Run order:

- Wave 1: B1 (tasks 1, 2) and B2 (task 3), in parallel.
- Wave 2: B3 (task 4).

Check: task 3 can also need task 1, because the README describes the parser. The input does not say.
````

- Put each label in double quotes. Keep each label to the task number and five words or fewer.
- Write the `Check:` line only when step 1 found a problem.
