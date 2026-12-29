# Moving claude.ai projects to another account

Claude Tandem moves **local** projects between profiles and Macs. A project made on claude.ai, or in the Claude app on your phone, is different: it lives on Anthropic's servers under one account, and Claude shows it on every Mac signed in to that account. Tandem lists these projects (the cloud band in Projects) but doesn't move them.

This page shows how to copy them to another account yourself, with Claude in Chrome doing the clicking while you watch.

- [Why Tandem doesn't do it](#why-tandem-doesnt-do-it)
- [What comes across](#what-comes-across)
- [Before you start](#before-you-start)
- [The move, step by step](#the-move-step-by-step)
- [A prompt to start with](#a-prompt-to-start-with)
- [Checking the result](#checking-the-result)
- [Afterwards](#afterwards)

---

## Why Tandem doesn't do it

claude.ai has no public API for projects. The only ways for a program to move them would be to drive claude.ai with your sign-in cookies or call its private endpoints, and Anthropic's terms don't allow either: the Consumer Terms forbid reaching the service by "automated or non-human means" except through an API key, and they forbid reverse engineering it.

Claude in Chrome is Anthropic's own browser extension. It works in your Chrome, in tabs you can see, signed in as you, and it stops for you whenever it needs a sign-in or a decision. That makes it the right tool here, and it keeps you in charge of each account.

## What comes across

claude.ai can't transfer a project between accounts, so the move is a copy: read everything in the old account, recreate it in the new one.

| In the old project | In the new project |
|---|---|
| Name, description | Copied exactly |
| Instructions | Copied exactly |
| Uploaded files (text, Markdown, code) | Uploaded again, same names |
| Google Drive docs and other synced sources | Linked again, if the new account's connector can reach them |
| Chats | **Become files.** Each chat is saved as a Markdown transcript ("Chat - title.md") and added to the project's files. Claude can read them, but you can't continue them as chats. |
| Project memory | **Becomes a file** ("Project memory (from …).md"). The new project's own memory starts empty and builds up again. |
| A linked folder on your Mac | **Not copied.** Link the folder again from the Claude desktop app signed in to the new account. |
| Artifacts made in chats | Only as they appear in the transcript |
| Sharing with other people | Not copied. Share the new project again if you need to. |

Images and PDFs you uploaded can't be read back as text through the page. Keep your own copies and upload them again.

## Before you start

- **Know whose data it becomes.** Moving a personal project into a Team or Enterprise organization puts it under that organization's admins, retention and data policies. Moving work out of an organization may not be yours to do. Check first.
- **Keep the originals until you've checked the copies.** Archive the old projects at the end, don't delete them. Archived projects can be restored.
- **Sign in to one account at a time.** Chrome shows one claude.ai account at a time. You sign out and in yourself; Claude in Chrome never handles your password.
- **Pick a folder for the copies,** for example `~/claude-move/`, one folder per project. It's your backup if anything goes wrong, and it's what gets uploaded.
- **Expect it to take a while.** Reading long chats is the slow part: the page loads a long chat in pieces, so it has to be scrolled from the top to get every message. Allow a few minutes per project.

## The move, step by step

1. **Sign in to the old account** on claude.ai in Chrome.
2. **Read each project** into its own folder:
   - `description.txt` and `instructions.txt`;
   - every uploaded file, using the file viewer's Copy button, under `files/`;
   - every chat as a transcript, under `chats/`. Check each one starts with the first message and has every message;
   - the project memory (the Memory panel), as `memory.md`;
   - a note of any synced source (its name and link) and any linked folder.
3. **Check the copies:** file sizes close to what claude.ai lists (text in Korean, Japanese and other scripts takes more bytes on disk than claude.ai shows), and no two files the same.
4. **Sign out, and sign in to the new account.**
5. **Create each project** with the same name and description, turn off anything you don't want (such as Project coordinator), and upload the files, chat transcripts and memory file.
6. **Add the instructions,** then **link synced sources again** (Files → Add → Drive).
7. **If a project with the same name is already there,** decide whether to merge into it or keep both. When merging, don't overwrite its instructions: add only what's new.
8. **Check every project** (see below).
9. **Sign back in to the old account and archive the originals.**

## A prompt to start with

Open Claude in Chrome on claude.ai, signed in to the old account, and give it something like:

> Copy my claude.ai projects to another account. First, in this account, read these projects: *[names]*. For each one, save its description, instructions, uploaded files, every chat as a full Markdown transcript, and its project memory to `~/claude-move/<project>/`. Check each transcript has every message. Don't change or delete anything in this account. Tell me when you're done and I'll sign in to the other account.

When it's done, sign in to the new account and continue:

> I'm now signed in to the new account. Create each project with the same name, description and instructions, and upload its files, chat transcripts and memory file. If a project with the same name already exists, ask me before merging. Then check every project against the saved copies.

And at the end, back in the old account:

> Archive the projects we copied. Use Archive, not Delete, and check each confirmation names the right project.

## Checking the result

For every new project, from a fresh page load:

- the name and description match;
- the instructions are saved (the panel shows **Edit**, not **Add**);
- the file count is what you uploaded, plus any synced source;
- a chat in the new project can answer a question that only the old chats or files could answer.

## Afterwards

- Keep `~/claude-move/` until you've used the new projects for a while, then delete it.
- If the new projects were pinned in the sidebar along the way, unpin any you don't want there.
- Tandem picks up the new projects on its next refresh: they show under the new profile in Projects.
