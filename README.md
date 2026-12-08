# Gino's Agent Skills

My collection of agent skills for software engineering. These are combined from:
- [Skills for Real Engineers](https://github.com/mattpocock/skills) by Matt Pocock
- [Writings Skills](https://github.com/surendranb/writing-skills) by Surendran B
- [Visual Explainer](https://github.com/nicobailon/visual-explainer) by Nico Bailon

Why? Because some agent harnesses like Claude do not allow for plugin skills to be disabled.

## How to use?

Run `./install.sh` and use them in your AI agent harndess.

## Layout

- `vendor/<plugin>/<skill>`: upstream skills, unchanged.
- `vendor-overrides/<plugin>/<skill>`: my modified copies of upstream skills. They replace the vendor skill with the same name.
- `skills/<skill>`: skills that I wrote.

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
- `writing-tech-descriptions`: writes the title and body of a pull request, an issue (bug, task, epic), or a support ticket, including a reply to a customer.
- `ship-upstream`: commits a fork Checkout's changes in a separate upstream Checkout with the upstream git identity, pushes them, and syncs the fork. User-invoked only.
- `cos-brief`: writes today's daily brief as a dated private Doc from the calendar, commitments, meetings, chat, mail, and tickets. User-invoked only.
- `cos-capture`: saves a quick note, a new commitment, or a finished commitment to the private chief-of-staff Docs.
- `cos-debrief`: debriefs one meeting from its Granola notes and transcript, and saves the new commitments. User-invoked only.
- `cos-draft`: writes a Slack or Outlook message and saves it as a native draft that the user sends.
- `cos-interview`: interviews the user one question at a time about open questions and saves each answer to the private Capture Doc. User-invoked only.
- `cos-memo`: writes a dated private Doc proposal memo that asks for one decision, with options, a recommendation, and a source for each fact. User-invoked only.
- `cos-prep`: prepares for one meeting with the attendees, changes since the last meeting, open commitments, and questions to ask. User-invoked only.
- `cos-status`: writes the weekly status as a dated private Doc and saves it as a Slack draft to the status reader. User-invoked only.
- `cos-sync`: moves the new rows of the private Capture Doc to the wiki inbox or the private People Doc, at the desk. User-invoked only.
