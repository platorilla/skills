---
name: my-writing-style
description: Write in the user's own voice from a stored style profile, and train the profile with samples, calibration, or feedback. Use only when the user asks for their style ("in my style"), or asks to seed or calibrate it.
argument-hint: "[seed | calibrate | <text to write>]"
---

# My writing style

The **profile** is the record of the user's voice: samples, patterns, and exclusions. This skill reads the profile, writes text in that voice, and trains the profile. The profile is never part of the skill folder, because a plugin update replaces that folder.

## Steps

1. **Find the store.** Use the first store in the chain whose test passes. If a tool is deferred, load it with ToolSearch first.

   | Store | Test | Location |
   | --- | --- | --- |
   | Doc | The claude-artifacts `list_artifacts` tool and the Claude Docs `read` tool are in the session. | The private Doc with the exact title "My writing style". |
   | File | You can read files in the user's home folder. | The path in `$MY_WRITING_STYLE_PROFILE`, else `~/.config/my-writing-style/style-profile.md`. |
   | None | No test above passes. | The profile cannot be read or saved on this surface. |

   Done when you have one store.

2. **Read the profile.**
   - Doc: call `list_artifacts` with the query `My writing style`. Keep the entry whose title matches exactly. If two match, use the newest and tell the user about the other. Call the Claude Docs `read` tool with `ref` `{"object":"project","id":"<slug>"}`, then read the body that `files[0].content.id` names, with `engine` `prose` and `payload` `{"kind":"view"}`.
   - File: read the file.

   The profile is **empty** when the store has no profile, or when the profile has no samples and no patterns.

   Done when you have the profile text, or you know that the profile is empty.

3. **Pick the branch.**
   - The user said `seed`, or gave samples: go to "Seed".
   - The user said `calibrate`: go to "Calibrate".
   - The user gave feedback on text that this skill wrote: go to "Feedback".
   - Else: go to "Write".

## Write

1. If the profile is empty, write the text with no style. Start the reply with this line: "No profile found, no style will be applied." After the text, offer to seed or calibrate the profile, and name the store from step 1. If the store is None, say that this surface cannot save a profile.
2. Else, apply each part of the profile: sentence structure and length, formatting, tone, vocabulary, and each exclusion.
3. If the type of text (for example a personal email) is not in the samples, use the nearest patterns. After the text, name the gap and ask for a sample of that type.

Done when the text is written and each exclusion of the profile is absent from it.

## Seed

1. Ask for 3 to 5 samples of different types, such as a Slack reply, a PR description, an email, or a doc. Skip this if the user already gave samples.
2. Add each sample word for word under "Source samples", with its type.
3. Find the patterns across the samples. Write them under the headings of "Observed patterns".
4. Save the profile. See "Save".

Done when each sample is saved and each heading of "Observed patterns" has at least one pattern or the text `none seen`.

## Calibrate

1. Write 3 short test pieces of different types: a Slack reply, a PR description, and an email. Use the profile if it is not empty. Ask the user for a topic, or use a topic from the conversation.
2. Ask the user to mark what is wrong in each piece: a word, a line, or the whole shape.
3. Change each mark into one specific rule: a pattern, or an exclusion under "What this writer does not do". Example: the mark "never open with a greeting" becomes the exclusion "Opens with a greeting."
4. Save the profile. See "Save". Show the rules that you added.
5. Ask if the user wants another round.

Done when each mark is a rule in the saved profile, and the user ends the rounds.

## Feedback

1. Change the feedback into one specific rule under the matching heading, or under "Open questions" if it is not clear. "Too formal" alone is not specific. Name what is formal, for example "No 'Furthermore'. Use 'Also'."
2. Save the profile. See "Save".
3. Write the text again with the changed profile.

Done when the rule is saved and the text is written again.

## Save

- Add to the profile. Change a rule only when the user's words replace it.
- Doc: before the first Docs write in a session, call the Claude Docs `guide` tool with the items `topic.index` and `topic.editing`. If the Doc does not exist, create it with the Claude Docs `batch` tool, with the title "My writing style" and the shape below. Save each edit directly. Give the link of the Doc.
- File: make the folder if it does not exist, then write the file.
- None: give the profile text in the reply, so that the user can save it.

The shape of a new profile:

```markdown
# My writing style

## Source samples

### <type>
> <verbatim text>

## Observed patterns

### Sentence structure
### Formatting
### Tone
### Vocabulary
### What this writer does not do

## Open questions
```
