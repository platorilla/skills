# Gino's Agent Skills

My collection of agent skills for software engineering, packaged as the `gino-skills` plugin marketplace for Claude chat, Cowork, and Claude Code. The skills combine:

- [Skills for Real Engineers](https://github.com/mattpocock/skills) by Matt Pocock
- [Writings Skills](https://github.com/surendranb/writing-skills) by Surendran B
- [Visual Explainer](https://github.com/nicobailon/visual-explainer) by Nico Bailon, for `install.sh` only. In Claude, install its own plugin.

The skills are split into plugins so that you can switch each group on and off. No Claude surface can switch off one skill of a plugin.

## Plugins

| Plugin | Surfaces | Skills |
| --- | --- | --- |
| `write` | All | asd-ste100, google-dev-docs, writing-for-agents, writing-tech-descriptions, my-writing-style |
| `think` | All. Skills that write files need a folder. | ask-matt, grilling, grill-me, grill-with-docs, teach, wait-what, to-questionnaire, to-spec, to-tickets, task-graph, wayfinder, research, prototype, domain-modeling, codebase-design |
| `dev` | Claude Code | code-review, tdd, implement, diagnosing-bugs, resolving-merge-conflicts, improve-codebase-architecture, setup-matt-pocock-skills, triage, handoff, load-handoff, ship-upstream, wizard |
| `gino-skills` | All | check |

A fork can add skills and plugins in `plugins.local.json`. See "Forks".

Each skill that needs a capability, such as a repo, `gh`, a folder, or an MCP server, starts with a "Preflight" section. The skill stops and names the fix when a check fails. Run `/gino-skills:check` to see the state of each skill on the current surface.

Skill names have the plugin prefix, for example `/dev:tdd` and `/think:grill-me`.

## Install

Chat and Cowork: open Customize > Plugins, add the marketplace `ginolatorilla/skills`, then install the plugins that you want.

Claude Code:

```sh
claude plugin marketplace add ginolatorilla/skills
claude plugin install gino-skills@gino-skills
claude plugin install write@gino-skills
claude plugin install think@gino-skills
claude plugin install dev@gino-skills
```

Claude Code does not auto-update plugins from a marketplace that Anthropic does not own. Turn it on: run `/plugin`, open the Marketplaces tab, select `gino-skills`, and turn on auto-update. In chat and Cowork, turn on "Sync automatically" for the marketplace.

After the install, run `/gino-skills:check` on each surface.

If you used `install.sh` before, remove its symlinks from `~/.claude/skills/`. Otherwise each skill loads twice, and `/gino-skills:check` reports it as a duplicate.

To switch a group off, disable its plugin: in Claude Code with `/plugin`, and in chat and Cowork in Customize > Plugins.

## my-writing-style

The style profile is not in this repo. The skill keeps it in the first store that is available:

1. The private Claude Doc "My writing style", when the Claude Docs tools are connected.
2. The file in `$MY_WRITING_STYLE_PROFILE`, else `~/.config/my-writing-style/style-profile.md`.

Train it with `seed` (samples), `calibrate` (test pieces that you correct), or feedback on its text.

## Layout

- `vendor/<source>/<skill>`: upstream skills, unchanged.
- `vendor-overrides/<source>/<skill>`: my changed copies of upstream skills. They replace the vendor skill with the same name.
- `skills/<skill>`: skills that I wrote.
- `plugins.json`: the plugins, their skills, and the checks of each skill.
- `plugins.local.json`: optional, for a fork. See "Forks".
- `plugins/` and `.claude-plugin/marketplace.json`: generated. Do not edit them.
- `tools/build_plugins.py`: writes the generated files.
- `install.sh`: symlinks the skills for other agent harnesses. It does not install for Claude.

## Change a skill

1. Edit the source in `skills/`, `vendor-overrides/`, or `vendor/`. To add a skill or a check, edit `plugins.json`, or `plugins.local.json` in a fork.
2. Run `tools/build_plugins.py`.
3. Commit the sources and the generated files together. CI runs `tools/build_plugins.py --check` and fails if they differ.

The build picks the source of a skill in this order: `skills/`, then `vendor-overrides/`, then `vendor/`. It puts the plugin prefix on calls to other skills, and inserts the "Preflight" section from `plugins.json`.

## Forks

A fork installs its own marketplace and adds its own skills in `plugins.local.json`. The build merges it into `plugins.json`:

- `marketplace`: replaces the keys of `plugins.json`, for example `owner` and `repository`.
- `checks`: adds checks.
- `plugins`: adds skills to a plugin of `plugins.json`, or adds a new plugin.

The generated files of a fork and of this repo differ. When a merge from this repo conflicts only in `plugins/` or `.claude-plugin/marketplace.json`, run `tools/build_plugins.py` and commit the result. To send fork changes here, send the sources only, and run the build here.

## Skills changed

Stored in `vendor-overrides/`.

- `writing-skills/asd-ste100`
- `writing-skills/google-dev-docs`
- `mattpocock-skills/code-review`
- `mattpocock-skills/grilling`
- `mattpocock-skills/handoff`

## Skills added

Stored in `skills/`.

- `load-handoff`: loads the handoff file that `handoff` wrote for the current branch.
- `task-graph`: adds dependencies, a model and effort for each task, batches, a run order, and a mermaid diagram to a task list. `handoff` uses it for its next tasks.
- `to-jira-epic`: creates or reconciles the child issues of a Jira epic from a design doc, a handoff, or a plan, with batch labels, Blocks links, and rank.
- `writing-tech-descriptions`: writes the title and body of a pull request, an issue (bug, task, epic), or a support ticket, including a reply to a customer.
- `ship-upstream`: commits a fork Checkout's changes in a separate upstream Checkout with the upstream git identity, pushes them, and syncs the fork. User-invoked only.
- `my-writing-style`: writes in my voice from a profile, and trains the profile.
