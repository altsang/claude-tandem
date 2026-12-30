# Handoffs — moving a project between accounts and Macs

A **handoff** moves a Claude project from one place you work to another — to the account in your other profile, or to your other Mac — with its files, its definition, what Claude learned on it, and a brief of where you were. Every side has a name: `Madoka`, `Madoka@work`, `Ji-su`.

- [Why it exists](#why-it-exists)
- [When you need one](#when-you-need-one)
- [How a handoff works](#how-a-handoff-works)
- [Set up](#set-up) — [the shared drive](#1-the-shared-drive) · [the skill](#2-the-handoff-skill) · [each project](#3-each-project)
- [With the app](#with-the-app) — notifications, no terminal
- [The daily loop](#the-daily-loop) — in a terminal
- [What is where](#what-is-where)
- [Between accounts on one Mac](#between-accounts-on-one-mac)
- [Memory](#memory)
- [Locking a Mac out](#locking-a-mac-out---hold)
- [Proving it arrived](#proving-it-arrived)
- [How long it takes](#how-long-it-takes)
- [The folder link](#the-folder-link)

---

## Why it exists

Claude sessions are tied to the computer they run on. A **host-loop** session in a local project is the everyday kind: it reads your folder directly, with no grants and no setup. It runs on this Mac, and everything that makes it useful stays here:

- **the conversation:** `local_<uuid>.json` under `local-agent-mode-sessions/`, never synced;
- **the project:** its definition and folder link, written into this Mac's `spaces.json` for one account;
- **what Claude learned:** the project's memory, kept per Mac and per account.

The files can sit on iCloud Drive and sync. Everything else stays put. Open the same folder on your laptop, or in your second account when the first runs low, and Claude starts from nothing. It doesn't know the project, what was decided, or what comes next. Worse, the files may have arrived *dataless*: listed, but empty until something forces the download. And with two Macs able to edit, nothing says which copy is current.

Claude Tandem was built to overcome that, so that moving a Claude project between Madoka and Ji-su, or between accounts, is as reliable as staying put. A handoff carries what doesn't travel by itself:

| Doesn't travel by itself | A handoff carries it as |
|---|---|
| The chat | a **brief** written by the session itself (`/handoff`), pasted into the next one. The chat can't move, so what mattered in it does. |
| The project's definition and folder link | an export, written into the receiving Mac's or account's Claude |
| What Claude learned | a **memory snapshot**, merged into whatever the receiver already knows |
| Real bytes on the other side | an upload checked file by file before `send` returns, and an **md5 check** of every file before `receive` claims it |
| Knowing who works on it now | an append-only **ownership record**, so two places never edit it at once |

If your work already runs as Claude **remote** sessions, their chat syncs on its own to every Mac signed into the same account ([finding 17](findings.md#17-there-are-two-session-stores--and-only-one-of-them-syncs)). Even then, a handoff is how a project moves to a *different* account, and how you know the files arrived whole.

## When you need one

What crosses on its own depends on the kind of Claude session:

```mermaid
flowchart TB
    Q["Continue somewhere else"] --> R
    Q --> H
    R["Remote session<br/>chat on every Mac of this account ✅"] -->|"folders granted per session"| RF["reaches the shared folder,<br/>one session at a time ⚠️"]
    H["Host-loop session in a local project<br/>reads its folder with no setup ✅"] -->|"machine-bound in spaces.json"| HF["chat, project and memory<br/>stay on this Mac ❌"]
```

| Thing | Crosses by itself? |
|---|---|
| Files in a shared-drive folder | ✅ the drive syncs them, but they can arrive *dataless*: listed, with no content |
| Cloud projects, and **remote** sessions' chats | ✅ server-side, on every Mac signed into **that account** |
| Custom skills | ✅ by account |
| A **local** project (`Local` badge): its definition and folder link | ❌ written into one Mac's `spaces.json` |
| A local project's **host-loop** chats | ❌ never; the handoff document carries what matters |
| A project's memory | ❌ kept per Mac, per account |
| Anything at all, to a *different account* | ❌ accounts share nothing |

A handoff carries every ❌. It's measured, too: a remote session (Quicken Reconciliation) was visible on both Macs, while a host-loop one (an MS Korea strategy chat) never left its Mac ([finding 17](findings.md)).

---

## How a handoff works

Two steps per side. One happens in Claude, because only the session knows what you were doing. The other happens in a terminal, because only a terminal can prove the transfer.

```mermaid
sequenceDiagram
    autonumber
    participant A as Madoka (holder)
    participant D as Shared drive
    participant B as Ji-su
    A->>A: /handoff writes HANDOFF_topic.md
    A->>A: materialize · md5 manifest · memory snapshot
    A->>D: project definition + files + ownership event
    A-->>A: poll isUploaded until every file is up (~25s)
    D->>B: receive waits for the event addressed to this side
    B->>B: md5-verify each file · merge memory · write spaces.json
    B->>D: claim — the only real proof of delivery (~2m)
    D-->>A: claim becomes visible on the sender (~90s later)
    B->>B: ⌘V the document into Claude
```

**Why the split.** A Claude session is sandboxed to its project folder. It can't run `fileproviderctl`, see the shared `_handoff/` tree, or use any CLI, so it can never verify that a transfer completed. The terminal can never write the document, because the context lives in the session. Each side does only what the other can't, and each mechanism has exactly one implementation.

---

## Set up

On **both** Macs, install Tandem first:

```bash
brew install altsang/tap/claude-tandem
tandem menubar        # builds and opens the app; needs the Command Line Tools
```

Then, in the app's **Settings** (⌘,) › General, turn on **Open at Login**, and allow notifications when macOS asks. The app is what tells the other Mac a handoff is coming, and it publishes this Mac's card for the **Macs** page. A Mac without the app (a server, say) can run `tandem watch --install` instead.

To update later, run `brew upgrade claude-tandem && tandem menubar` on **each** Mac. The **Macs** page shows each Mac's Tandem version and flags an older one.

### 1. The shared drive

```bash
tandem deploy       # puts the engine in the shared tree; on the second Mac the drive delivers it
tandem check        # ✓ shared tree present — if ✗, the drive hasn't synced yet: fix that first
```

Everything hinges on one folder **both Macs can see**. iCloud Drive is the default and needs no configuration:

```
~/Library/Mobile Documents/com~apple~CloudDocs/Claude/
    Projects/PROJECT/     the project's files: the folder the project reads
    _handoff/             engine, exported project definitions
```

Both Macs must use the **same** Apple ID. `tandem check` prints the account each one uses.

**Another drive.** Anything that's mounted and signed in on *both* Macs works. Check on each:

```bash
ls -d ~/Library/Mobile\ Documents/com~apple~CloudDocs ~/Library/CloudStorage/* 2>/dev/null
```

On the Macs this was built on, Dropbox was installed on both and looked like a fine choice. But it wasn't signed in on the laptop, so it would have failed silently at the worst moment. For Google Drive the path contains your email, so point each Mac at it:

```bash
tandem use-root "~/Library/CloudStorage/GoogleDrive-you@gmail.com/My Drive/Claude"
```

Use the same Google account on both Macs, and set Drive to **mirror** files rather than stream them (Settings › My Drive syncing options). Roots don't have to match between Macs; the folder link is per Mac.

### 2. The `/handoff` skill

`tandem skill` shows the file in Finder, wherever Tandem is installed. Add it in Claude › **Settings › Skills › Add**. Skills sync by account, so add it once **per account** you'll hand work from, not once per Mac.

It writes `HANDOFF_<topic>.md` into the project folder, plus a small *send intent* saying where it's going, and stops. The transfer belongs to Tandem: the app offers to send it, or you run `tandem send`. `skills/pickup/SKILL.md` is in the repo but deliberately not installed: `receive` already claims the project and puts the document on your clipboard.

### 3. Each project

Move the project's folder into the shared tree, once, on the Mac that has it, with Claude quit. In the app, dragging a project that's only on this Mac to another place does this first, quitting and reopening Claude for you; right-click › **Share Without Moving** shares it and stops there:

```bash
tandem migrate "Quicken Reconciliation"
```

`migrate` reads the project's folder from Claude's own list, so the folder's name doesn't matter (it's often not the project's name). It copies the folder into the shared tree as `Projects/<project name>`, md5-verifies every file, and switches the project to the copy, keeping its other folders. A folder Claude made under `~/Documents/Claude/Projects` is then set aside as `.FOLDER.pre-icloud-<time>`, never deleted; a folder you attached from elsewhere stays where it is. A project with no folder gets an empty one in the shared tree. Then the first move to the other side, with no document yet:

```bash
tandem send "Quicken Reconciliation" --to Ji-su --no-doc   # on Madoka
tandem receive "Quicken Reconciliation"                    # on Ji-su, with Claude quit
```

`receive` writes the other Mac's project definition **and** its folder link, so there's no folder picker. Relaunch Claude and the project is there.

---

## With the app

With Claude Tandem running on both sides (Open at Login on), a handoff is clicks:

| Where | What happens |
|---|---|
| Claude, where you are | `/handoff` writes the brief, plus a small *send intent* saying where it goes (`.handoff/intents/`) |
| This Mac, within a minute | a notification: **Send P to Ji-su?** Send… shows the brief and its age, the note, and whether Ji-su is awake. Send runs `tandem send` with its steps shown |
| The other side, at drive speed (2–3 min) | a notification: **P arrived from Madoka — Receive.** Receiving verifies every file and claims it, even with Claude open |
| Then | **Open in Claude** puts the brief on the clipboard and opens the project itself in that profile's Claude (`tandem open P`, from 1.6.0). Start a task there and ⌘V. If Claude doesn't take the link, Tandem brings that Claude forward and a notification says where the project is: under **Projects** in Claude's sidebar |

**Claude open on the receiving side?** It no longer stops the receive. Defining the project, merging memory and lifting a `--hold` all write `spaces.json`, which a running Claude overwrites. So they wait, shown as *almost done*, and finish by themselves when that profile's Claude quits. **Quit Claude and Finish** does it now. In a terminal that's `tandem receive P --defer`, then `tandem settle`.

**Moving from the Projects page.** The window's **Projects** page is a grid: a row per project, a column per place (each profile on each Mac). Drag a project's mark to another place to move it there. From a place on this Mac that opens the send sheet; a project only on this Mac is shared first. Right-click › **Move To** does the same without dragging. Projects made on claude.ai and never on a Mac are listed under **On claude.ai**, as one band with a cloud across that profile's Mac columns: it's one project, and Claude shows it on every Mac signed in to the account. Tandem can't move it, since its files and chats stay with the account ([finding 35](findings.md#35-a-project-made-on-claudeai-cant-be-moved-to-another-account--tandem-wont-use-claudes-sign-in) says why). To copy one to another account, use Claude in Chrome: [Moving claude.ai projects](moving-claude-ai-projects.md), linked from the legend and from the project's inspector.

<p align="center">
  <img src="../assets/projects-demo.svg" alt="The Projects page: a row per project, a column per profile on each Mac, a claude.ai project drawn as one band across its profile's columns, and the legend. Adobe Stock Plan is selected; the inspector shows an old copy on Madoka, the project on its way to Ji-su, the note sent with it, and its history" width="880"/>
</p>

**Asking for a project.** On the Mac that doesn't hold it, drag the project's mark from the other Mac to a place on this one, or use the menu bar's Handoffs › **Ask for a Project** (`tandem ask P`). The holder gets **Ji-su asks for P** with *Copy /handoff*. Only the session that did the work can write the brief.

**Changing your mind.** Until the other side receives it, a project you sent can be taken back: right-click it in Projects and choose **Take Back** (`tandem take-back P`). Your side holds it again and the arrival disappears from the other side's inbox. Once it has been received, the other side may be working in it, so Take Back is gone and you ask for it instead.

**Automatic.** In Settings, a Mac can **receive automatically** when a handoff arrives, and **send automatically** when `/handoff` names a profile or Mac Tandem knows. Both default to asking.

**No app, or a Mac you script?** `tandem watch` is the same background half, headless. It notices handoffs, follows the same settings (`tandem config`), and reports events as text, JSON lines, notifications or a hook. `tandem watch --install` runs it at login. Every button in the app is a command; the full mapping is in [the reference](reference.md#automation).

Nothing new goes into `.handoff/events/`. Intents, requests and the Macs' cards live beside it, where older Tandem versions never look, so a Mac that hasn't updated still sends and receives as before. It just isn't notified. The design is in [design-handoffs-v2.md](design-handoffs-v2.md).

---

## What is where

```bash
tandem where
```

`tandem where`, and the window's **Inbox**, **Projects** and **Macs** pages, merge two sources:

- every shared project's ownership log
- a small card each Mac's Tandem publishes to the shared drive every five minutes: its profiles, their accounts, the projects each defines, its Tandem version and its iCloud state

It shows:

- **every Mac**, and when it was last seen. "Ji-su, seen 3 min ago" answers *will this arrive soon?* before you send.
- **every profile** on each Mac, with its account and what it holds.
- **every shared project**: held, or on its way, and by whom.
- **what's pending**: briefs ready to send, requests, receives still settling.
- **what isn't shared yet**: projects defined on only one side, which a handoff can't reach until `tandem migrate` (in the app, dragging one shares it first).

A Mac that appears in the ownership log but publishes no card is listed too, as *no card*. Its Tandem is older or not running.

---

## The daily loop

| Where | Step | What it guarantees |
|---|---|---|
| Claude, where you are | `/handoff` | `HANDOFF_<topic>.md` in the project folder: task, prerequisites, background, status, gotchas |
| Terminal, same Mac | `tandem send "P" --to Ji-su --note "…" --wait` | Materializes the folder and writes an md5 manifest. Exports the definition, snapshots memory, and records the ownership event. Then blocks until every file reports `isUploaded`, and with `--wait` until the other side claims it |
| Terminal, the other side | `tandem receive "P"` | Waits for the event addressed to *this* side and **md5-verifies every file**. Defines the project if new here, merges memory, claims it. Copies the document to the clipboard |
| Claude, the other side | **⌘V** | the brief, in front of the session that has to act on it |

`send` won't ship a project without a `HANDOFF*.md` (`--no-doc` overrides), and warns if the newest one predates the last handoff. It leaves out the lock files Office (`~$name`) and LibreOffice (`.~lock.name#`) put beside an open document, since iCloud never uploads them (from 1.6.1). `receive` won't claim a project that wasn't handed to it. Once it's handed over, don't edit the project where you left it; `tandem status` shows who holds what.

**Worked on before anyone ran `receive`?** Then `receive` refuses: the files no longer match the manifest from the send, so it can't prove they're the ones that were sent. Nothing is lost. On the Mac that did the work, either send it on with a fresh manifest (`tandem send P --to …`), or, if it should stay there, record that with `tandem pickup P`, a plain claim with no file check ([finding 22](findings.md#22-a-handoff-nobody-received-sits-open-for-months--and-then-the-manifest-no-longer-fits)).

---

## Between accounts on one Mac

Each profile is its own side, so this is the same loop:

```bash
tandem send "P" --to Madoka@work               # from the default account
tandem --profile work receive "P"              # as `work` — only `work`'s app needs closing
```

The files are already on this Mac, so the drive only has to round-trip the small ownership event. Run `/handoff` before the account hits its usage limit: at the limit, the session can't write the document. More in the [profiles guide](profiles.md#moving-work-to-another-account).

**Another account means another claude.ai project.** Claude links each local project to a project on claude.ai in the account that made it, and a few minutes after it first sees a local project it may move it to claude.ai on its own; Open in Claude then opens that claude.ai project. A link from another account would keep the project out of the receiving Claude's **Projects** list, so `receive` leaves it behind (*from another account: Claude makes it a project in this one when it opens*), and the receiving Claude creates its own within a minute of opening. Between profiles on the same account the link is kept. A profile that has never had a project gets its projects list started by the first receive.

---

## Memory

Claude keeps per-project memory, a folder of small notes plus a `MEMORY.md` index, separately on each Mac and for each account. `send` snapshots the sender's, md5-manifested and upload-verified with everything else. `receive` **merges** it in:

- memories the receiver lacks are added and indexed
- identical ones are skipped
- the receiver's own memories are kept as they were
- a **clash** (the same file, different content on each side) keeps the receiver's version and parks the sender's beside it as `name.from-<Mac>.md`, unindexed, for you to settle

Everything is backed up first, as `memory.bak-<time>`. Merging rather than replacing matters because both sides learn while they hold a project. After Adobe Stock Plan went to Ji-su and back, Madoka's 11 memories had the method and Ji-su's 1 had the newest status; replacing would have lost that line ([finding 12c](findings.md)).

```bash
tandem memory-install "P" --merge     # what receive runs
tandem memory-install "P" --force     # replace this side's memory with the snapshot instead
```

If Claude is open when you receive, memory waits; quit Claude and run the `--merge` line.

---

## Locking a Mac out (`--hold`)

The ownership log records who holds a project. It can't stop you editing the copy that stays behind. `--hold` can:

```bash
tandem send "P" --to Ji-su --note "…" --hold
```

| What it writes, on this Mac | Effect |
|---|---|
| A notice in the project's instructions | It lands in every session's system prompt here: *"CHECKED OUT TO Ji-su … refuse and say the project is checked out"* |
| The folder link, emptied | a session that ignores the notice still can't read a byte |

Both are reversed by `receive` when the project comes back, or by `tandem release "P"` by hand. Both edit `spaces.json`, so Claude must be quit. If it's open, `send` finishes the transfer and prints the `tandem hold` line to run afterwards. The notice never travels to the other side: its markers are stripped on export.

It doesn't cover anything outside Claude, such as Finder, Excel or Quicken. Nothing in iCloud offers a lock, and locking the files would stop the drive writing the other Mac's changes back.

---

## Proving it arrived

```bash
tandem where        # every Mac, profile and project; what's on its way and what's waiting
tandem status       # who holds what, and the last note
tandem log "P"      # the project's ownership history
tandem check        # shared root, account, drive sync state, broken folder links
tandem conflicts    # iCloud conflict copies — must report nothing
```

The same digest on both Macs means the same bytes:

```bash
cd "$(tandem path 'P')" && find . -type f ! -name .DS_Store ! -path './.handoff/*' \
  -exec md5 -q {} \; -print | paste - - | sort | md5
```

---

## How long it takes

It is not synchronous. Measured between these two Macs over iCloud:

| Leg | Measured |
|---|---|
| `send` → every file `isUploaded` | **25 s** (5 files, 21.6 KB) · 12 s (28 uploads incl. a memory snapshot) · 56 s for 10 MB · ~110 s for 25 MB |
| `send` → receiver has verified and claimed | **2 min 12 s** · 2 min 46 s for 10 MB |
| that claim showing up back on the sender | ~90 s more |

Upload scales with size. Delivery to an idle Mac takes about 2–3 minutes almost whatever the size, because the delay is the drive noticing, not the bytes moving.

- **Uploaded isn't delivered.** `send` proves the bytes left this Mac; only the claim proves they landed. `--wait` waits for it.
- **A stalled receiver looks like a slow one.** If the receiving Mac's iCloud Drive has stopped pulling (seen after a reboot), nothing arrives however long you wait. `receive` and `check` say so; opening **Finder › iCloud Drive** restarts it ([finding 18](findings.md)).

---

## The folder link

A local project's folder link is one field: `folders[].path` in that Mac's `spaces.json`. There's no token, bookmark or consent record anywhere else. A project linked by Tandem is byte-for-byte the same as one linked in the app, and Claude reads it without the folder picker ever opening.

- **Claude must be quit while it's written.** A running app rewrites `spaces.json` from memory and silently discards the change, so Tandem refuses to write it while the relevant profile's Claude is open.
- **Never link a symlink.** Claude registers a symlinked folder as connected, then fails *every* read inside it with *"is not inside a folder connected to Cowork on this device."* Tandem always links the shared path itself, and `tandem check` flags any project that isn't.
- **Picking a folder by hand?** `tandem path "P"` prints the path and copies it to the clipboard. In the app use Add folder › **⌘⇧G** › paste. Finder hides `~/Library` and shows `Mobile Documents/com~apple~CloudDocs` as "iCloud Drive", so you can't browse there.
