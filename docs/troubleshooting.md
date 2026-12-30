# Troubleshooting

Most of these fail *silently*: nothing errors, things just look fine and aren't. The measurements behind each are in [findings.md](findings.md).

- [Installing](#installing)
- [Profiles](#profiles)
- [Handoffs](#handoffs)
- [Reaching your other Mac](#reaching-your-other-mac)
- [Two commands never to run](#two-commands-never-to-run)

---

## Installing

| Symptom | Cause | Fix |
|---|---|---|
| `tandem: command not found` after `brew install` | Homebrew's `bin` isn't on your `PATH` | add `eval "$(/opt/homebrew/bin/brew shellenv)"` to `~/.zprofile`, then open a new terminal |
| `tandem` runs an older copy than you expect | a clone's `bin/` comes before Homebrew on your `PATH` | `which -a tandem` lists them in order; drop the clone from `PATH`, or run it as `./bin/tandem` |
| `tandem menubar`: *swiftc not found* | the Command Line Tools aren't installed | `xcode-select --install`, then `tandem menubar` again |
| `tandem menubar`: *swiftc failed*, with *plugin for module 'SwiftUIMacros' not found* | Tandem 1.1.0 on a Mac with only the Command Line Tools: in the macOS 27 SDK, SwiftUI's `@State` needs a plugin that ships only with Xcode ([finding 21](findings.md#21-swiftuis-state-needs-xcode-on-macos-27--the-command-line-tools-cant-expand-it)) | `brew upgrade claude-tandem` (1.1.1 or later), then `tandem menubar` |
| The app still shows the old menu (Sync, Run Doctor, New Profile…) after an upgrade | the app is rebuilt by `tandem menubar`, not by `brew upgrade`; or an older `tandem menubar` (a clone, a playbook) rebuilt it from older sources | `tandem menubar` from the version you want; `tandem version` and the app's version should match |
| The app's menus do nothing after you delete the clone it was built from | the app runs the `tandem` it was built with | `tandem menubar` from the copy you use now: it sees the install moved and rebuilds |
| Drawing a badge fails with *No module named PIL* (from a clone) | the `python3` on your `PATH` has no Pillow; the Homebrew install brings its own | `python3 -m pip install --user Pillow`, or install with Homebrew |

## Profiles

| Symptom | Cause | Fix |
|---|---|---|
| A new profile's Code tab is empty, though you've used that account before | you used it in your **regular** Claude before it had a profile; the work is still there | the profile's page › Earlier sessions › **Bring Them In…** (or the menu bar › profile › **Bring In Earlier Sessions…**), or `tandem profile adopt P` |
| A new profile signed in as an account you already use | claude.ai signed it into whichever account the browser already had | in that profile, sign out and sign in again, from a **private browser window** |
| `claude @work`: *not signed in*, though you signed in | `CLAUDE_CONFIG_DIR` set for `default`: even pointing at `~/.claude`, Claude Code looks for a different Keychain item | run `default` with it unset. `tandem profile code` and the `claude @` hook do this |
| A profile's icon pinned in the Dock opens your **default** account | it was pinned with *Keep in Dock* while running; that pins a copy of Claude with no profile, and clicking it brings forward the Claude already open | remove it from the Dock, then drag `~/Applications/Claude (P).app` there instead (⌘⇧G › `~/Applications` in Finder) |
| A profile's **badged** window shows your **default** account | Claude's updater updated the profile's Dock copy and relaunched it without its profile ([finding 29](findings.md#29-claudes-updater-relaunched-a-dock-copy-on-the-default-account)) | from 1.1.5 Claude Tandem puts it back by itself and says so in a notification. By hand: `tandem profile repair` |
| A profile's Dock icon showed your **default** account for a moment, then the profile stayed closed | Claude's updater relaunched its Dock copy without the profile; repair quit it, then waited for the copy to empty, but Chrome keeps the Claude in Chrome helper running from that copy ([finding 36](findings.md#36-chrome-keeps-a-helper-running-from-the-dock-copy--and-repair-waited-on-it-forever)) | fixed in 1.3.4. Before that, open the profile again from its launcher |
| **Two** lit icons for the same profile | before 1.1.2, opening a profile that was already open started a second instance on the same data folder ([finding 25](findings.md#25-claude-keeps-no-lock-per-data-folder--a-second-launch-ran-two-instances-on-one)) | quit one: Claude › Quit in the window you don't need. From 1.1.2 a second launch brings the open one forward |
| A pinned profile launcher opens a **second** icon instead of lighting up | expected: the launcher starts the profile, and the running app is a separate copy of Claude | nothing to fix. One icon for both isn't possible without modifying Claude.app ([finding 20](findings.md)) |
| A profile's launcher opens the right account, but in a plain **Claude** icon instead of its badged one | Claude had updated, and the launcher couldn't rebuild the badged copy: it ran without the Python that has Pillow ([finding 37](findings.md#37-after-a-claude-update-the-launcher-opened-plain-claude--it-couldnt-draw-the-badge)) | fixed in 1.3.5. Before that: quit that profile, run `tandem profile app P` in a terminal, and open it again |
| A running profile's Dock icon is plain **Claude**, without its badge, though the launcher has one | Claude's updater updated the profile's badged copy in place and dropped its icon ([finding 38](findings.md#38-claudes-updater-updated-a-profiles-dock-copy-in-place-and-the-badge-went-with-it)) | fixed in 1.3.6: quit that profile and open it again from its launcher, which rebuilds the copy |
| A profile with a Dock icon restarts by itself several times a day, and Claude.app doesn't update | Tandem rebuilt the profile's copy from an older Claude.app after Claude's updater had updated the copy, so the updater installed again and relaunched it ([finding 40](findings.md#40-tandem-downgraded-a-profiles-copy-that-claudes-updater-had-updated-so-it-updated-again)) | fixed in 1.4.2. One restart per new Claude version is still expected, as with the default Claude |
| Receiving a project you just shared says it was **EDITED since it was handed over**, though nobody touched it | The share was still copying a large project into the shared folder when it was sent, so the handoff listed a half-copied folder | fixed in 1.5.2: a share copies into a hidden folder and holds the project's lock until every file checks out. For a handoff sent before that, send it again: `tandem send "P" --to SIDE --no-doc` |
| Sending a project sits on *verifying the upload* for 15 minutes, a few files short of 100% | The project has lock files that Office (`~$name.xlsx`) or LibreOffice (`.~lock.name.xlsx#`) left beside a document, and iCloud never uploads those | fixed in 1.6.1: handoffs leave them out, and a receive ignores them in a handoff sent earlier |
| Receiving times out with *the files did not all arrive* though every file is there | The project has an empty (0-byte) file, which never takes up disk space, so the receive never counted it as arrived | fixed in 1.6.2: click Receive again |
| Receiving for one profile fails with *no handoff to Madoka arrived* (the Mac's name without the profile) | The app ran the receive as the default profile, because it hadn't matched the handoff's side to a loaded profile | fixed in 1.6.3: the side's own profile name is used; click Receive again |
| `tandem receive` (or the app's **Receive**) stops with "Claude.app … changed something Tandem relies on, so nothing was changed" | Claude updated, and it no longer keeps its project list, memory or sign-in where Tandem expects. Nothing was claimed or written | run `tandem doctor` to see what moved, and check for a newer Tandem. Since 1.4.1 a handoff waits on the same check as opening a profile |
| Quitting one profile quit another whose name starts the same (*work* and *work2*), or edits were refused as "Claude is running" when only the other was open | the profile was matched by prefix ([finding 39](findings.md#39-quit-could-match-the-wrong-profile-and-a-failed-import-reported-success)) | fixed in 1.3.7 |
| Two open profiles look identical in the Dock and ⌘-Tab | they all run the one Claude.app | `tandem profile app P --dock-icon`, then reopen it; or tell them apart in the menu bar |
| `tandem profile list` shows `QUIT+REOPEN` | another profile's app installed a Claude update; this one still runs the replaced code | quit and reopen it: menu bar or the profile's page › Quit and Reopen, or `tandem profile quit P` then `desktop P` |
| `desktop` refuses: *changed something profiles rely on* | a Claude update moved something profiles depend on | `tandem profile doctor` names it; don't work around it, because the next profile might open the wrong account's data |
| `rename` refused: *already profile …* | the name is another profile's id or name | pick another; ids always win over names |
| A profile's badge isn't in the Dock while it runs | `--dock-icon` is off, or the profile was already open when you turned it on | turn it on (the profile's page › Dock, or `tandem profile app P --dock-icon`) and reopen; `tandem profile doctor` flags a Dock copy older than Claude |
| Badges are blank or plain | `python3` without Pillow, typically from an app launched at login without your `PATH` | `pip install Pillow` for the `python3` on your `PATH`, then rebuild `tandem menubar --rebuild` so it records that `PATH` |
| `claude://` sign-in links open a profile's Dock copy | macOS chose a copy as the link handler (not seen so far: it prefers `/Applications`) | `tandem profile doctor` detects it and prints the `lsregister -f` line that fixes it |

---

## Handoffs

| Symptom | Cause | Fix |
|---|---|---|
| *"is not inside a folder connected to Cowork"*, though the folder looks attached | the project is linked to a **symlink** | `tandem check`, then, with Claude quit: `tandem project-repath P "$(tandem path P)"` |
| A file reads empty, no error | it's *dataless*: listed at full size, contents still in the cloud | read it again; `tandem materialize`. `du` and `.icloud` checks can't see this |
| `receive` waits, then times out, though `send` said UPLOADED | **this** Mac's iCloud Drive stopped pulling, seen after a reboot (`brctl status`: `client:needs-sync`) | open **Finder › iCloud Drive** and re-run `receive`. `receive` and `check` now flag a stalled drive |
| `project-import` said "Relaunch Claude", but the project never appeared | the export was malformed and the failure was masked ([finding 39](findings.md#39-quit-could-match-the-wrong-profile-and-a-failed-import-reported-success)) | fixed in 1.3.7: it now stops with an error and leaves the list as it was. Re-export on the other Mac |
| `send` waits its full 15 minutes for the upload, though the files look uploaded | the project has lock files that Office (`~$name.xlsx`) or LibreOffice (`.~lock.name#`) leave beside an open document, and iCloud never uploads them | fixed in 1.6.1: they're left out of a handoff, and a receive ignores them in one sent earlier |
| `receive` times out though every file is there; one of them is empty | an empty file takes no disk blocks, so the check that a file had downloaded never counted it | fixed in 1.6.2 |
| A receive for another profile (`Madoka@work`) waits 15 minutes and fails, from the app | the app ran it as the default profile, which waited for a handoff addressed to `Madoka` | fixed in 1.6.3 |
| `receive` refuses a project as *EDITED*, right after it was shared; files are missing or one of rsync's temporary files is in it | a share copied straight into the shared tree, so a large project was sent half-copied | fixed in 1.5.2: a share copies to a hidden folder, checks every file, and only then puts it in place. Share it again, then send |
| `receive` times out: *Newest event: none* or an old one | the handoff hasn't reached this Mac, or `send` addressed a different side | `tandem status` on the sender; check `--to` matches this side exactly (`Madoka`, `Madoka@work`) |
| `receive`: *has been EDITED since it was handed over* | work continued here (e.g. in a Claude session) without a `receive` ever recording the claim | nothing is wrong with the data. Send it from the side that did the work, which writes a fresh manifest. If it should simply stay where it is, `tandem pickup P` records the claim without the file check ([finding 22](findings.md#22-a-handoff-nobody-received-sits-open-for-months--and-then-the-manifest-no-longer-fits)) |
| `receive` reports a memory **clash** | the same memory changed on both sides while each held the project | compare `name.md` (kept) with `name.from-<Mac>.md` (parked, unindexed); keep one, delete the other by exact path |
| Memory didn't come across | Claude was open when you received | quit Claude, then `tandem memory-install P --merge` |
| `send` refuses: no handoff document | it ships the newest `HANDOFF*.md`, and there isn't one | run `/handoff` in the session; `--no-doc` for a first move |
| `send` warns the document is older than the last handoff | the newest `HANDOFF*.md` is from an earlier round | run `/handoff` again unless nothing has changed since |
| *Claude is running. Quit it first* | Tandem won't write a project list while that profile's app could overwrite it from memory | quit that profile's Claude (`tandem profile quit P`) and re-run |
| `name 2.ext` files appearing | two places wrote to one synced path | `tandem conflicts` (it only reports); remove by exact path, **never** by pattern |
| A Claude session says the project has no `.handoff` folder | delivered upstream but never listed on this Mac, and a sandboxed session can't make the drive deliver | `tandem receive P`: its wait lists the whole folder chain, which is what makes iCloud hand it over |
| The other Mac shows **no card** on the Macs page (`tandem where`: *publishes no card*) | it runs Tandem older than 1.1.0, or neither the app nor `tandem watch` is running there | `brew upgrade claude-tandem` and `tandem menubar` on that Mac, and turn on Open at Login in its Settings. The first card arrives a minute or two later, at iCloud's pace |
| A Mac flips to **No card** for a minute, then comes back | its new card was written but hasn't downloaded here yet ([finding 24](findings.md#24-a-macs-card-can-be-on-the-drive-and-still-unreadable--keep-the-last-one)) | nothing, from 1.1.2: the Macs page keeps showing its last card, with its real age |
| A handoff arrives but no notification shows | the app isn't running, or notifications are off for it | turn on Open at Login; System Settings › Notifications › Claude Tandem. The Inbox lists it either way |
| A send stays in *In progress* as "never received there" | the other Mac never ran `receive`, often because it was asleep or on an older Tandem | wake it; with 1.1.0+ and the app running it's offered there. Otherwise `tandem receive P` on that Mac |
| A project received into **another account** isn't under **Projects** in that account's Claude | it was received before 1.2.2, and kept the sending account's link to claude.ai ([finding 31](findings.md#31-a-project-carries-a-link-to-claudeai--in-the-account-that-made-it)) | from 1.2.2 `receive` leaves that link behind. For one received earlier: quit that profile's Claude, back up its `spaces.json`, delete the project's `"migration"` field, and open Claude again. It makes its own within a minute |
| A project is in Claude under one name and in Tandem under another | it was renamed on claude.ai; Claude shows that name, but keeps the old one in `spaces.json` ([finding 34](findings.md#34-a-project-renamed-on-claudeai-keeps-its-old-name-on-the-mac)) | select it on the Projects page and click **Use the Name from Claude**, or run `tandem names --fix`. Either quits that profile's Claude for a moment. Tandem sees a new name once Claude has fetched it, so open the project in Claude first if Tandem doesn't |
| A project under **On claude.ai** won't drag to another profile | it exists only on claude.ai, so its instructions, files and chats are with that account, and Tandem won't sign in to claude.ai with Claude's saved login to read them ([finding 35](findings.md#35-a-project-made-on-claudeai-cant-be-moved-to-another-account--tandem-wont-use-claudes-sign-in)) | between Macs it needs nothing: every Mac signed in to that account already shows it. To another account, copy it with Claude in Chrome: [Moving claude.ai projects](moving-claude-ai-projects.md) (also under Help in the app). Its chats come across as transcripts in the project's files, not as chats |
| `receive` stops: *this profile has no projects list yet, and no account folder to start one in* | the profile has never been used for a task ([finding 30](findings.md#30-a-profile-has-no-projects-list-until-its-first-project)) | open that profile's Claude, start any task, quit it, and receive again |
| **Open in Claude** brings Claude forward, but no project opens | before 1.6.0 Tandem had no link that opens a project; from 1.6.0 it uses one, and this is the fallback when Claude doesn't take it ([finding 32](findings.md#32-only-the-active-app-can-hand-over-activation--and-nothing-opens-a-local-project)) | open it from **Projects** in Claude's sidebar, start a task, and ⌘V: the brief is on the clipboard. The notification says so. On 1.5.x or older, `brew upgrade claude-tandem` |
| **Open in Claude**, or the profile's own Dock icon (e.g. *Claude (Junipera)*), does nothing or brings Claude forward with no window | that profile's Claude was running with its window closed; before 1.3.1 (1.3.2 for the profile's Dock icon) only a click on the running Claude's own Dock tile brought the window back ([finding 32](findings.md#32-only-the-active-app-can-hand-over-activation--and-nothing-opens-a-local-project)) | from 1.3.1 the app, and from 1.3.2 the profile's Dock icon, reopens the window itself. Before that, click the running Claude's own Dock tile |
| The receive says *when Claude quits* and the project isn't in Claude | the project is defined in Claude's `spaces.json`, which a running Claude rewrites, so that step waits | click **Quit Claude and Finish**. From 1.3.1 it opens Claude again with the project in it |
| A claim in a project's history shows the note **1** | recorded by Tandem before 1.2.1 ([finding 33](findings.md#33-ifst-read-collapses-empty-fields)) | nothing to fix: from 1.2.1 the history reads the note from the handoff |
| `/handoff` tries to do the transfer itself | an old version of the skill | re-upload `skills/handoff/SKILL.md` |
| Skill upload rejected: *cannot have XML tags* | angle-bracket placeholders in `SKILL.md` | use bare words, not `<Project>` |

---

## Reaching your other Mac

Not needed for handoffs, which go through the drive, but useful for checking on the other side.

| Symptom | Cause | Fix |
|---|---|---|
| `ssh`: *REMOTE HOST IDENTIFICATION HAS CHANGED* | the other Mac is asleep or offline, and `peer.local` resolved to **this** Mac, so you met your own host key | not an attack, so **don't** delete its `known_hosts` line. Wake it, or connect by IP with `ssh -o HostKeyAlias=peer.local you@IP`, which still checks the right key |
| `ssh`: *REMOTE HOST IDENTIFICATION HAS CHANGED*, and the key it shows isn't in `known_hosts` under **any** name | another device on the network answered at the other Mac's name or address, typically while that Mac was still starting up and before it reclaimed its DHCP lease | don't accept the new key. Wait a minute and retry; `ssh-keyscan -t ed25519 IP \| ssh-keygen -lf -` should show the key on record. A DHCP reservation for each Mac stops it ([finding 23](findings.md#23-a-changed-host-key-at-boot-was-another-device-not-the-mac)) |
| `ssh` times out, though the Mac is awake (AirPlay answers) | Remote Login is off, or the firewall has *Block all incoming connections* on. Remote Login has been seen apparently switching itself off on macOS 27; once, that turned out to be another device answering at the Mac's address ([finding 23](findings.md#23-a-changed-host-key-at-boot-was-another-device-not-the-mac)) | System Settings › General › Sharing › Remote Login |
| `ssh`: *Host is down*, no ping | the other Mac is asleep | wake it; for remote access, System Settings › Battery › **Wake for network access** |

---

## Two commands never to run

Both ran during development and destroyed data. Both were recovered only because backups existed.

- **`brctl evict <path>`** runs immediately, with no confirmation. Run inside a loop probing which `brctl` subcommands exist, it evicted the whole of iCloud Drive. `brctl --help` lists only `diagnose` and `log`, but the other verbs exist and *run*.
- **`find … -name '* 2*' -delete`**, meant to clean conflict copies, also matches real names with a space and a `2`: it destroyed `GS Vintage VII 2023 Exchanges.qif` on both Macs. Match `* 2.*` and `* 2`, read the list, and delete by exact path.
