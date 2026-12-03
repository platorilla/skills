# Bug

The reader must reproduce the bug without a question back to you.

## Shape

1. One sentence: what fails, where, and the effect.
2. `## Steps to reproduce`: a numbered list. Each step has its command or its UI action.
3. `## Expected`: what should happen.
4. `## Actual`: what happens, with the exact error text or output in code font.
5. `## Environment`: only the fields that change the result (version, commit, platform, configuration).
6. `## Notes`, only when you know a cause or a workaround.

## Example

````markdown
The release job fails at the `package` stage when `sizing.yaml` and `config.yaml` have different memory values, so no release can publish.

## Steps to reproduce

1. On `main`, set `platform.memory: 8Gi` in `sizing.yaml` and keep `16Gi` in `config.yaml`.
2. Run `make release-dry-run`.

## Expected

The job stops at a check that names the keys that differ.

## Actual

The job fails at `package` with:

```text
Error: chart values invalid: resources.limits.memory: ...
```

## Environment

- Commit: `a1b2c3d`
- Helm 3.15.2
````

## Checklist

- A person who follows the steps sees the actual result.
- The actual result has the exact error text.
- Each environment field changes the result.
