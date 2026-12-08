---
name: cos-draft
description: Write a Slack or Outlook message for the user and save it as a native draft that the user sends. Use when the user asks to draft, reply, write to, or follow up with a person.
argument-hint: "<recipient> <purpose>"
---

# Drafts

This skill writes a message, gets the approval of the user, and saves it as a native draft in Slack or Outlook. The user sends the draft. Each draft gets a row in the dated Doc "YYYY-MM-DD Drafts".

## Steps

1. **Load the rules.** Read `../cos-capture/references/COMMON.md` from the base directory of this skill. Load the Config Doc as it says.

   Done when you have Setting `User` and `User time zone`.

2. **Get the request.** Get these items from the words of the user. Ask for each item that is missing.
   - The recipient: a person, a group, or a channel.
   - The channel: a Slack direct message, a Slack channel, a Slack thread, a new email, or a reply to an email.
   - The purpose: what the recipient must know or do after they read it.

   Done when you have the recipient, the channel, and the purpose.

3. **Find the IDs.**
   - Slack person: find the user ID with `slack_search_users`. The user ID is the `channel_id` of a direct message.
   - Slack channel: find the channel ID with `slack_search_channels`.
   - Slack thread: find the parent message and its `ts`.
   - Email reply: find the message ID with `outlook_email_search`.
   - New email: find the address with Microsoft 365 `search_people`.

   If two or more matches are possible, ask which one. Done when you have each ID that the draft tool needs.

4. **Read the context.** Read the thread or the email that the message replies to. Read the facts that the purpose needs from the Commitments Doc, the wiki, or the live tools.

   Done when each fact in the message has a source.

5. **Write the text.** Use "Writing style" in `COMMON.md`. Keep the purpose in the first sentence. Apply "Private items and personal data" in `COMMON.md`.

   Done when the text is complete and each fact has a source.

6. **Get the approval.** Show the text to the user. Show the recipient, the channel, and the style: "your voice" or "not in your voice yet". Ask: approve, change, or cancel.
   - If the user asks for a change, do the change and ask again.
   - If the user cancels, go to step 9.

   Done when the user approved the text, or cancelled.

7. **Make the native draft.**

   | Channel | Tool | Arguments |
   | --- | --- | --- |
   | Slack direct message or channel | `slack_send_message_draft` | `channel_id`, `message` |
   | Slack thread | `slack_send_message_draft` | `channel_id`, `message`, `thread_ts` |
   | New email | `outlook_create_draft` | `to`, `subject`, `body` as HTML, `bodyType` `html` |
   | Reply to an email | `outlook_create_reply_draft` | `messageId`, `body` as HTML, `bodyType` `html` |

   Done when the tool returned a link. If the tool returns an error, give the text and the error to the user.

8. **Record the draft.** Find or create the dated Doc "YYYY-MM-DD Drafts" as `COMMON.md` says. It has one table with the columns: Time, Channel, Recipient, Purpose, Link, Style, Status. Add one row. Status is `drafted`.

   Done when the Doc has the row.

9. **Report** as `COMMON.md` says. Tell the user to open the link and send the draft.
