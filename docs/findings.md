# Claude Tandem — measured findings

> **Renamed 2026-10-30:** Claude MacOS Mirror is now **Claude Tandem**. The `mirror` command is `tandem`, `claude-profile` is `tandem profile`, and config moved from `~/.config/claude-macos-mirror` to `~/.config/claude-tandem`. Commands below use the new names. The findings themselves are unchanged.

**What this file is.** The lab notebook behind every claim in the README and guides: what was measured, on which Macs, and — as often — what turned out to be wrong, kept in place with its correction rather than quietly edited away. The [profiles](profiles.md) and [handoffs](handoffs.md) guides are the how-to; this is the why.

<details>
<summary><b>Index</b></summary>

- [1. Evicted iCloud files are *dataless*, not .icloud stubs](#1-evicted-icloud-files-are-dataless-not-icloud-stubs)
- [2. In-place modifications may never propagate](#2-in-place-modifications-may-never-propagate)
- [3. Enumeration sets your latency](#3-enumeration-sets-your-latency)
- [4. Two writers to one iCloud path produce conflict copies](#4-two-writers-to-one-icloud-path-produce-conflict-copies)
- [5. macOS ships openrsync](#5-macos-ships-openrsync)
- [6. A sleeping laptop is indistinguishable from broken sync](#6-a-sleeping-laptop-is-indistinguishable-from-broken-sync)
- [7. Attaching a folder makes a project machine-bound](#7-attaching-a-folder-makes-a-project-machine-bound)
- [8. A symlinked folder registers as connected, then fails every read](#8-a-symlinked-folder-registers-as-connected-then-fails-every-read)
- [9. The folder "grant" is one JSON field — no picker required](#9-the-folder-grant-is-one-json-field--no-picker-required)
- [10. isUploaded is the only way to know the bytes left this Mac](#10-isuploaded-is-the-only-way-to-know-the-bytes-left-this-mac)
- [11. What a verified transfer actually costs, end to end](#11-what-a-verified-transfer-actually-costs-end-to-end)
- [12. A sandboxed session cannot make iCloud deliver — so it cannot tell "missing" from "late"](#12-a-sandboxed-session-cannot-make-icloud-deliver--so-it-cannot-tell-missing-from-late)
- [12b. A project's instructions reach the session prompt — which makes them a lock](#12b-a-projects-instructions-reach-the-session-prompt--which-makes-them-a-lock)
- [12c. Local projects DO have memory — on one Mac, in Application Support](#12c-local-projects-do-have-memory--on-one-mac-in-application-support)
- [13. Cowork on a cloud project runs in a bridged VM with per-session folder access](#13-cowork-on-a-cloud-project-runs-in-a-bridged-vm-with-per-session-folder-access)
- [14. A Cowork session is sandboxed to its granted folder — put per-project state inside it](#14-a-cowork-session-is-sandboxed-to-its-granted-folder--put-per-project-state-inside-it)
- [15. Custom Cowork skills already sync](#15-custom-cowork-skills-already-sync)
- [16. receive could never materialize the one file it reads first](#16-receive-could-never-materialize-the-one-file-it-reads-first)
- [17. There are TWO session stores — and only one of them syncs](#17-there-are-two-session-stores--and-only-one-of-them-syncs)
- [18. A stalled iCloud Drive on the RECEIVING Mac looks exactly like a missing handoff](#18-a-stalled-icloud-drive-on-the-receiving-mac-looks-exactly-like-a-missing-handoff)
- [19. A running profile can carry its own Dock icon — through a clone, not an edit](#19-a-running-profile-can-carry-its-own-dock-icon--through-a-clone-not-an-edit)
- [20. One Dock icon per profile is out of reach while Claude.app stays unmodified](#20-one-dock-icon-per-profile-is-out-of-reach-while-claudeapp-stays-unmodified)
- [21. SwiftUI's `@State` needs Xcode on macOS 27 — the Command Line Tools can't expand it](#21-swiftuis-state-needs-xcode-on-macos-27--the-command-line-tools-cant-expand-it)
- [22. A handoff nobody received sits open for months — and then the manifest no longer fits](#22-a-handoff-nobody-received-sits-open-for-months--and-then-the-manifest-no-longer-fits)
- [23. A changed host key at boot was another device, not the Mac](#23-a-changed-host-key-at-boot-was-another-device-not-the-mac)
- [24. A Mac's card can be on the drive and still unreadable — keep the last one](#24-a-macs-card-can-be-on-the-drive-and-still-unreadable--keep-the-last-one)
- [25. Claude keeps no lock per data folder — a second launch ran two instances on one](#25-claude-keeps-no-lock-per-data-folder--a-second-launch-ran-two-instances-on-one)
- [26. Migrate and receive dropped a project's other folders](#26-migrate-and-receive-dropped-a-projects-other-folders)
- [27. A send without a brief wrote no ownership event, and said UPLOADED](#27-a-send-without-a-brief-wrote-no-ownership-event-and-said-uploaded)
- [28. A receive's paused steps stayed paused after they were done](#28-a-receives-paused-steps-stayed-paused-after-they-were-done)
- [29. Claude's updater relaunched a Dock copy on the default account](#29-claudes-updater-relaunched-a-dock-copy-on-the-default-account)
- [30. A profile has no projects list until its first project](#30-a-profile-has-no-projects-list-until-its-first-project)
- [31. A project carries a link to claude.ai — in the account that made it](#31-a-project-carries-a-link-to-claudeai--in-the-account-that-made-it)
- [32. Only the active app can hand over activation — and nothing opens a local project](#32-only-the-active-app-can-hand-over-activation--and-nothing-opens-a-local-project)
- [33. `IFS=$'\t' read` collapses empty fields](#33-ifst-read-collapses-empty-fields)
- [34. A project renamed on claude.ai keeps its old name on the Mac](#34-a-project-renamed-on-claudeai-keeps-its-old-name-on-the-mac) (and projects made only on claude.ai)
- [35. A project made on claude.ai can't be moved to another account — Tandem won't use Claude's sign-in](#35-a-project-made-on-claudeai-cant-be-moved-to-another-account--tandem-wont-use-claudes-sign-in)
- [36. Chrome keeps a helper running from the Dock copy — and repair waited on it forever](#36-chrome-keeps-a-helper-running-from-the-dock-copy--and-repair-waited-on-it-forever)
- [37. After a Claude update, the launcher opened plain Claude — it couldn't draw the badge](#37-after-a-claude-update-the-launcher-opened-plain-claude--it-couldnt-draw-the-badge)
- [38. Claude's updater updated a profile's Dock copy in place, and the badge went with it](#38-claudes-updater-updated-a-profiles-dock-copy-in-place-and-the-badge-went-with-it)
- [39. Quit could match the wrong profile, and a failed import reported success](#39-quit-could-match-the-wrong-profile-and-a-failed-import-reported-success)
- [Two commands that caused damage during development](#two-commands-that-caused-damage-during-development)

</details>

Findings 1–15 were verified on macOS 26.6.2 (Ji-su) and Darwin 25.5 (Madoka) from 2026-08-18; 16–18 on macOS 27 (both Macs) in September–October 2026. Where a later finding corrects an earlier one, the earlier one says so in place.
These are not style preferences — each one cost real debugging time, and several look like
"iCloud is broken" until you know the mechanism.

---

## 1. Evicted iCloud files are *dataless*, not `.icloud` stubs

A file evicted from local storage keeps its name and its correct `st_size`, but `st_blocks == 0`
and the content is still in the cloud. **There are no `.icloud` stub files on modern macOS** —
searching for them returns zero even when most of the drive is evicted.

Reading a dataless file returns empty or truncated content **with no error**.

```python
st.st_size > 0 and st.st_blocks == 0   # the only reliable test
```

To materialize: read the file through to EOF, then re-check. `brctl download` does not block until
complete.

Measured: `du -sh` reported **23 MB** for an iCloud Drive holding **~1.03 GB across 397 files**,
75 of them dataless. `du` counts materialized blocks only, so it is blind to exactly the problem
you are looking for.

This is why `pickup` materializes before returning. During the acceptance test it caught a real
dataless `.qif` and downloaded it in 1s — without that, the receiving session would have parsed an
empty financial extract.

## 2. In-place modifications may never propagate

iCloud reliably carries **new** files between Macs. An in-place **modification** of a file the peer
has already cached can stay stale indefinitely — FileProvider pins the cached copy.

Measured: a rewritten `coworkctl.sh` was still the old md5 on the receiving Mac minutes later,
while a brand-new file crossed in ~54s.

Two consequences, both load-bearing:

- **Ownership state is an append-only log.** Every transition writes a NEW event file under
  `_handoff/events/<Project>/`. Nothing is ever rewritten. Current owner = newest event.
- **The tool is versioned, not edited.** Write `coworkctl-v5.sh`; never edit v4 once it has shipped.
  Callers resolve `coworkctl-v*.sh | sort -V | tail -1`.

## 3. Enumeration sets your latency

iCloud does not push to an idle Mac. The directory must be enumerated (`ls`) before a read, and
`test -f` on a missing path does **not** trigger it.

Critically, you must enumerate the **whole parent chain** — `_handoff/`, then `events/`, then
`events/<Project>/` — not just the leaf.

Measured on the same file: enumerating only the leaf, an event was still missing after **220s**.
Enumerating the parent chain, the next one landed in **30s**. Most "iCloud is slow" readings during
development were really "the reader never enumerated properly."

`refresh()` walks the whole chain. Do not trim it.

## 4. Two writers to one iCloud path produce conflict copies

Pushing via rsync into an iCloud-synced folder while iCloud delivers the same bytes makes
FileProvider fork them into `name 2.ext`. Observed on both Macs: `events 2`, `peers 2.conf`,
`coworkctl-v3 2.sh`, and a duplicated `.qif`.

Keep one writer. This is why the direct transport was removed, and why this git repo lives outside
iCloud — a `.git` directory in a synced folder is the same hazard with worse consequences.

## 5. macOS ships openrsync

`rsync --version` reports "openrsync: protocol version 29 / rsync version 2.6.9 compatible".
There is no `--protect-args` and no `-s`.

The shared path contains spaces (`Mobile Documents`), and a remote spec is parsed by the remote
shell, so remote paths must be **single-quoted**:

```bash
rsync -a -e ssh "$SRC/" "user@host:'$DST/'"
```

Without it: `server receiver mode requires two argument`.

(Not used by the tool any more, but needed for any manual administration over SSH.)

## 6. A sleeping laptop is indistinguishable from broken sync

Ji-su defaults to `sleep 1` — one minute of inactivity — and Low Power Mode (battery only) defers
iCloud sync. Several "iCloud is stalled" measurements were really "the laptop napped between SSH
calls."

Before diagnosing sync:

```bash
ssh <peer> 'uptime; pmset -g ps'
ssh <peer> 'nohup caffeinate -dimsu -t 900 >/dev/null 2>&1 &'   # pin awake for a test window
```

## 7. Attaching a folder makes a project machine-bound

A Claude project lives in one of two places, decided by whether a local folder is attached:

- **No folder** → server-side. Appears on claude.ai and on every Mac.
- **Folder attached** → written into *that Mac's* `spaces.json`, shown with a `Local` badge, and
  invisible on the web and on the other Mac.

```
~/Library/Application Support/Claude/local-agent-mode-sessions/<account>/<org>/spaces.json
```

Plain JSON. Each entry is the whole definition: `id`, `name`, `folders[].path`, `instructions`,
`createdAt`, `updatedAt`.

Counted on one setup: 8 cloud projects visible on the web and both Macs; 11 local to Madoka; 2
local to Ji-su. The local counts match each machine's `spaces.json` exactly. The UI shows a folder
name beside the badge only when an entry has exactly one folder — entries with several show a bare
`Local` badge, which is a handy way to sanity-check the UI against the file.

**A local project therefore CAN be copied** — it is a JSON object. `tandem project-export` writes
it into the shared tree, `tandem project-import` splices it into the other Mac's `spaces.json` with
the folder path rewritten. What does **not** travel is the conversation history inside the project;
that is what the handoff document is for.

Edit `spaces.json` only while Claude is quit — a running app rewrites it from memory and silently
discards the change. `project-import` and `project-repath` refuse to run otherwise.

**How this was originally got wrong.** An earlier pass concluded "Cowork spaces are device-local and
cannot travel", from two bad inferences: `claude.ai/projects` did not list them (true, but only
because folder-attached projects are not server-side), and `claude.ai/project/<id>` did not resolve
(true, but the Cowork URL form is `claude.ai/cowork/project/<id>`). Neither was evidence that the
definition was unmovable. `spaces.json` was never opened. The lesson: when concluding that
something is impossible, find the file that stores it first.

Related: in session JSON, `title` is the **chat** name and `spaceId` points at the `spaces.json`
entry. A project's real name is recorded only in `spaces.json`.

## 8. A symlinked folder registers as connected, then fails every read

**Never grant Cowork a symlinked folder.** Grant the real path.

Symptom: `get_device_info` reports the folder as connected and the UI shows it attached, but every
operation inside it fails with:

> `... is not inside a folder connected to Cowork on this device`

Listing fails, staging files fails, and the local shell mount comes up empty. Because the folder
*looks* connected, the error points nowhere near the cause.

Mechanism: the grant is registered against the symlink path. When Cowork resolves an actual file it
gets the real path — here `~/Library/Mobile Documents/…` — compares that against the connected
scope, finds it outside, and denies it.

Verified 2026-08-19 on Ji-su. Same project, same files, same machine:

| Granted path | Result |
|---|---|
| `~/Documents/Claude/Projects/<P>` (symlink) | registered, every read denied |
| `~/Library/Mobile Documents/…/Projects/<P>` (real) | reads correctly |

Confirmed with a random token in a canary file that could not be inferred from context.

Consequences, all now built in:

- `tandem migrate` no longer leaves a symlink behind; it repoints the project at the shared copy.
- `tandem link` is deprecated, creates nothing, and explains this.
- `tandem path <Project>` prints the exact path for the rare hand grant, and copies it **only when
  stdout is a terminal** — inside `cd "$(tandem path X)"` it must not clobber the handoff document
  that `tandem receive` just put on the clipboard.
- `tandem check` flags any project whose folder is a symlink and prints the repath command.
- `tandem project-repath <Project> <path>` fixes an existing one.

If you ever do open the picker, Finder will not browse to `~/Library/Mobile Documents` — it is
hidden, and Finder relabels `com~apple~CloudDocs` as "iCloud Drive". Press **⌘⇧G** and paste.

## 9. The folder "grant" is one JSON field — no picker required

Attaching a folder in the app writes exactly one thing: `folders[].path` on the project's entry in
`spaces.json`. There is no bookmark blob, permission token or consent record anywhere else in
`~/Library/Application Support/Claude` — a UI-attached project and one written by `tandem` have
identical key sets (`createdAt, folders, id, instructions, links, name, projects, updatedAt`).
`.project-cache/` holds cloud-project content only; the `grantedAt` keys in session files are
computer-use app permissions, unrelated to folders.

The app then **seeds each new session's `userSelectedFolders` from that field** — sessions in a
project all carry its path without the picker ever being reopened. That is why writing the field is
a complete grant rather than half of one, and why a symlinked path fails: the session's connected
scope is that string, and a resolved real path falls outside it (finding 8).

Two observations pinned it down:

- 2026-08-19 20:46 `tandem` wrote the shared path for `Adobe Stock Plan` while Claude was quit;
  the app launched at 20:46:10 and **rewrote `spaces.json` from memory at 20:52 keeping that
  path** — it adopted a link it had never shown a picker for.
- 2026-08-20 `Adobe Stock Plan` was imported onto the second Mac with
  `tandem project-import --wait`, which writes the folder link itself. The picker was never
  opened on that machine and Cowork read the project's files.

So the whole per-machine grant step is `migrate` / `project-import` / `project-repath`, with Claude
quit. What is *not* scriptable: the one-time macOS consent for the location (`TCC` shows
`kTCCServiceFileProviderDomain` allowed for `com.anthropic.claudefordesktop` once granted), and any
write while the app is running — it rewrites `spaces.json` from memory on exit and discards it.

## 10. `isUploaded` is the only way to know the bytes left this Mac

`handoff` could only ever report work as *staged*: the local file is complete, and nothing said
whether iCloud had taken it. The signal that answers it is FileProvider's, via
`fileproviderctl evaluate <file>`, which prints `isUploaded` alongside the download keys.

Verified 2026-08-20 on Darwin 25.5:

| Probe | Result |
|---|---|
| `fileproviderctl evaluate FILE` → `isUploaded` | **works** — 0 immediately after write, 1 when uploaded |
| `fileproviderctl evaluate FILE` → `isUploading` | useless — stayed 0 for an entire 110s upload |
| `brctl status PATH` | fails: *"Client zone not found"* — the legacy CloudDocs path is dead |
| `mdls -name kMDItemIsUbiquitous` | `(null)`, as are the other `kMDItemUbiquitous*` keys |

A 25 MB file written into the shared tree read `isUploaded = 0` at creation and flipped to 1 after
~110s. So poll `isUploaded`, never `isUploading`.

Two consequences now built into `tandem send`:

- It polls every file **including `.handoff/`** — the ownership event is precisely the part that
  tells the other Mac it owns the project, and it uploads like any other file.
- If the probe returns no `isUploaded` key at all (a drive that is not FileProvider-backed), it
  says upload state is unavailable and exits 2 rather than blocking or claiming false proof.

**Uploaded is still not delivered.** Only the receiving Mac's `claim` event proves that, which is
what `send --wait` waits for.

### Why pickup could not have caught a partial transfer

An un-uploaded file is not dataless on the far Mac — it is **absent from the listing entirely**.
`/pickup` read "every file in the folder" with no idea how many there should be, so a partial
transfer looked exactly like a complete one. `project-export`/`import` had solved this with a
manifest and md5s; handoff had no equivalent until `send` started writing the same manifest and
`receive` started verifying against it.

## 11. What a verified transfer actually costs, end to end

First real cross-Mac run of `send`/`receive`, 2026-08-20, Madoka → Ji-su over iCloud.

A plumbing test with a 10 MB payload:

```
20260820T091632Z  Madoka  handoff -> Ji-su    upload verified 4/4 in 56s
20260820T091918Z  Ji-su   claim   -> Ji-su    2m46s after the send
                                              claim visible on Madoka ~90s later
```

Then the live project (21.6 KB — a spreadsheet and an 8.5 KB handoff document):

```
20260820T092533Z  Madoka  handoff -> Ji-su    upload verified 5/5 in 25s
20260820T092745Z  Ji-su   claim   -> Ji-su    2m12s after the send
```

So the shape is: **upload is fast and knowable, delivery is slow and only observable from the far
side.** Uploading is bounded by size (56s for 10 MB, 25s for 21 KB, ~110s for 25 MB) and can be
confirmed locally. Delivery to an idle peer runs ~2–3 minutes regardless of size, and the only
proof is the `claim` event coming back.

The file count polled is larger than the project's: 5 files for a 2-file project, because the
ownership event and the manifest upload too, and they are exactly what the far Mac needs first.

## 12. A sandboxed session cannot make iCloud deliver — so it cannot tell "missing" from "late"

Observed 2026-08-20 on the live handoff. Every file, `.handoff/events/*.json` included, read
`isUploaded = 1` on the sending Mac. On the receiving Mac, `/pickup` in a Cowork session reported
**"no `.handoff` directory"** — and it was right about what it could see.

iCloud does not push to an idle Mac; a parent has to be enumerated before new entries appear
(finding 3). A Cowork session listing its project folder does not prod the drive hard enough to
surface a hidden subdirectory that has never been materialized there. The data was in the cloud the
whole time.

The session therefore cannot distinguish **not sent**, **not yet delivered**, and **delivered but
not enumerated** — three states with three different responses, and it sees one. `tandem receive`
resolves it by listing the whole chain (`_handoff/`, `Projects/`, the project, `.handoff/`,
`.handoff/events/`) every six seconds until the event appears, then verifying by md5.

Practical consequence: **when a skill says something is missing from a shared folder, do not believe
it until a terminal has looked.** Run `tandem receive`, or at minimum `ls` the parent chain.

## 12b. A project's instructions reach the session prompt — which makes them a lock

A local project's `instructions` field in `spaces.json` is copied verbatim into the Cowork
session's `systemPrompt`. Verified 2026-08-20: a Quicken Reconciliation session's `systemPrompt`
is 43,551 characters and contains that project's instructions exactly.

Two properties make it useful as a checkout lock: it is **per-machine** (`spaces.json` is not
synced), and it is read **before the user types**. So the sending Mac can carry a notice its own
sessions obey while the receiving Mac sees nothing.

`tandem send --hold` writes two things, both reversed by `receive`:

- the notice, wrapped in `<!-- mirror:hold -->` markers
- `folders[]` emptied, so a session that ignores the notice cannot read the folder at all

The markers exist because `project-export` copies `instructions` wholesale. Without stripping,
"CHECKED OUT TO Ji-su" would be exported *to* Ji-su and live in its system prompt permanently.
Export and import both strip marked blocks.

The original folder paths are stashed in `~/.config/claude-tandem/held/<Project>.json`, not
in `spaces.json`, because the app rewrites that file from memory and may drop keys it does not
recognise — which would strand the project with no folder and no record of what it used to be.

**Do not lock the files instead.** `chmod -R a-w` or `chflags uchg` on the project folder targets
the wrong process: after a handoff that folder is exactly where iCloud must write the *other* Mac's
changes. Mode bits may also propagate. Locking the project definition touches no file and leaves
sync untouched.

## 12c. Local projects DO have memory — on one Mac, in Application Support

An earlier version of these notes said a local project has "no project memory to fall back on."
That is wrong, and it mattered: it made the handoff document look like the only possible carrier of
context when in fact a large, structured one already exists on disk.

```
~/Library/Application Support/Claude/local-agent-mode-sessions/<account>/<org>/
    spaces/<spaceId>/memory/
        MEMORY.md                    index — one line per memory
        project_*.md  feedback_*.md  reference_*.md  user_*.md
```

Surveyed 2026-08-20 on Madoka:

| Project | Files | Bytes |
|---|---|---|
| K-Culture Tracker | 44 | 410,431 |
| Quicken Reconciliation | 20 | 42,696 |
| Adobe Stock Plan | 12 | 31,047 |
| Portfolio Management | 7 | 12,055 |
| Remodel Addition Project Tracker | 6 | 13,399 |

The content is not incidental. Quicken's holds reconciliation status with dollar figures
(`GS Vintage VII … LP=133,501 DPV=-2,009.89`), workflow corrections (`SPAXX is cash, never a
security`), and tool gotchas (`type fails under Parallels; use single key presses`).

Note this is a **different mechanism** from the cloud-project cache at
`.project-cache/<uuid>/memory.md`, which is a single synced file. The local store is a directory of
files keyed by the `spaces.json` project id.

Two consequences:

- **The docs' premise needs narrowing.** Conversations genuinely never cross. Memory exists but is
  per-machine, so the receiving Mac still starts blank — the handoff document remains load-bearing.
  But "there is no memory" was overstated.
- **It is copyable in principle.** `project-export`/`import` preserve the project `id`, so the
  destination path is deterministic on the other Mac. Carrying `spaces/<id>/memory/` with a handoff
  would give the receiving session everything the sending one learned, not just the topic summary
  someone remembered to write down. Observed 2026-08-20: Adobe Stock Plan had 31 KB of memory on
  Madoka and none on Ji-su, and the handoff document said so in its own words — "the sending
  machine had project memory for this work; Ji-su does not, so everything needed is below."

Implemented 2026-08-20, conservatively. `send` snapshots the holder's store into
`PROJECT/.handoff/memory/<ts>-<machine>/` with an md5 manifest (`snapshot.json`), upload-verified
with everything else; `receive` installs the newest snapshot **only when this Mac's store is
empty**. A non-empty store is refused with instructions — `tandem memory-install <P> --force`
replaces it after copying it to `memory.bak-<ts>` — and a Mac never installs a snapshot it took
itself. Corrupt or undelivered snapshot files abort the install with nothing written.

**Revised 2026-10-30: stores do diverge, so receive now merges.** This said merging was
unnecessary because only the owner writes memory. True, but ownership moves: each Mac writes
while it holds the project, so after a round trip *neither* store is a superset. Adobe Stock Plan,
handed back to Ji-su: Madoka's 11 memories held the method (entry patterns, guardrails), Ji-su's 1
held the newest status (*verified thru 7/15/2026*). Replacing would have dropped that line into a
backup nobody reads. `memory-install --merge` — what `receive` now runs — backs up, adds what this
Mac lacks, skips identical files, appends index lines only for memories it added, and on a clash
keeps this Mac's file and parks the other as `name.from-<Mac>.md`, unindexed, for a person.

## 13. Cowork on a cloud project runs in a bridged VM with per-session folder access

A Cowork session started from a **cloud** project runs in a cloud VM (`/home/claude`, Linux) with a
bridge to the Mac — it reports the machine as e.g. `ji-su-local`. Two consequences:

- **Folder access is per session, not per project.** A folder attached to the project does not
  reach a conversation; each session needs its own grant. Its picker offered only Desktop,
  Downloads, or a typed path.
- Grants under `~/Library` did not succeed through the bridge *in the original testing*. **That
  is now known to be wrong** — see the correction below.

**Corrected 2026-09-25.** Two of Ji-su's remote Quicken sessions hold
`~/Library/Mobile Documents/com~apple~CloudDocs/Claude/Projects/Quicken Reconciliation` as their
granted folder and wrote into it continuously from 2026-08-20 to 2026-09-05 — the reconciliation
notes in that folder are their output. So a bridged session *can* be granted an iCloud path under
`~/Library`; whatever failed in the first test was not a general rule. Do not plan around that
limitation.

What survives: folder access really is **per session, not per project**, so each new conversation
needs its own grant. That is the durable half of this finding.

## 14. A Cowork session is sandboxed to its granted folder — put per-project state inside it

The shell a Cowork session gets on the Mac is an isolated Linux VM that sees **only the project
folder it was granted**. It cannot reach `~/workspace`, the shared `_handoff/` tree, or any other
path, and no additional permission grant changes that. Driving Terminal via computer-use is the
only way to run an outside binary, which is a poor way to run a one-line command.

Everything a session *can* do is a file operation, and all of it can live in the project folder:

| Operation | How the session does it |
|---|---|
| write the handoff document | ordinary file write |
| read the ownership log | JSON files in `PROJECT/.handoff/events/` |
| materialize dataless files | **read them** — reading is what pulls content down |

The first design read that as "a skill must not depend on a CLI", and duplicated the mechanics in
both places. That was wrong in one direction: the sandbox also means a session can **never verify a
transfer** — no `fileproviderctl` for upload state, no manifest outside the folder to md5 against,
no view of the other project. Two implementations of the mechanics, neither able to prove anything.

Revised 2026-08-20, each side now does only what the other cannot:

| | Cowork session | terminal (`tandem`) |
|---|---|---|
| write the handoff document | **only it can** — the context is the conversation | no |
| materialize, manifest, ownership event | no | **yes** |
| verify upload / verify arrival by md5 | impossible from the sandbox | **yes** |
| define the project, link its folder | no — `spaces.json` is outside | **yes** |

So `/handoff` writes the document and stops; `tandem send` carries it. `tandem receive` verifies
and claims; `/pickup` reads the result. One implementation of the mechanics, and the session is
still never asked to do something it cannot check.

Ownership events therefore live at `PROJECT/.handoff/events/TIMESTAMP-MACHINE-verb.json`
(engine v6), not in the shared `_handoff/events/` tree where v4/v5 kept them. Verified 2026-08-19:
an event written as a plain file by hand is read back correctly by the CLI, and vice versa.

The original design put them outside the project because it looked like shared infrastructure. It
is per-project state, and putting it outside made the skill unusable from within a session.

## 15. Custom Cowork skills already sync

`skills-plugin/.../manifest.json` lists user-created skills with server-issued `skillId`s,
`creatorType: "user"`, and server timestamps — it is an account-level manifest.

Confirmed empirically: `parallels-windows-apps` was present on Ji-su at the identical path with
matching account UUIDs, without anyone copying it. Do not build skill-syncing machinery.

Installed skills land in a per-account plugin tree, which is why a search of the obvious places
finds nothing:

```
local-agent-mode-sessions/skills-plugin/<org>/<account>/skills/<name>/SKILL.md
```

**Acted on 2026-09-26.** `tandem deploy` used to zip `handoff.skill` and `pickup.skill` into the
shared tree. That duplicated a mechanism that already works, and the copies went stale: the Aug 20
bundles outlived a correction to the skill's own premises (finding 17) and would have handed
someone superseded instructions months later. `deploy` now deletes them instead of writing them,
by exact path.


## 16. `receive` could never materialize the one file it reads first

Found 2026-09-06, after a `tandem receive` on Ji-su burned its full 900s timeout and reported
`Newest event: none` — while the event sat in the folder, delivered, at its correct size.

```
$ ls -l …/Junipera - MS Korea ATU Partnership/.handoff/events/
-rw------- 1 altsang 328 Sep  6 11:29 20260906T182927Z-Madoka-handoff.json
$ cat …/events/*.json
                                    # ← 328 bytes listed, nothing behind them
```

Dataless, exactly as finding 12 describes. Two defects turned that into a 15-minute dead end
pointed at the wrong machine:

**The materializing walker skips the events directory.** `wait_for_files`' `present()` is the only
code that forces a pull, using `st_size>0 and st_blocks==0` to detect a dataless file and a
whole-file binary read to fix it. Its very first line is:

```python
for dp,_,fn in os.walk(root):
    if ".handoff" in dp.split(os.sep): continue
```

So the project's files get materialized and `.handoff/events/` never does. `newest_event` read it
with a plain `json.load(open(...))`, which returns empty on a dataless file **without** forcing the
pull. `receive` polls that function every 6s and materializes nothing, so a dataless event is not
slow to arrive — it never resolves at all, at any timeout.

**"Absent" and "unreadable" reported identically.** Both branches ended `sys.exit(1)`:

```python
if not fs: sys.exit(1)              # nothing on the drive
try: e=json.load(open(fs[-1]))
except Exception: sys.exit(1)       # present, but empty or corrupt
```

`receive` printed `Newest event: none` for either, and the accompanying advice — check the sender
ran `send`, check `scutil --get ComputerName` — sends you to the **other** Mac, which is the one
place the problem was not. Everything on the sender verified clean: `isUploaded = 1` on all six
files, matching iCloud account, matching root, correct `to:` field.

Fixed in `bin/tandem`: `newest_event` now materializes a dataless event with the same read
`present()` uses, and exits **2** for present-but-unreadable versus **1** for absent. `receive`
carries the code through its poll loop and says which one it hit, with the two commands that show
it. The general rule this is an instance of: **on a synced drive, listing a file proves nothing —
only a read does**, and any code path that treats a failed read as absence will point the user at
the wrong machine.



## 17. There are TWO session stores — and only one of them syncs

Established 2026-09-25, after a day spent on the wrong premise.

```
local-agent-mode-sessions/<account>/<org>/
    local_<uuid>.json + local_<uuid>/     host-loop sessions — run ON this Mac, never sync
    remote-session-spaces.json            a CACHE of folder grants for server-side sessions
```

Counted: Madoka 723 local / 19 remote-cache entries; Ji-su 60 local / 6. The two Macs' remote-cache
files have **zero session ids in common** — and yet the same remote conversation displays on both.

That is the whole point. `remote-session-spaces.json` is **not a session list**. It records only the
folder grants a session was given *on this Mac*, so it is inherently per-machine. The sessions
themselves are server-side, and every Mac signed into the account fetches them.

**Demonstrated.** The session `Ji-su : Quicken Reconciliation - fix lots and cost basis` (remote,
last message 2026-09-05) appears on Ji-su *and* on Madoka. Its figures — Blackstone $188.34,
$640.56, 292.76225381 sh, 0.139 shares, 469.259 — are all present in
`blackstone_lp_basis_edit_2026-09-03.md`, `sarah_ira_differences_VERIFIED_2026-09-02.md` and
`bgig_zero_basis_lots_2026-08-31.md` in the shared folder. It wrote those files.

**The consequence is large: to move a workload's conversation between Macs, run it as a remote
session.** No tooling, no copying, nothing to build. Host-loop sessions are the ones that strand —
`MS Korea Copilot sales strategy` sat on Madoka with `hostLoopMode: true` and could never have
travelled. This retires the idea of mirroring the session store (3.3 GB on Madoka, 1.1 GB of it hot
append-only `audit.jsonl`), which was being seriously considered the same day.

`tandem` still earns its place — remote sessions do no file transfer, no md5 verification and no
ownership record. But its *rationale* is narrower than the docs claimed.

**How this was got wrong, three times in one day.** Each time, one store was checked, nothing was
found, and "nothing found" was reported as "nothing exists":

| Reported | Actually |
|---|---|
| `Newest event: none` | the event was there, dataless (finding 16) |
| `the files did not all arrive` | they arrived Aug 19; 2 of 19 were edited after |
| `0 Cowork sessions, ever` | 3 remote sessions — only `local_*.json` had been globbed |

Finding 7's lesson was "find the file that stores it before concluding it is impossible." The
sharper version: **find every file that stores it.** An absence is only evidence once you know you
searched the whole space — and a tool that reports absence should say which store it looked in.



## 18. A stalled iCloud Drive on the RECEIVING Mac looks exactly like a missing handoff

2026-10-30. Madoka sent Adobe Stock Plan to Ji-su; `send` verified every file `isUploaded = 1`.
Ji-su's `receive` waited 600 s and reported the newest event as Madoka's Aug 21 claim — so the
event was not dataless (finding 16), it was absent. The cause was Ji-su itself:

```
brctl status   client:needs-sync   sync:needs-sync-down|in-sync-down   last-sync:2026-10-29 15:57
```

Ten hours without a sync-down, beginning around a reboot, and not one file newer than the previous
day anywhere in the shared tree. Opening Finder › iCloud Drive restarted it within a minute
(`client:idle`, `has-synced-down`), the event arrived, and `receive` claimed the project.

The timeout's advice — check that the sender ran `send` — pointed at the one Mac that had done
everything right, the same misdirection finding 16 fixed for a dataless event. `receive` now
checks this Mac's drive after a minute of waiting and again at timeout: a client that is not
`idle` and has not synced down for 10 minutes is reported as stalled, with the Finder fix, and the
timeout names it as the likelier cause. `tandem check` shows the same line.

Two macOS 27 changes found on the way: `MobileMeAccounts` is now an empty plist, so the iCloud
account comes from `~/Library/Accounts/Accounts4.sqlite` instead; and `ji-su.local` intermittently
resolved to `127.0.0.1`, so ssh reached Madoka itself and correctly refused it as a changed host
key. Connecting by IP with `-o HostKeyAlias=ji-su.local` checks the right key either way.


## 19. A running profile can carry its own Dock icon — through a clone, not an edit

Every profile runs the one signed `/Applications/Claude.app`, so in the Dock and ⌘-Tab two open
profiles are identical. Editing the bundle's icon would break its signature, its updates and its
Keychain access. Measured 2026-10-31 on Claude 4.29.0, macOS 27:

| Step | Result |
|---|---|
| `cp -Rc Claude.app` (APFS clone), 615 MB | 0.16 s, **no disk used** |
| `codesign --verify` on the clone | valid |
| custom icon set as Finder's paste-icon does (`NSWorkspace setIcon:forFile:`) | adds `Icon\r` and Finder info at the bundle root |
| `codesign --verify` after that | **valid**; only `--strict` objects ("Finder information… not allowed") |
| `spctl -a -vv` | **accepted**, `source=Notarized Developer ID` |
| launched with `--user-data-dir` | the **Dock shows the badged icon** while it runs |
| `claude://` handler, before / after the clone registers | `/Applications/Claude.app` both times — LaunchServices prefers it |

Two details mattered. A custom icon is drawn as-is — macOS does not mask it as it masks an app's
own `.icns` — so the clone's icon is pre-rounded on Apple's grid (824 px body, 185 px corner). And
every "is Claude running" check matches argv[0] `…/Claude.app/Contents/MacOS/Claude`, split on
whitespace; naming each clone `Claude.app` under `~/.config/claude-tandem/runtimes/<id>/` — a path
with no spaces — made all of them see it with no code change. Confirmed with the clone running:
`tandem --profile <p>` refused to edit its `spaces.json`, and `tandem profile quit` found and quit it.

**Confirmed with a real second account, 2026-10-31.** Profile `Junipera` — desktop signed in to a
second Claude account, Claude Code to a Team account — opened through its clone with **no Keychain
prompt** for *Claude Safe Storage* (the key Electron encrypts login cookies with) and stayed signed
in: the clone carries Claude.app's exact signature, so the Keychain item's access rule accepts it.
The same run confirmed what the profiles design rested on: each profile's Claude Code login is its
own (`claude auth status` showed `agilecto@gmail.com` · Max for default and `al@junipera.io` · Team
for Junipera, both signed in at once), and `claude://` still opened `/Applications/Claude.app` with
the clone running. `--dock-icon` stays opt-in only because it is a choice, not a risk.

## 20. One Dock icon per profile is out of reach while Claude.app stays unmodified

**Measured 2026-11-01, on profile `Junipera`.** The goal: pin a profile's badged copy, so one Dock
icon both launches the profile and lights up while it runs, like any app. Two separate walls:

**A pinned copy, clicked, brings up the account that's already open.** Every copy of Claude has the
same bundle id, `com.anthropic.claudefordesktop`. With the default Claude running, `open -a` on the
stopped copy — what a Dock click does — started nothing and brought the running default Claude
forward. Only `open -n`, which the Dock never passes, starts a second instance. This is also why
pinning a running profile's icon ("Keep in Dock") later opens the default account.

**A copy that adds its own arguments is killed at launch.** The copy only becomes the profile when
it gets `--user-data-dir`, and nothing in an unmodified bundle can supply it: `LSEnvironment` lives
in the signed `Info.plist`, and `CLAUDE_USER_DATA_DIR` is ignored by signed builds (finding 19's
background). Moving the program to `Contents/MacOS/Claude.real` and putting a script in its place
— which would have left Anthropic's binary untouched — got it **SIGKILLed on start (exit 137)**, with
no window and no log line. Claude carries restricted entitlements (`keychain-access-groups`,
`com.apple.application-identifier` for team `Q6L2SF6YDW`), which macOS honours only when the binary
is the bundle's main executable under Anthropic's signature. Re-signing ad hoc would strip that
signature and fail the same way.

So the launcher in `~/Applications` stays: clicking it always opens the right profile, and a running
profile shows a second, lit icon beside it. The experiment was undone by `tandem profile app
Junipera --dock-icon`, which rebuilt a clone that passes `codesign --verify` again.

---

## 21. SwiftUI's `@State` needs Xcode on macOS 27 — the Command Line Tools can't expand it

**Measured 2026-11-02, Ji-su (Command Line Tools 27.2 only) against Madoka (Xcode).** Tandem 1.1.0's
app built on Madoka and failed on Ji-su with the same `swiftc` (Apple Swift 6.4.2):

```
error: external macro implementation type 'SwiftUIMacros.StateMacro' could not be found for macro 'State()';
       plugin for module 'SwiftUIMacros' not found
```

In the macOS 27 SDK `@State` is a macro. Its plugin, `libSwiftUIMacros.dylib`, is under
`Xcode.app/…/MacOSX.platform/Developer/usr/lib/swift/host/plugins/`; the Command Line Tools ship
`libObservationMacros` and `libSwiftMacros` but not that one. 1.0.0 had no `@State`, so it never hit it.

**Acted on in 1.1.1.** A small `@ViewState` property wrapper holds a `SwiftUI.State` directly, which is
what the macro expands to, and builds with either toolchain. Checked by compiling on Ji-su before
release, and by opening and closing a disclosure on Madoka. Rule for the app's sources: no SwiftUI
macros (`@State`, `@Entry`, `#Preview`); test a build with
`DEVELOPER_DIR=/Library/Developer/CommandLineTools`.

---

## 22. A handoff nobody received sits open for months — and then the manifest no longer fits

**Seen 2026-11-01.** *Quicken Reconciliation* was handed off Madoka → Ji-su on Aug 19 and never
received. Work carried on in it on Ji-su until Oct 23. Nothing recorded that: a Cowork session
works on the files but never writes a claim. On Nov 1 the folder held 60 files against the
manifest's 19, and 2 of the 19 had changed, so `receive` refused, correctly: *EDITED since it was
handed over — nothing was claimed*. It was the second time for this project (finding 17).

There are two honest ways out, and they mean different things:

| | What it records |
|---|---|
| `tandem send P --to <other>` from the Mac that did the work | a new manifest from today's files, then a verified receive on the other side |
| `tandem pickup P` on the Mac that did the work | a plain claim, with no file check — "it's here, and these files are the truth" |

Here the work had happened on Ji-su and it was to stay there, so `pickup` was the right one.

**Acted on in 1.1.0.** The ledger shows a send nobody has claimed in *In progress* as "never received
there", and the receiving Mac gets a notification when the handoff lands, so this gap shows up in a
day, not in months.

---

## 23. A changed host key at boot was another device, not the Mac

**Seen 2026-11-01.** Right after Ji-su booted, `ssh Ji-su.local` failed with *REMOTE HOST
IDENTIFICATION HAS CHANGED* and showed key `SHA256:GuRE…`. That key wasn't in `known_hosts` under
any name. Minutes later every address for Ji-su answered with the key on record (`SHA256:0W0W…`),
the one `/etc/ssh/ssh_host_ed25519_key.pub` on Ji-su has held since August 18. Before that, its
ports had refused SSH, file sharing and screen sharing alike.

So for a while a different device answered at Ji-su's address while Ji-su was coming up. Remote
Login on Ji-su had never been off. This is a different case from the *changed key* in
[troubleshooting](troubleshooting.md#reaching-your-other-mac): there a sleeping Mac's name resolved to
**this** Mac, so the key shown was this Mac's own. Check which key you're shown before you
conclude anything: `ssh-keygen -lf ~/.ssh/known_hosts | grep <fingerprint>`.

## 24. A Mac's card can be on the drive and still unreadable — keep the last one

**Seen 2026-11-02.** Madoka's Macs page showed Ji-su as *No card* while Ji-su's app was running
and had published a card a few minutes earlier. On Ji-su, `_handoff/presence/Ji-su/` held
`20261102T090725Z.json`. On Madoka the same folder was there and empty: Ji-su had written its new
card and deleted the old one, and iCloud had delivered the delete before the new file. A
dataless card does the same thing: it is listed but reads empty.

Either way the Mac had a card a minute ago and has one again a minute later. In between, the
ledger knew nothing about it and the page fell back to *known from handoffs*. That is the wrong
picture, and it was the first thing the window showed.

**Fix (1.1.2):** `tandem where` keeps the last card it read from each Mac in
`~/.config/claude-tandem/cards/<Mac>.json`, and uses it while the drive has nothing readable for
that Mac. Its age still comes from its own timestamp, so the page says *seen 6 min ago*, which
is true. A Mac that never published a card still shows as *No card*.

## 25. Claude keeps no lock per data folder — a second launch ran two instances on one

**Seen 2026-11-02.** The Dock showed two lit *Claude (Junipera)* icons. `ps` had two Claude
processes running the same badged copy with the same `--user-data-dir`: one started the day
before, one at 08:46, about when the launcher was pinned. There is no `SingletonLock` in the profile's data folder: Electron's
single-instance lock isn't in use, so nothing stops a second instance on the same folder. The
code had assumed the opposite.

`tandem profile desktop` starts Claude with `open -n` (it has to: without `-n`, macOS brings
forward whichever Claude is already running, finding 20). So every launch while the profile was
open — the launcher, the menu, the window — started another one. Two instances on one folder
each keep their own copy of `spaces.json` and settings in memory and write them back, so each
can undo the other's changes.

**Fix (1.1.2):** `desktop` looks for the profile's running instance first (`desktop_pid`) and,
if there is one, activates it by pid instead of launching. By pid, not `open -a`, since all
copies share one bundle id.

## 26. Migrate and receive dropped a project's other folders

**Found 2026-11-02, before it did any harm.** A Cowork project can have several folders. Portfolio
Management has its own folder plus two Google Drive folders, `My Drive/Finances/Portfolio
Management` and `My Drive/Financial`, and those hold the real files. `migrate` re-pointed the
project by setting its folders to the shared copy alone, and `project-import` (which `receive`
runs) did the same on the other Mac. Moving that project would have quietly cut both Google
Drive folders off it, on both Macs.

**Fix (1.1.2):**

- `migrate` now runs `project-repath … --replace <old>`, which swaps only the folder it moved.
- `project-import` keeps the exporter's other folders when the same path exists on this Mac and
  isn't a symlink. Google Drive mounts at the same path on both Macs when the same account is
  signed in. Any folder that's missing is named, not silently dropped.

## 27. A send without a brief wrote no ownership event, and said UPLOADED

**Seen 2026-11-02, sending Portfolio Management with `--no-doc`.** The send copied, exported and
uploaded everything, printed *UPLOADED*, and wrote no ownership event, so the other Mac had nothing
to receive. The engine call passed `"${docarg[@]}"`, an empty array with no brief, which macOS's
bash 3.2 treats as an unbound variable under `set -u`. The error went into a pipe through `sed`,
whose exit status nobody checked.

**Fix (1.1.3):** the empty-array-safe form `${docarg[@]+"${docarg[@]}"}`. The engine's exit status
is now checked, and the send stops with *the ownership event was not written* if it fails.

## 28. A receive's paused steps stayed paused after they were done

**Seen 2026-11-02 on Ji-su.** A receive with Claude open defers *Project defined here* and
*Memory merged*. A separate settle finishes them once Claude quits, but the receive's row in
Handoffs kept showing them paused after the work was done.

**Fix (1.1.3):** `tandem settle` reports its steps. The app marks a receive's paused steps done
once nothing for that project is left settling, whoever ran the settle.

## 29. Claude's updater relaunched a Dock copy on the default account

**Seen 2026-11-05 on Madoka, and earlier on 2026-11-03.** The badged *Claude (Junipera)* window
showed the Personal account. Its process was the Junipera Dock copy
(`~/.config/claude-tandem/runtimes/Junipera/Claude.app`) with no arguments at all. Without
`--user-data-dir` it had opened the default data folder, the one the regular Claude.app had
open too.

Claude's updater (Squirrel's ShipIt) treats the copy as an ordinary install.
`ShipItState.plist` named the copy as its `targetBundleURL`. The log showed it replacing the
copy at 11:36:27 and launching it a second later, with no arguments, so with no
`--user-data-dir` and no `CLAUDE_CONFIG_DIR`. The copy was then a newer Claude (4.23118) than
`/Applications/Claude.app` (4.16336). Opening the profile from its launcher would have rebuilt
the copy and deleted the bundle under the running process.

Stopping the updater would mean a read-only copy. Claude would then report a failed update in
that window over and over, so Tandem repairs the result instead.

**Fix (1.1.5):**

- `tandem profile repair` finds a copy running without `--user-data-dir`, quits it the way ⌘Q
  does, and opens it again as its profile, which also rebuilds the copy from Claude.app.
- The menu-bar app runs `repair` whenever a copy launches, and says so in a notification.
- `desktop` repairs first, a copy is never rebuilt while anything runs from it, and
  `tandem profile doctor` reports a stray copy.

---

## 30. A profile has no projects list until its first project

**Seen 2026-11-09, moving VLOG Research to Junipera on Ji-su.** The receive verified every file and
then stopped: Junipera had no `spaces.json` to add the project to. Claude writes that file, in
`local-agent-mode-sessions/<account>/<org>/`, only when the profile makes its first project, so a
new profile that has only chatted has the account folder and nothing in it. Junipera on Madoka was
the same.

**Fix (1.1.6):** `project-import` starts the list, `{"spaces":[]}`, in the account's one org folder
and says *first project in this profile — started its projects list*. With no org folder yet (the
profile was never signed in to a task) it stops and asks you to start one task in that Claude first.

---

## 31. A project carries a link to claude.ai — in the account that made it

**Seen 2026-11-09 on Ji-su.** VLOG Research arrived in Junipera verified and claimed, and the Macs
page said Junipera held it, but Junipera's Claude didn't list it under **Projects**. Its entry in
`spaces.json` was intact except for one field the export had copied as it was: `migration`, with
`stage: complete` and the `projectUuid` of a project on claude.ai in the **Personal** account.

Claude's renderer links each local project to a project on claude.ai in its own account and records
how far it got (`not_started` through `complete`). A record pointing into another account isn't
redone, and the project stays out of the list. Removing the record, with that profile's Claude quit,
was enough: within a minute of opening, Claude made a project in Junipera's account and wrote a new
record with its own `projectUuid`, at `complete`.

**Fix (1.2.2):** `project-export` records the account and org it came from; `project-import` drops
the `migration` record when they differ from the receiving profile's, and says *from another
account: Claude makes it a project in this one when it opens*. Between profiles on the same account
(Personal on Madoka and Personal on Ji-su) the record is kept, since it already points at the right
place.

---

## 32. Only the active app can hand over activation — and nothing opens a local project

**Seen 2026-11-09.** *Open in Claude* on Ji-su did nothing visible for Junipera: Claude stayed
behind. Since macOS 14, activation is cooperative. An app can bring another forward only while it is
itself active, by yielding to it first. The app had asked a helper process to do it, and macOS
ignored the helper. Every profile runs the same `/Applications/Claude.app`, so `open -a` could pick
the wrong one.

Claude's URL scheme has no way to open a local project: `claude://` takes `cowork/new` with a
folder, a shared artifact, `code/…` and `claude.ai/new`, and nothing else.

**Fix (1.2.0):** the app yields to the profile's own running process (`NSApp.yieldActivation(to:)`,
then `activate`), and posts a notification saying where the project is: under **Projects** in
Claude's sidebar, with the brief on the clipboard.

**Seen again 2026-11-14 on Madoka**, for a different reason. Junipera's Claude was running with its
window closed. Activation brings an app forward but doesn't show a closed window; only a Dock click
does, by sending the app a *reopen* Apple Event (`aevt/rapp`). `open -a` sends one, but to whichever
instance LaunchServices picks, and every profile runs the same bundle. The same receive offered
**Open in Claude** while defining the project still waited for Claude to quit, so even a Claude in
front wouldn't have listed it.

**Fix (1.3.1):** the app sends the reopen event to the profile's own process, then activates it. It
needs no Automation permission: reopen is one of the events every app must handle. A receive with
steps waiting on Claude offers **Quit Claude and Finish** instead, which quits Claude, finishes the
receive, and opens Claude again with the project in it.

The profile's own Dock icon (the `Claude (Junipera)` launcher that `tandem profile app` makes) had
the same gap: with Claude already running, `tandem profile desktop` only activated it, so a click on
that icon showed nothing once the window was closed or minimized. **Fix (1.3.2):** `tandem profile
desktop` sends the same reopen event before activating. Tested on Madoka with the window closed and
with it minimized, Personal's Claude in front each time: Junipera's window came back both times.

**Wrong, as of 2026-12 (1.6.0):** Claude does open a project from a link:
`claude://claude.ai/space/<id>` for a local project and `claude://claude.ai/project/<uuid>` for a
claude.ai one. `tandem open P` sends it to the copy of Claude the profile runs from, since every
copy shares Claude's app id, and Open in Claude uses it. Claude now also moves a local project to
claude.ai by itself a few minutes after first seeing it, so the claude.ai link is used once
`spaces.json` records that move. If the link doesn't take, the app falls back to the 1.2.0
behaviour: bring Claude forward and say where the project is.

---

## 33. `IFS=$'\t' read` collapses empty fields

**Seen 2026-11-09:** a claim's note read **1** in the history. The engine printed a project's state
as tab-separated fields and read them back with `IFS=$'\t' read`. Tab is whitespace to `read`, so a
run of tabs counts as one: with an empty note, every later field moved left, and the event count
landed in the note. `tandem status` showed *( events)* for the same reason.

**Fix (1.2.1, engine v9):** fields are joined with the unit separator `\x1f`, which isn't whitespace,
in the engine and in `bin/tandem`. The ledger also reads a claim's note and brief from the handoff it
answers, so claims recorded by v8 show correctly too.

---

## 34. A project renamed on claude.ai keeps its old name on the Mac

**Seen 2026-11-14 on Madoka.** Personal's Claude listed **Travel Planning and Hacking** under
Projects; Tandem listed no such project, only **Travel Hacking**. They were one project. It was made
in the Claude app on May 31 as *Travel Hacking*, Claude linked it to a claude.ai project on
September 25 ([finding 31](#31-a-project-carries-a-link-to-claudeai--in-the-account-that-made-it)),
and it was renamed on claude.ai on October 31. Claude shows the claude.ai name; its `spaces.json`
still had the old one, and that file is all Tandem reads.

Tandem can't ask claude.ai, but Claude keeps the web app's query cache in IndexedDB, under
`IndexedDB/https_claude.ai_0.indexeddb.blob/`: one large value holding every project the app has
fetched, with its uuid and name. The file is Chromium's IndexedDB envelope (`FF 11 02`: version, then
Snappy) around a V8-serialized object, so a Snappy decoder and a scan for a `uuid` property beside a
`name` property find them. A project's full record (it has `updated_at`) wins over a copy embedded
in a conversation. It's not a documented format: when it changes, Tandem finds no names and every
project keeps its own.

**Fix (1.3.1):** the ledger reads the claude.ai name of every linked project
(`migration.projectUuid`), keeping only those in `~/.config/claude-tandem/cloud-names/` until the
cache file changes. `tandem where` and the app's Projects page show the claude.ai name beside the
old one, and `tandem names --fix`, or **Use the Name from Claude** in the app, writes it into
`spaces.json` with that profile's Claude quit. Claude kept the new name when it opened again. A
shared project's name is also its folder on the drive and its name on the other Mac, so for one of
those Tandem only says so.

**Seen again 2026-11-16:** the grid still left out Personal's **Photography**, **Japanese**,
**Korean**, **Viral Video Market** and five more, all made on claude.ai and never on a Mac. The
grid had skipped those by design, on the grounds that Tandem couldn't read claude.ai. The same
cached value has every project's full record, though: a project's object is `uuid`, `name`, then
`type`, `subtype`, `is_private`, `is_starred`, `is_starter_project`, … `archived_at`, which tells it
apart from a conversation's embedded copy (no `type`) and marks archived ones.

**Fix (1.3.3):** the ledger lists each profile's live claude.ai projects (not archived, not the
starter project) that no local project links to, and drops any with the name of a project some Mac
keeps for that profile, such as one only on Ji-su. The list, uuids and names only, is kept in
`~/.config/claude-tandem/cloud-projects/` until the cache file changes. `tandem where` prints them
under *Only on claude.ai*, and the Projects page has an **On claude.ai** section with a cloud in
every column of that profile. They can't be dragged: their files and chats stay with the account.
The list is as of when that Claude last loaded its projects.

## 35. A project made on claude.ai can't be moved to another account — Tandem won't use Claude's sign-in

**Seen 2026-11-16 and 2026-11-17 on Madoka**, after 1.3.3 started listing projects that exist only
on claude.ai ([finding 34](#34-a-project-renamed-on-claudeai-keeps-its-old-name-on-the-mac)). The
next ask was to drag one, Personal's **Photography**, to Junipera, which is another account.

Between Macs nothing needs doing: claude.ai shows the project on every Mac signed in to that account.
Between accounts there is nothing on the Mac to copy. Claude's cache holds each project's uuid,
name and flags, but not its instructions, its knowledge files or its chats. Those are only on
claude.ai, and only the account that owns the project can read them.

Reading them means calling claude.ai as that account. Claude's app holds a signed-in session for
it, and Tandem could take it, but **Tandem doesn't read, decrypt or reuse Claude's OAuth tokens or
cookies, and won't.** That would mean pulling credentials out of another app's storage, calling an
API that isn't documented for third parties, and holding a login that can do far more than read one
project. This is a public project, and a tool that quietly does that with your account is not one
you should have to trust. The other ways into the running app are closed too. Claude's app checks
for `--remote-debugging-port` and `--remote-debugging-pipe` and treats them as unsafe, and its
Electron fuses turn off `RunAsNode` and the Node inspector and enforce asar integrity.

Making it a local project first doesn't work any more. Linking a folder to a claude.ai project
(*Context › Add* in today's Claude) is kept on claude.ai and adds nothing to `spaces.json`. The
older behaviour, where a linked folder turned the project into a local one Tandem can hand off, is
gone. Photography had a folder linked and was watched for 30 minutes with no change.

**What Tandem does (1.3.3):** it lists these projects under **On claude.ai** (from 1.6.5 one band
with a cloud across the profile's Mac columns on the Projects page, *Only on claude.ai* in
`tandem where`) so the grid is complete, and doesn't offer to move them.

**Workarounds.** All of these are clunky and all of them are manual, so treat them as a last resort.
None of them moves the project's chats.

- **By hand in Claude.** Open the project in the profile that owns it, copy its instructions and
  download its knowledge files. Open the other profile, make a new project, paste the instructions
  and add the files. This is the most reliable way.
- **In a browser.** The same steps on claude.ai, signed in as the owning account, then signed out
  and in again as the other (a private window keeps the two apart). A browser agent such as Claude
  in Chrome can do the copying, but only for whichever account the browser is signed in to, so
  someone still signs in twice.
- **claude.ai's data export.** *Settings › Privacy › Export data* in the owning account sends a
  download link by email. You still make the project in the other account and add its files
  yourself, and you wait for the email.
- **Start it on a Mac next time.** A project made in the Claude app with a folder is a local
  project, and Tandem can move that one between profiles and Macs.

**Tried in December 2026: the browser route, end to end.** Ten Personal projects were copied to Junipera
with Claude in Chrome, signed in to one account at a time. Instructions, descriptions, Markdown
knowledge files and the project memory panel came across as text; each chat came across as a full
Markdown transcript among the new project's files; a synced Google Doc had to be linked again, and a folder linked
from the Mac had to be linked again from the receiving account's Claude app. Two went into
projects of the same name that Junipera already had. Each original was archived once its copy was
checked. It needed the user only to sign in to each account. It's the
workaround to reach for, and 1.6.6 links it from the app: [Moving claude.ai projects](moving-claude-ai-projects.md).

## 36. Chrome keeps a helper running from the Dock copy — and repair waited on it forever

**Seen 2026-11-18 on Ji-su.** Clicking Junipera showed the Personal account. Claude's log has the
sequence. At 16:20:24 Junipera's Claude, running from its Dock copy, installed an update by itself
after sitting idle (`[stealth-update] Triggering stealth update after idle timeout`) and relaunched
the copy with no arguments ([finding 29](#29-claudes-updater-relaunched-a-dock-copy-on-the-default-account)).
At 16:20:28 the copy came back on the default folder, Personal's: no `userData relocated` line, and
*Another instance (pid 84180) owns the running-instance sentinel*, which is Personal's Claude. The
menu bar app's repair quit it at 16:20:31, as designed, and then never reopened it as Junipera. The
next Junipera launch was the next day, by hand.

Repair waits until nothing runs from the copy before it reopens it, and something always did:
`Contents/Helpers/chrome-native-host`, started by Chrome on Nov 18 at 10:14 and still running.
Claude writes Chrome's native-messaging manifest
(`NativeMessagingHosts/com.anthropic.claude_browser_extension.json`) to point at its own bundle,
so a Dock copy that opens takes it over. On both Macs it points into
`runtimes/Junipera/Claude.app`. Chrome then runs the Claude in Chrome bridge from the copy and keeps
it alive for as long as Chrome runs. Crashpad's `chrome_crashpad_handler` outlives its app the same
way: one was still running on Madoka from a copy that was no longer open. So `runtime_busy` stayed
true, repair gave up after 15 s with *still open after 15s*, and the profile stayed closed.

**Fix (1.3.4):** `runtime_busy` ignores those two. Neither is Claude, and neither stops a rebuild:
a running process keeps its open files, and the clone puts the same paths back.

The manifest itself is left alone. Claude rewrites it whenever an instance opens, so the copy that
opened last owns the Chrome bridge. Turning a profile's Dock icon off deletes its copy, and Claude in
Chrome then can't start its helper until another Claude has opened and written the manifest again.

## 37. After a Claude update, the launcher opened plain Claude — it couldn't draw the badge

**Seen 2026-11-24 on Ji-su** (Homebrew install, 1.3.4). The **Claude (Junipera)** launcher opened the
right account, but in a second, unbadged Claude icon, not the badged one.

When Claude has updated since a profile's Dock copy was made, `desktop` rebuilds the copy before it
opens it, and it did that by running all of `app <p>`. That also rebuilds the launcher and draws both
icons with Pillow. A launcher runs `tandem-profile` itself, not Homebrew's `tandem` wrapper, so it
gets launchd's PATH: `python3` is `/usr/bin/python3`, which has no Pillow on either Mac. Drawing
failed, the copy wasn't rebuilt, and `desktop` fell back to opening `/Applications/Claude.app`
with the profile: the right account, in Claude's own icon. With Homebrew, the Python that has Pillow
is on the PATH only through the wrapper.

**Fix (1.3.5):** `desktop` rebuilds only the copy, from the `runtimes/<p>/icon.icns` drawn when the
Dock icon was turned on. A clone and an icon set need no Python. `app <p>` now also builds the
launcher to run with the PATH it was built under, so a launcher made from a terminal or the app
finds the same `python3`. Launchers built before 1.3.5 keep launchd's PATH until `tandem profile app
<p>` rebuilds them, but the first change already covers them.

## 38. Claude's updater updated a profile's Dock copy in place, and the badge went with it

**Seen 2026-12-03 on Ji-su** (1.3.5). Clicking the pinned **Claude (Junipera)** launcher opened
Junipera in a second Dock icon showing plain Claude, with no badge. Two icons is expected (see
"Pin the launcher" in profiles.md); the missing badge wasn't.

Squirrel updates the bundle it runs from. Running inside the Junipera copy, it updated
`~/.config/claude-tandem/runtimes/Junipera/Claude.app` itself three times (ShipIt_stderr.log:
2026-12-01 16:01 and 16:13, 2026-12-02 00:22), each time swapping in a fresh bundle without the
`Icon\r` file that carries the badge. The copy's version then matched `/Applications/Claude.app`,
so `runtime_current` called it up to date and nothing rebuilt it.

The badge can't be put back on a copy that has run. macOS App Management lets nothing but Claude's
own updater write inside it: `setIconForFile` returns `false` (the old code ignored that, because
osascript still exits 0), and even `touch` inside the bundle gets "Operation not permitted". The
same call on a fresh clone that never ran succeeds.

**Fix (1.3.6):** `runtime_current` also requires the `Icon\r` file, so `desktop` rebuilds an
unbadged copy (delete, clone, set the icon) the next time the profile opens while it isn't running.
`make_runtime` now checks the icon call's result. A copy that is running keeps the plain icon until
the profile is quit and reopened.


## 39. Quit could match the wrong profile, and a failed import reported success

**Reported 2026-11-16 by [@alejandrosml](https://github.com/alejandrosml) in
[issue #1](https://github.com/altsang/claude-tandem/issues/1)** (reviewing 1.3.2), and still
present in 1.3.6. Three cases, each reproduced by `tests/run.sh` before the fix:

1. **A profile matched by prefix.** `desktop_pid` and `claude_running` looked for
   `--user-data-dir=…/Claude-work` with awk's `index()`, a substring test, and `…/Claude-work2`
   starts with that. With only *work2* open, `tandem profile quit work` would have quit it, and
   edits to *work*'s projects list would have been refused because "Claude is running".
2. **A failed import said it worked.** The script runs `set -uo pipefail` without `-e`, and nothing
   checked the Python step's exit. A malformed export made Python fail, then the three lines after
   it printed "Relaunch Claude. The project appears…" and the command exited 0. The same unchecked
   exit hid "no local project named …" in `hold`, `release`, `project-repath` and the hold sweep.
3. **The backup wasn't checked, and the list was emptied before being written.** `cp` to the
   `.bak-` file could fail and the edit went ahead anyway. Python then wrote with
   `json.dump(d, open(dst, "w"))`, which truncates first, so a failure mid-write could leave the
   projects list damaged with no backup.

**Fix (1.3.7):** the match now needs the whole argument: the data folder followed by a space or the
end of the line (profile names can't contain spaces). In all five commands that edit the projects
list, a failed backup or Python step stops with an error that says the list was not changed. Each
write goes to `spaces.json.tmp` and is swapped in with `os.replace`, so the old list stays whole
until the new one is complete. `tests/run.sh` covers all three (18 checks, 8 of which fail on 1.3.6),
and runs on every push.


## 40. Tandem downgraded a profile's copy that Claude's updater had updated, so it updated again

**Seen 2026-12-05 to 12-10 on Madoka** (1.4.1). Junipera restarted by itself several times a day.
ShipIt's log shows Claude's updater, running inside Junipera's copy, installing into the copy and
relaunching it about 20 times in six days, while `/Applications/Claude.app` stayed on 18.35363.2.
The update waiting in ShipIt's cache was 19.9903.1.

Each cycle went like this:

1. The copy's updater installed the newest Claude into the copy and relaunched it with no profile.
2. The menu bar app's repair quit it and reopened Junipera (finding 29).
3. `runtime_current` counted only a copy at exactly Claude.app's version as current. 19.9903.1 isn't
   18.35363.2, so `desktop` rebuilt the copy from Claude.app: a downgrade.
4. The downgraded copy's updater fetched 19.9903.1 again and installed it when idle. Back to 1.

Claude.app and its copies share one bundle id and one ShipIt cache, so the copy's repeated installs
also kept Madoka's own Claude.app from taking its update.

`disableAutoUpdates` can't help: it's a machine-wide policy, read under the shared bundle id, so it
would stop Claude.app updating too.

**Fix (1.4.2):** a copy at least as new as Claude.app is current. When a copy needs rebuilding (no
badge, or older than Claude.app), it's cloned from whichever of the two is newer. A fresh clone of a
copy that has run takes the icon, even where the copy itself refuses writes (finding 38). The new
copy is built beside the old one and swapped in only once its icon and signature check out.

Junipera still restarts once when its updater installs a new Claude, as the default Claude does: the
updater relaunches the copy without its profile, and repair reopens it as Junipera.

---

## Two commands that caused damage during development

Both were recovered in full, but neither should be repeated.

**`brctl evict <path>`** executes immediately and takes no confirmation. It was run inside a loop
probing which `brctl` subcommands exist, and evicted the entire iCloud Drive. `brctl --help` lists
only `diagnose` and `log`, but the other verbs exist and *run*.

**`find … -name '* 2*' -delete`** to clean conflict copies. That glob matches real filenames
containing a space followed by `2` — it destroyed `GS Vintage VII 2023 Exchanges.qif` on both Macs
(matched on "2023"). Recovered only because a pre-migration backup existed.

Match `* 2.*` and `* 2`, inspect the list, and remove by exact path. `coworkctl conflicts` therefore
only **reports**; it never deletes.
