<div align="center">

<img src="assets/logo.svg" alt="Claude Tandem: two Clawds riding a tandem bicycle, hopping out of step as they pedal" width="260"/>

# Claude Tandem

### Run every Claude account you have — side by side, on every Mac you have — and hand work between them without losing the thread.

<p>
  <img src="https://img.shields.io/badge/platform-macOS-000000?style=for-the-badge&logo=apple&logoColor=white" />
  <img src="https://img.shields.io/badge/bash%20%C2%B7%20python3%20%C2%B7%20swift-CLI%20%2B%20app-4EAA25?style=for-the-badge" />
  <img src="https://img.shields.io/badge/Claude.app-never%20modified-D9733F?style=for-the-badge" />
  <a href="docs/findings.md"><img src="https://img.shields.io/badge/every%20claim-measured-FFC83D?style=for-the-badge" /></a>
</p>

| You want to… | Claude alone | With Claude Tandem |
|---|---|---|
| Use a second Claude account while the first is open | ❌ one account signed in at a time | ✅ both apps, both Claude Codes, at once |
| Tell two open accounts apart | ❌ identical windows, identical Dock icons | ✅ names, badges, a badged Dock icon, a menu-bar switcher and a window |
| Keep working when one account hits its limit | ❌ start over on the other account¹ | ✅ hand the project across with its files, memory and a brief, automatically |
| Pick up on your other Mac | ❌ files sync, but the session stays on the Mac it ran on: its chat, its project and its memory¹ | ✅ fully automatic: one click per side, or one command, with every byte verified. No export files to carry, no import dialogs |
| Know what's where | ❌ nothing says which Mac or account has a project | ✅ every project, every Mac and account, in one view — `tandem where` |

</div>

<sub>¹ Claude has since added its own **Import from another computer**, but it is listed for third-party deployments (Claude through Amazon Bedrock and similar company setups), needs an admin to allow it, and is a manual copy: you export, carry the file to the other Mac and import it there. Nothing then says which copy is current. Tandem's handoff needs none of those steps.</sub>

> **Disclaimer.** The "Claude alone" column describes Claude Desktop 18.19841.1 on personal Pro and Max accounts, checked on 2026-12-03 against the app and [Anthropic's release notes](https://support.claude.com/en/articles/12138966-release-notes). Anthropic ships often, and any of it can change. Check the release notes before relying on a gap listed here. Tandem also works by reading and writing Claude's own data folders (its project list, memory and session files). Anthropic doesn't document them as an interface for other tools, so a Claude update can change them without notice. After every Claude update, Tandem checks that what it relies on is still there before it writes anything: no profile opens and no handoff is received until those checks pass. If they fail, it stops and tells you to run `tandem doctor`. Keep backups of work that matters.

---

## Contents

- [Quick start](#quick-start)
- [Several Claude accounts on one Mac](#several-claude-accounts-on-one-mac)
- [Telling them apart](#telling-them-apart)
- [Moving work between accounts and Macs](#moving-work-between-accounts-and-macs) — [why handoffs exist](#why-handoffs-exist), [what Tandem can't move](#what-tandem-cant-move-projects-made-on-claudeai)
- [The app](#the-app)
- [Install](#install)
- [Documentation](#documentation)

---

## Quick start

**A second account on this Mac** — no shared drive, nothing else to set up:

```bash
brew install altsang/tap/claude-tandem

tandem profile create work        # a profile: its own logins, sharing your skills and settings
tandem profile desktop work       # a second Claude app opens — sign in from a private browser window
tandem profile code work          # Claude Code as that account — sign in once
tandem menubar                    # the app: every account, your handoffs, your Macs
```

**Your other Mac** — once per machine:

```bash
tandem deploy                                          # both Macs; uses iCloud Drive by default
tandem menubar                                         # both Macs; then Settings › Open at Login
```

From then on `/handoff` in a Claude session is the only thing you type: Tandem on this Mac asks to send it, and Tandem on the other one tells you it arrived. In a terminal or a script it's one command per side:

```bash
tandem send "My Project" --to Ji-su --wait             # the Mac you're leaving
tandem receive "My Project"                            # the Mac you're arriving at, then ⌘V
```

Examples use the two Macs this was built and measured on — `Madoka` (desktop) and `Ji-su` (laptop) — and a second account named `work`.

---

## Several Claude accounts on one Mac

The Claude app and Claude Code each hold **one** signed-in account. If you have two subscriptions — personal and work, or a second plan for headroom — one sits idle while you use the other.

A **profile** is a second identity for both, kept in its own folders. Claude.app is never copied into or modified; every profile runs the real, signed app, side by side.

<p align="center">
  <img src="assets/profiles-demo.svg" alt="A Mac with Claude open as a personal account. In the terminal, tandem profile create work and tandem profile desktop work; a second Claude window opens, signs in, and shows a company account; the Dock gains a second Claude icon wearing a W badge; tandem profile list shows both accounts open" width="880"/>
  <br/><sub>Two accounts, two windows, side by side — the second one wearing its badge in the Dock.</sub>
</p>

| | Per profile | Shared across profiles |
|---|---|---|
| Desktop sign-in, Claude projects, project memory | ✅ own | |
| Claude Code sign-in and usage | ✅ own — separate Keychain logins, confirmed with two real accounts | |
| Skills, `settings.json`, `CLAUDE.md`, plugins, agents, commands | | ✅ one copy, so a change applies everywhere |
| Claude Code sessions | ✅ own — `tandem profile sync` copies them across so `--resume` works on either | |

```bash
tandem profile list
PROFILE          CODE (terminal)                    DESKTOP                            OPEN
default          you@personal.com (max)             account c9390ef8                   yes
work             you@company.com (team)             account d37cdc9d                   yes
```

Used an account in your regular Claude before giving it a profile? Its sessions aren't lost: the app offers to bring them in when you sign in, and the menu bar keeps a **Bring In Earlier Sessions** item until you decide (`tandem profile adopt`).

Day to day you mostly won't type these: open accounts from their Dock launchers or the menu bar, and run `claude @work` in a terminal (a small zsh hook; `tandem profile code work` does the same anywhere).

**→ [The profiles guide](docs/profiles.md)** — creating and signing in, renaming, what happens when Claude updates, and how it works underneath.

---

## Telling them apart

Every profile runs the same Claude.app, so out of the box two open accounts look identical. Tandem gives each one a name and a face:

| | How |
|---|---|
| **A name** | on the profile's page in the app, or `tandem profile rename work Junipera` — used everywhere you type or see it; its folders and logins never move |
| **A badge** | one or two letters in any script, an emoji, or an image: `--badge W` · `--badge 지` · `--badge 💼` · `--badge-image logo.png` |
| **A Dock launcher** | `tandem profile app work` — Claude's current icon, wearing the badge. Pin this one from `~/Applications`, not the running app: a pinned running icon opens your default account ([why](docs/troubleshooting.md#profiles)) |
| **A badged Dock icon while it runs** | `--dock-icon` — the profile runs as its own copy of Claude.app (an APFS clone: no extra disk, still validly signed, no Keychain prompt — [finding 19](docs/findings.md)) |
| **The menu bar and the window** | every profile with its badge, account, plan and whether it's open — [below](#the-app) |

---

## Moving work between accounts and Macs

### Why handoffs exist

**A Claude session belongs to the Mac it started on.** The everyday kind, a *host-loop* session in a local project, which reads your folder with no setup, runs on this computer. Its chat, the project's definition and folder link, and what Claude learned while working all live on this Mac, under this account. iCloud can sync the project's files, but nothing that makes them a project Claude knows.

So the moment you move, the thread breaks:

- **To your laptop.** Claude on the other Mac has never heard of the project. The chat isn't there, nor the memory, and the files may have arrived as empty placeholders.
- **To your other account**, because this one is near its usage limit. Accounts share nothing, so the second one starts cold too.
- **Back and forth.** When both Macs can edit the same folder, nothing says which copy is current.

Claude Tandem was built to overcome that: to move a Claude project between Macs and accounts without losing the thread. A handoff carries everything that doesn't travel by itself:

- the project's definition, written into the receiving Claude;
- its memory, merged rather than overwritten;
- a brief of where you were, written by the session itself, since its chat can't move;
- every file, verified byte for byte;
- a record of who holds it now, so only one place works on it at a time.

*Remote* Claude sessions do sync their chat, but only between Macs signed into the same account, and they reach your files only through folders granted to each session. Handoffs are for everything else ([finding 17](docs/findings.md#17-there-are-two-session-stores--and-only-one-of-them-syncs)).

Claude's own features cover two neighbouring cases, and neither moves the work:

- **Remote Control** lets your phone or claude.ai drive a session that keeps running on the Mac where it started. That's enough when that Mac stays on and the account has usage left. Hand off when that Mac is going to sleep or the account is near its limit.
- **Import from another computer**, where your plan offers it, copies sessions and projects from an export file you carry across, one dialog at a time. A Tandem handoff is automatic end to end: it sends, verifies every file, claims the project and merges memory with no export files to carry and no import dialogs.

### How

The same two commands move a Claude project **to another account on this Mac** or **to your other Mac**, because to Tandem each profile is simply another side: `Madoka`, `Madoka@work`, `Ji-su`.

<p align="center">
  <img src="assets/accounts-handoff-demo.svg" alt="Two Claude windows side by side. The personal account warns it is approaching its usage limit; /handoff writes a brief; in the terminal tandem send hands the project to Madoka@work and tandem --profile work receive verifies every file, leaves the personal account's claude.ai link behind so the work account's Claude makes its own, and merges memory; the work account's window then picks up from the pasted brief" width="880"/>
  <br/><sub>Handing a project to your other account, before the first one runs out — terminal output from the tool itself, shortened.</sub>
</p>

What travels, and how:

| | Carried by |
|---|---|
| The project's files | the shared drive (iCloud by default) — Tandem forces real bytes and **md5-verifies every file** on arrival |
| The project itself — definition and folder link | `send` exports it, `receive` writes it into this Mac's or account's Claude |
| What Claude learned on the project | a memory snapshot — **merged** into whatever the receiver already knows, never overwritten |
| What you were in the middle of | `HANDOFF_*.md`, written in the session by the `/handoff` skill — the one thing no CLI can produce |
| Who holds the project now | an append-only ownership log, so two places never edit it at once |

```bash
# out of usage on this account? at the warning, not the wall: /handoff needs usage left
/handoff                                                       # in the Claude session
tandem send "My Project" --to Madoka@work                # hand it to the other account
tandem --profile work receive "My Project"               # take it as that account, then ⌘V
```

**With the app on both ends, there's no terminal at all.** `/handoff` writes the brief and says where it's going. Tandem on this Mac asks **Send it?**, and Tandem on the other side announces **It arrived — Receive**. Receiving verifies every file and claims the project at once, even with Claude open. The steps that need that Claude closed finish by themselves when it quits. **Open in Claude** opens the project itself, in the right profile's Claude, with the brief on the clipboard to paste. You can also **ask** for a project from the Mac that doesn't have it.

<p align="center">
  <img src="assets/handoff-app-demo.svg" alt="Two Macs side by side, no terminal. On Madoka, /handoff writes the brief; a Claude Tandem notification asks to send Film Kit to Ji-su; the send sheet confirms; the Inbox ticks off brief, files and memory snapshot, ownership event, and the upload. On Ji-su a notification says Film Kit arrived; one click on Receive verifies every file by md5, claims it, leaves the memory merge for when Claude quits, and Open in Claude opens the project in Claude with a notification saying the brief is on the clipboard; pasted, Claude picks up. Madoka is then told it was received" width="880"/>
  <br/><sub>The same handoff through the app — a notification on each Mac, each step as the CLI reports it.</sub>
</p>

The same thing in a terminal, for scripts or a Mac without the app:

<p align="center">
  <img src="assets/tandem-handoff-demo.svg" alt="Two terminals: tandem send on Madoka materializes, exports, snapshots memory and blocks until every file reports isUploaded; tandem receive on Ji-su md5-verifies every file, claims the project, installs the memory snapshot and copies the handoff document to the clipboard — and the sender's DELIVERED line only lands once the receiver has claimed it" width="880"/>
  <br/><sub>A handoff between Macs, both sides. Neither command returns until its half is provable — rendered from the tool's own output with measured timings; playback compressed.</sub>
</p>

**→ [The handoffs guide](docs/handoffs.md)** — setting up the shared drive and the skill, the daily loop, locking a Mac out, memory, and timings.

### What Tandem can't move: projects made on claude.ai

Tandem moves projects that live on a Mac: ones made in the Claude app with a folder. A project made on claude.ai and never on a Mac lives only in that account on claude.ai. Tandem lists those under **On claude.ai** so you can see them, but it can't move them to another account.

Between Macs this doesn't matter, because claude.ai shows the project on every Mac signed in to that account. Between accounts there's nothing on the Mac to copy: the Mac keeps only the project's name, while its instructions, knowledge files and chats stay on claude.ai, readable only by that account. Tandem could read them by borrowing the sign-in Claude saves on your Mac (its OAuth tokens). **It doesn't, on purpose.** That would mean pulling credentials out of another app and calling claude.ai in ways it doesn't document for other tools, all to read one project with a login that can do far more. A public tool shouldn't ask you to trust it with that.

**Copying one with Claude in Chrome.** Tandem won't automate claude.ai, but you can, in your own browser: Claude in Chrome reads the project in one account and recreates it in the other, while you watch and sign in yourself. **[Moving claude.ai projects](docs/moving-claude-ai-projects.md)** walks through it, with prompts to start from and how to check the result. The app links to it from the Projects legend, from a claude.ai project's inspector, and from Help › Moving claude.ai Projects. Instructions, descriptions, text files and project memory come across. Chats can't continue in the new account, so each one is saved as a full transcript among the new project's files. The original is archived, not deleted.

The same can be done by hand, or from claude.ai's data export (*Settings › Privacy › Export data*). And a project made in the Claude app with a folder is one Tandem can move between accounts and Macs.

The details, and what was tried: [finding 35](docs/findings.md#35-a-project-made-on-claudeai-cant-be-moved-to-another-account--tandem-wont-use-claudes-sign-in).

---

## The app

`tandem menubar` builds and opens **Claude Tandem**, a native app: a menu-bar icon (the logo in miniature, two Clawds on a tandem) and a window. Every action runs the same CLI, so it holds no logic of its own.

<p align="center">
  <img src="assets/menubar-demo.svg" alt="The two-Clawds tandem icon in the menu bar wears a dot: something is waiting. Its menu lists the arrival first, then every profile with its badge, account and plan, then Open Claude Tandem, Settings and Quit. The work profile's submenu offers Show Claude, Open Claude Code, Quit, Receive, Hand Off, Bring In Earlier Sessions and Show in Claude Tandem; bringing in its earlier sessions copies four Claude Code sessions into its Code tab" width="880"/>
  <br/><sub>The menu bar: what's waiting, then every profile.</sub>
</p>

**The menu bar** is for the profiles you have, and for whatever is waiting:

- When something is waiting, the icon gets a dot, and the top of the menu lists it: a project arriving for one of your profiles, a brief ready to send, or your other Mac asking for a project.
- Each profile: Show or Open Claude, Open Claude Code, Quit, Receive, Hand Off, Bring In Earlier Sessions, and Show in Claude Tandem.
- **Open Claude Tandem…** opens the window, and **Settings…** (⌘,) its settings. Everything else is there.

<p align="center">
  <img src="assets/window-demo.svg" alt="The Claude Tandem window. The Inbox shows Film Kit waiting for the work profile; one click on Receive turns it into a finished receive, and Open in Claude opens the project in Claude. The Projects page is a grid of every project against each profile on each Mac; dragging Adobe Stock Plan's mark from default on Madoka to default on Ji-su lights up the target, opens the send sheet, and after Send the mark shows it on its way. The Macs page shows Madoka and Ji-su side by side: online, Tandem 1.6.6, iCloud Drive in sync, and each profile's account, what it holds and what is on its way" width="880"/>
  <br/><sub>The window: what's waiting, every project in every place — drag a mark to move it — and every Mac.</sub>
</p>

**The window** (Open Claude Tandem…, or open the app from Finder) has the rest. Its title bar names the page and sums it up (*14 projects · 4 shared · 10 on one Mac*), and it has a menu bar like any Mac app's: ⌘1–⌘4 for the pages, ⌘R to check the shared drive now, ⌘N for a new profile, ⇧⌘H to hand off a project, and a Handoffs menu with what you can receive or ask for.

| | |
|---|---|
| **Get Started** | a checklist from a second profile to the `/handoff` skill. Once every step is done the window opens on the Inbox when something is waiting, else on Projects, and the checklist is under Help |
| **Inbox** | what's waiting for you, and sends and receives running now, step by step |
| **Projects** | a grid of every project against every place it can be: each profile on each Mac. A dot shows who has it, an arrow a project on its way, a ring an old copy, a square a project on one Mac only, a band with a cloud across a profile's Mac columns a project that exists only on claude.ai (one project, on every Mac signed in to that account; Tandem can't move it, see [below](#what-tandem-cant-move-projects-made-on-claudeai)). Drag a project's mark to another place to move it there: it's handed off, asked for, or shared first when it's only on one Mac. Select one for where it is and its history. Right-click for Move To (the same moves without dragging), Take Back (a handoff you sent that hasn't been received yet), Open in Claude, History, the newest brief and Unlock |
| **Macs** | every Mac running Tandem: when it was last seen, its Tandem version and iCloud health, each profile on it with its account, and what each holds |
| **A profile** | the projects it holds (Hand Off…) and the ones coming to it (Receive), its accounts, its name, badge and Dock launcher. Show Claude, Claude Code and Quit are in the toolbar; right-click it in the sidebar for those and Rename. The **+** beside *Profiles*, or File › New Profile…, makes a new one |

<p align="center">
  <img src="assets/projects-demo.svg" alt="The Projects page. Columns for the default and work profiles, each on Madoka and Ji-su, with this Mac's columns tinted; rows for three shared projects and two that are only on one Mac, each with a dot, an arrow, a ring or a square where it is, and one project on claude.ai, drawn as one band across both of its profile's Mac columns; the legend below, with a link to the guide for moving a claude.ai project to another account. Adobe Stock Plan is selected: the inspector beside the grid shows where it is (an old copy on Madoka, on its way to Ji-su), its status and note, and its history" width="880"/>
  <br/><sub>The Projects page, with a project selected: where it is, its note and its history.</sub>
</p>

**Settings** (⌘,) is a window of its own, with three tabs: **General** (Open at Login and your terminal), **Handoffs** (what happens when a handoff arrives or `/handoff` writes a brief) and **Maintenance** (Run Doctor, Sync Claude Code Sessions, conflict copies and the shared engine, with their output in place).

Leave **Open at Login** on, on every Mac. Tandem only notices handoffs, and publishes the card that puts this Mac on the other one's Macs page, while it runs.

**Everything in the app is a command too.** The app is a client of the CLI. `tandem inbox`, `tandem where --json` and `tandem config` show and set what it does. `tandem watch` is its background half without the app, for a server, a script or a LaunchAgent, with JSON events and hooks. See [Automation](docs/reference.md#automation).

---

## Install

```bash
brew install altsang/tap/claude-tandem
```

That puts `tandem` on your `PATH` and brings Python with **Pillow** for drawing badges. To update, on each Mac:

```bash
brew upgrade claude-tandem && tandem menubar           # the app is rebuilt from the new version
```

| Needs | For |
|---|---|
| macOS with the Claude desktop app | everything — tested on macOS 26 and 27, Claude 20.10 |
| [Homebrew](https://brew.sh) | the install above |
| Command Line Tools (`xcode-select --install`) | the app only — `tandem menubar` builds it on your Mac with `swiftc`; Xcode isn't needed (from 1.1.1) |
| A drive both Macs sync — iCloud Drive by default | handoffs between Macs only; profiles on one Mac need nothing shared |
| The `/handoff` skill — `tandem skill` shows the file; add it in Claude › Settings › Skills | handoffs; skills sync by account, so add it once in each account you hand work *from* |

**From a clone instead**, to follow `main` or change the code:

```bash
git clone git@github.com:altsang/claude-tandem.git ~/workspace/claude-tandem
```

then run `./bin/tandem`, or put `bin/` on your `PATH`. You'll need `python3` with Pillow yourself. `mirror` and `claude-profile`, the commands' names before this project became Claude Tandem, still work and say so.

---

## Documentation

| | |
|---|---|
| **[Profiles guide](docs/profiles.md)** | several accounts on one Mac — setup, naming and badges, updates, how it works |
| **[Handoffs guide](docs/handoffs.md)** | moving projects between accounts and Macs — shared drive, skill, daily loop, holds, memory |
| **[Moving claude.ai projects](docs/moving-claude-ai-projects.md)** | copying a project made on claude.ai to another account with Claude in Chrome, which Tandem doesn't do itself |
| **[Command reference](docs/reference.md)** | every command and flag, the files Tandem keeps, environment variables, and [automation](docs/reference.md#automation): JSON, events, hooks, the app↔CLI table |
| **[Handoffs, rethought](docs/design-handoffs-v2.md)** | why handoffs work the way they do since 1.1: intents, notifications, deferred receive, presence |
| **[Troubleshooting](docs/troubleshooting.md)** | symptoms, causes and fixes — most of them silent failures found the hard way |
| **[Localization](docs/localization.md)** | translating the app: what's translated (the app and docs, not the CLI), the string rules, adding a language |
| **[Findings](docs/findings.md)** | the lab notebook: what was measured, when, and what turned out to be wrong |

---

<sub>**Claude Tandem is an independent, open-source project. It is not made, endorsed or supported by Anthropic.** Claude, Claude Code and the Clawd character are Anthropic's; Clawd appears in the logo as a tribute to the tool this one is built around, and the mockups draw Claude's app icon, simplified, to show where it appears in the Dock. Licensed under the [GNU General Public License v3.0 or later](LICENSE) from 1.3.0 on; versions up to 1.2.2 were released under MIT.</sub>
