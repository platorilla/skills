# Task

The reader must know what "done" is.

## Shape

1. `Summary`: one or two sentences, what and why.
2. `Acceptance criteria`: a list. Each line is a check that a person can run or see.

## Example

```markdown
Summary: The release job fails when the sizing source and `config.yaml` differ, so drift cannot reach a release.

Acceptance criteria:
- The release job has a stage that compares the two files.
- A difference fails the build and prints the keys that differ.
- The stage passes on the current `main`.
```

Weak criterion: "Investigate the drift." It has no result that a person can check.

## Checklist

- The summary says why the work is necessary.
- Each criterion is a result, not an activity.
