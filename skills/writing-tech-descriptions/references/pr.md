# PR body

The reader is the reviewer. The reviewer needs the change, the reason, and the proof.

## Source

- `git log --format='%s%n%b' origin/<base>..HEAD` and `git diff --stat origin/<base>...HEAD`. Include commits that are not pushed yet.
- Describe the net change against the base, as the reviewer sees it.

## Shape

Use the first row that fits:

| The change | Shape |
| --- | --- |
| One commit that does one thing | One to three sentences that say what changed and why. No headings. |
| A fix for a bug or a failed build | `## Problem`, `## Change`, `## Verify`. |
| Anything larger | One or two sentences that say what changed and why. Then the examples. Then, only if the reviewer needs a map, one line for each new file or component, in backticks. Then `## Testing`: what ran, the result, and what was not tested, as short bullets. |

Add these when they apply:

- `## After merge`, when a person must act after the merge (run Terraform, cherry-pick, update another PR).
- A stacked PR starts with `Part <n> of <m> for <KEY>. Stacked on #<number>.`
- The body ends with the attribution line that the session provides.

## Example

```markdown
The `deploy` command now checks `--regions` before it calls the cloud API. Before, a blank value deployed to every region.

| `--regions` | Result |
| --- | --- |
| blank | `--regions is blank. ... List each region.` |
| `mars-1` | `region(s) not found: mars-1. Valid regions: ...` |
| `eu-west-1, EU-WEST-1` | Deploys to `eu-west-1`, once. |
```

## Checklist

- The first sentence says what changed.
- The examples show each change in behaviour.
- Each path in the body is in the diff or on the base branch.
- The body ends with the attribution line.
