# Epic

The reader decides whether to fund the work and what is out of scope.

## Shape

One paragraph: the problem, the result when the epic is complete, and the boundary (what is out). Then links to the design. The child issues are the task list, so the epic has no task list.

A batch index is not a task list, and it can go before the design links. It has one JQL link for each batch label of the children. The `think:to-jira-epic` skill writes it.

## Example

```markdown
The sizing table and `config.yaml` hold the same values in two places, and they drift between releases. This epic gives the sizing data one source that each release compiles into both files. Changes to how the sizer uses the data are out of scope. Design: DSN-0001.
```

## Checklist

- The paragraph has the problem, the result, and the boundary.
- The body has no task list.
