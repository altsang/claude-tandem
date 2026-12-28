#!/bin/bash
# Regression tests for bin/tandem and bin/tandem-profile.  Run:  bash tests/run.sh
#
# Function-level: each test pulls the functions it needs out of the real script and
# runs them against a fake `ps` or a throwaway project list, so nothing here touches a
# real Claude, a real profile or the drive. Everything is made under one temp folder
# that is removed on exit, pass or fail.
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'chmod -R u+w "$TMP" 2>/dev/null; rm -rf "$TMP"' EXIT

pass=0 fail=0
check(){  # check <description> <command...>
  local d="$1"; shift
  if "$@"; then pass=$((pass+1)); echo "  ok    $d"
  else fail=$((fail+1)); echo "  FAIL  $d"; fi
}
not(){ ! "$@"; }

# Print one top-level function (name(){ ... up to the first line that is just "}").
extract(){ awk -v n="$2" '$0 ~ "^"n"\\(\\)\\{" {on=1} on {print} on && /^}$/ {exit}' "$1"; }

# ── 1. desktop_pid: a profile's window, never one whose name merely starts the same ─
echo "desktop_pid (bin/tandem-profile)"
APP="/Applications/Claude.app/Contents/MacOS/Claude"
AS="/Users/me/Library/Application Support"      # a space in the path, as on every Mac
PS_OUT=""
ps(){ printf '%s\n' "$PS_OUT"; }
APPSUPPORT="$AS"
eval "$(extract "$REPO/bin/tandem-profile" data_dir)"
eval "$(extract "$REPO/bin/tandem-profile" desktop_pid)"

PS_OUT="  201 $APP --user-data-dir=$AS/Claude-work2"
check "work2 running: 'work' is not running"          bash -c '! [ -n "$1" ]' _ "$(desktop_pid work)"
PS_OUT="  201 $APP --user-data-dir=$AS/Claude-work2
  305 $APP --user-data-dir=$AS/Claude-work"
check "work2 listed first: 'work' still finds its own" [ "$(desktop_pid work)" = 305 ]
PS_OUT="  305 $APP --user-data-dir=$AS/Claude-work --some-flag"
check "a later argument does not hide the match"       [ "$(desktop_pid work)" = 305 ]
PS_OUT="  201 $APP --user-data-dir=$AS/Claude-work2
  100 $APP"
check "default: the window with no --user-data-dir"    [ "$(desktop_pid default)" = 100 ]
PS_OUT="  201 $APP --user-data-dir=$AS/Claude-work2"
check "default: a profile window is not the default"   bash -c '! [ -n "$1" ]' _ "$(desktop_pid default)"

# ── 2. claude_running: same match, used to guard edits to the projects list ────────
echo "claude_running (bin/tandem)"
eval "$(extract "$REPO/bin/tandem" claude_running)"
PROFILE=work USERDATA="$AS/Claude-work"
PS_OUT="$APP --user-data-dir=$AS/Claude-work2"
check "work2 running does not block 'work'"            not claude_running
PS_OUT="$APP --user-data-dir=$AS/Claude-work"
check "work running blocks 'work'"                     claude_running
unset -f ps; unset PROFILE

# ── 3. project-import: fail loudly, and never leave the projects list half-written ──
echo "project-import (bin/tandem)"
for f in die find_definition cmd_project_import; do eval "$(extract "$REPO/bin/tandem" $f)"; done
require_claude_quit(){ :; }
spaces_file(){ echo "$SPACES"; }
spaces_file_new(){ return 1; }

setup(){  # a fresh account folder with a one-project list, and an empty drive
  rm -rf "$TMP/c"; mkdir -p "$TMP/c/acct/org" "$TMP/c/handoff/projects" "$TMP/c/Projects"
  SPACES="$TMP/c/acct/org/spaces.json" HANDOFF="$TMP/c/handoff" PROJECTS="$TMP/c/Projects"
  printf '{"spaces": [{"id": "a", "name": "Existing"}]}\n' > "$SPACES"
  cp "$SPACES" "$TMP/c/before.json"
}
unchanged(){ cmp -s "$SPACES" "$TMP/c/before.json"; }
no_tmp(){ ! ls "$SPACES".tmp >/dev/null 2>&1; }

setup
printf '{"id": "b", "name": "New", ' > "$HANDOFF/projects/New.json"     # cut off mid-file
out="$( (cmd_project_import New) 2>&1 )"; rc=$?
check "malformed export: exits non-zero"               [ "$rc" -ne 0 ]
check "malformed export: no 'Relaunch Claude' success" bash -c '! grep -q "Relaunch Claude" <<<"$1"' _ "$out"
check "malformed export: projects list unchanged"      unchanged
check "malformed export: no temp file left behind"     no_tmp

setup
printf '{"id": "b", "name": "New"}\n' > "$HANDOFF/projects/New.json"
chmod a-w "$TMP/c/acct/org"                                            # the backup can't be written
out="$( (cmd_project_import New) 2>&1 )"; rc=$?
chmod u+w "$TMP/c/acct/org"
check "backup fails: exits non-zero"                   [ "$rc" -ne 0 ]
check "backup fails: says nothing was changed"         bash -c 'grep -q "nothing was changed" <<<"$1"' _ "$out"
check "backup fails: projects list unchanged"          unchanged

setup
printf '{"id": "b", "name": "New"}\n' > "$HANDOFF/projects/New.json"
out="$( (cmd_project_import New) 2>&1 )"; rc=$?
check "good export: succeeds"                          [ "$rc" -eq 0 ]
check "good export: project added, existing kept"      python3 -c '
import json,sys; n=[s["name"] for s in json.load(open(sys.argv[1]))["spaces"]]
sys.exit(0 if n==["New","Existing"] else 1)' "$SPACES"
check "good export: a backup was made"                 bash -c 'ls "$1".bak-* >/dev/null 2>&1' _ "$SPACES"
check "good export: no temp file left behind"          no_tmp


# ── 4. require_claude_checked: nothing writes Claude's data after an unchecked update ─
echo
echo "require_claude_checked (bin/tandem)"
eval "$(extract "$REPO/bin/tandem" require_claude_checked)"
CONFDIR="$TMP/k/conf" HERE="$TMP/k/here" CLAUDE_INFO="$TMP/k/Info.plist"
mkdir -p "$CONFDIR" "$HERE/bin"; : > "$CLAUDE_INFO"
VER="18.1" DOCTOR_RC=0
defaults(){ [ -f "$2" ] || return 1; echo "$VER"; }   # like the real one: fails on a missing file
export DOCTOR_LOG="$TMP/k/doctor.log"
cat > "$HERE/bin/tandem-profile" <<'SH'
#!/bin/bash
# stands in for `tandem-profile doctor`: logs the call, stamps on success like the real one
echo "$1" >> "$DOCTOR_LOG"
[ "$DOCTOR_RC" = 0 ] && echo "$VER" > "$CONFDIR/checked-version"
exit "$DOCTOR_RC"
SH
chmod +x "$HERE/bin/tandem-profile"; export VER DOCTOR_RC CONFDIR
runs(){ if [ -f "$DOCTOR_LOG" ]; then wc -l < "$DOCTOR_LOG" | tr -d ' '; else echo 0; fi; }

echo "18.1" > "$CONFDIR/checked-version"; rm -f "$DOCTOR_LOG"
VER="18.1"; export VER
out="$( (require_claude_checked) 2>&1 )"; rc=$?
check "version already checked: passes"                [ "$rc" -eq 0 ]
check "version already checked: doctor not run"        [ "$(runs)" = 0 ]

VER="18.2" DOCTOR_RC=0; export VER DOCTOR_RC
out="$( (require_claude_checked) 2>&1 )"; rc=$?
check "Claude updated, doctor passes: goes on"         [ "$rc" -eq 0 ]
check "Claude updated, doctor passes: ran doctor"      [ "$(runs)" = 1 ]
check "Claude updated, doctor passes: version stamped" [ "$(cat "$CONFDIR/checked-version")" = 18.2 ]

VER="18.3" DOCTOR_RC=1; export VER DOCTOR_RC
out="$( (require_claude_checked; echo REACHED) 2>&1 )"; rc=$?
check "Claude updated, doctor fails: stops"            [ "$rc" -ne 0 ]
check "Claude updated, doctor fails: nothing after it" bash -c '! grep -q REACHED <<<"$1"' _ "$out"
check "Claude updated, doctor fails: says to run it"   bash -c 'grep -q "tandem doctor" <<<"$1"' _ "$out"
check "Claude updated, doctor fails: not stamped"      [ "$(cat "$CONFDIR/checked-version")" = 18.2 ]

out="$( (CLAUDE_INFO="$TMP/k/missing"; require_claude_checked) 2>&1 )"; rc=$?
check "no Claude.app: nothing to check, goes on"       [ "$rc" -eq 0 ]

check "receive checks before it claims anything"       bash -c '
awk "/^cmd_receive\\(\\)\\{/{on=1} on&&/require_claude_checked/{print \"c\"; exit} on&&/take_lock|pickup/{print \"x\"; exit}" "$1" | grep -qx c' _ "$REPO/bin/tandem"
check "every write to the projects list checks first"  bash -c '
awk "/^require_claude_quit\\(\\)\\{/{on=1} on&&/require_claude_checked/{f=1} on&&/^}\$/{exit} END{exit !f}" "$1"' _ "$REPO/bin/tandem"


# ── 5. a profile's Dock copy: never downgraded below what Claude's updater put in it ──
echo
echo "runtime_current / make_runtime (bin/tandem-profile)"
for f in runtime_app runtime_version version_ge runtime_current make_runtime; do eval "$(extract "$REPO/bin/tandem-profile" $f)"; done
CONFDIR="$TMP/r/conf" CLAUDE_APP="$TMP/r/Applications/Claude.app" ICON="$TMP/r/icon.icns"
fake_app(){  # fake_app <bundle> <version>
  mkdir -p "$1/Contents"; printf '%s' "$2" > "$1/Contents/version"
}
defaults(){ cat "${2%/Info.plist}/version" 2>/dev/null; }   # reads what fake_app wrote
app_version(){ defaults read "$CLAUDE_APP/Contents/Info.plist" CFBundleShortVersionString; }
set_bundle_icon(){ : > "$1/Icon"$'\r'; }
codesign(){ return 0; }
desktop_running(){ return 1; }; runtime_busy(){ return 1; }; label(){ echo "$1"; }
R="$CONFDIR/runtimes/J/Claude.app"
reset_r(){ rm -rf "$TMP/r"; mkdir -p "$TMP/r"; : > "$ICON"; fake_app "$CLAUDE_APP" "$1"; }

check "version_ge: 19.9903.1 >= 18.35363.2"            version_ge 19.9903.1 18.35363.2
check "version_ge: 18.35363.2 < 19.9903.1"             not version_ge 18.35363.2 19.9903.1
check "version_ge: 18.35363.10 >= 18.35363.9"          version_ge 18.35363.10 18.35363.9
check "version_ge: equal versions"                     version_ge 18.1.1 18.1.1

reset_r 18.35363.2; fake_app "$R" 19.9903.1; : > "$R/Icon"$'\r'
check "copy newer than Claude.app, badged: current"    runtime_current J
rm -f "$R/Icon"$'\r'
check "copy newer, badge lost: not current"            not runtime_current J
make_runtime J "$ICON" >/dev/null
check "rebuilt from the newer copy, not Claude.app"    [ "$(cat "$R/Contents/version")" = 19.9903.1 ]
check "rebuilt copy wears its badge"                   [ -f "$R/Icon"$'\r' ]
check "no half-built copy left beside it"              not test -e "$CONFDIR/runtimes/J/Claude-new.app"

reset_r 19.9903.1; fake_app "$R" 18.35363.2; : > "$R/Icon"$'\r'
check "copy older than Claude.app: not current"        not runtime_current J
make_runtime J "$ICON" >/dev/null
check "older copy rebuilt from Claude.app"             [ "$(cat "$R/Contents/version")" = 19.9903.1 ]

reset_r 19.9903.1; fake_app "$R" 18.35363.2; : > "$R/Icon"$'\r'
set_bundle_icon(){ return 1; }
make_runtime J "$ICON" >/dev/null
check "icon fails: the old copy is kept"               [ "$(cat "$R/Contents/version")" = 18.35363.2 ]
check "icon fails: no half-built copy left"            not test -e "$CONFDIR/runtimes/J/Claude-new.app"
unset -f defaults codesign set_bundle_icon desktop_running runtime_busy label app_version

# ── 6. take-back: only the sender, only while nobody has received it ──────────────
echo "take-back (bin/tandem)"
for f in die ok newest_event cmd_take_back; do eval "$(extract "$REPO/bin/tandem" $f)"; done
take_lock(){ :; }
PROJECTS="$TMP/tb/Projects"; HOLDDIR="$TMP/tb/held"; mkdir -p "$HOLDDIR"
RELEASED=""; cmd_release(){ RELEASED="$1"; }
EVD="$PROJECTS/P/.handoff/events"
ev(){  # ev <ts> <machine> <verb> <to>
  mkdir -p "$EVD"
  printf '{"verb":"%s","machine":"%s","to":"%s","at":"%s","handoff_doc":"H.md"}' "$3" "$2" "$4" "$1" \
    > "$EVD/$1-$2-$3.json"
}
newest(){ /bin/ls "$EVD" | sort | tail -1; }
tb(){ ( cmd_take_back P ) >"$TMP/tb/out" 2>&1; }
reset_tb(){ rm -rf "$PROJECTS" "$HOLDDIR"; mkdir -p "$HOLDDIR"; RELEASED=""; }

reset_tb; ME="Mac@J"
ev 20260101T000000Z "Mac@J" handoff "Other@J"
check "own unclaimed handoff: taken back"              tb
check "  a claim by this side is the newest event"     bash -c '[[ "$1" == *-Mac@J-claim.json ]]' _ "$(newest)"
check "  the claim names this side as owner"           bash -c "grep -q '\"machine\": \"Mac@J\"' \"$EVD/$(newest)\""

reset_tb; ev 20260101T000000Z "Mac@J" handoff "Other@J"; ev 20260101T000100Z "Other@J" claim "Other@J"
check "already received by the other side: refused"    not tb
check "  and no claim was written"                     [ "$(/bin/ls "$EVD" | wc -l | tr -d ' ')" = 2 ]
check "  the error says to ask instead"                grep -q "tandem ask" "$TMP/tb/out"

reset_tb; ev 20260101T000000Z "Other@J" handoff "Mac@J"
check "sent by someone else: refused"                  not tb
check "  and no claim was written"                     [ "$(/bin/ls "$EVD" | wc -l | tr -d ' ')" = 1 ]

reset_tb; ev 20260101T000000Z "Mac@J" claim "Mac@J"
check "already held here: nothing to do, succeeds"     tb
check "  and no second claim"                          [ "$(/bin/ls "$EVD" | wc -l | tr -d ' ')" = 1 ]

reset_tb; mkdir -p "$PROJECTS/P"
check "no events at all: refused"                      not tb

reset_tb; ev 20260101T000000Z "Mac@J" handoff "Other@J"; echo '{}' > "$HOLDDIR/P.json"
tb; check "sent with --hold: the lock is released"     grep -q "unlocked it" "$TMP/tb/out"
unset -f take_lock cmd_release ev newest tb reset_tb cmd_take_back newest_event ok

# ── 7. migrate: the shared tree never holds a half-copied project ─────────────────
echo "migrate (bin/tandem)"
for f in die ok cmd_migrate; do eval "$(extract "$REPO/bin/tandem" $f)"; done
take_lock(){ echo "$1" > "$TMP/mg.lock"; }
require_claude_quit(){ :; }
cmd_project_repath(){ :; }
project_folder(){ echo "$SRC"; }
PROJECTS="$TMP/mg/Projects"; SRC="$TMP/mg/orig/P"; DST="$PROJECTS/P"
reset_mg(){ rm -rf "$TMP/mg"; mkdir -p "$PROJECTS" "$SRC/sub"; echo one > "$SRC/a.txt"; echo two > "$SRC/sub/b.txt"; rm -f "$TMP/mg.lock"; }
rsync(){ command rsync "$@"; [ -e "$DST" ] && echo visible > "$TMP/mg.seen" || echo hidden > "$TMP/mg.seen"; }
mg(){ ( cmd_migrate P ) >"$TMP/mg.out" 2>&1; }

reset_mg; mg; rc=$?
check "share succeeds"                                 [ "$rc" = 0 ]
check "  under the same lock send takes"               [ "$(cat "$TMP/mg.lock")" = project-P ]
check "  copy in place, files identical"               diff -r "$SRC" "$DST"
check "  not visible in the shared tree while copying" [ "$(cat "$TMP/mg.seen")" = hidden ]
check "  no hidden copy left behind"                   not test -e "$PROJECTS/.P.sharing"
check "  original left where it was"                   test -f "$SRC/a.txt"

reset_mg; rsync(){ command rsync "$@"; echo changed > "$PROJECTS/.P.sharing/a.txt"; }
mg; rc=$?
check "copy differs: share refused"                    [ "$rc" != 0 ]
check "  nothing in the shared tree"                   not test -e "$DST"
check "  no hidden copy left behind"                   not test -e "$PROJECTS/.P.sharing"
check "  original untouched"                           [ "$(cat "$SRC/a.txt")" = one ]

reset_mg; mkdir -p "$DST"; rsync(){ command rsync "$@"; }
mg; rc=$?
check "already in the shared tree: refused"            [ "$rc" != 0 ]
unset -f take_lock require_claude_quit cmd_project_repath project_folder rsync mg reset_mg cmd_migrate

# ── 8. project_link: the claude.ai project once Claude has moved it there ────────
echo "project_link (bin/tandem)"
eval "$(extract "$REPO/bin/tandem" project_link)"
SP="$TMP/spaces.json"; spaces_file(){ echo "$SP"; }
cat > "$SP" <<'JSON'
{"spaces":[
 {"id":"local-1","name":"Moved","migration":{"stage":"complete","projectUuid":"cloud-9"}},
 {"id":"local-2","name":"Moving","migration":{"stage":"pending"}},
 {"id":"local-3","name":"Plain"}]}
JSON
check "moved to claude.ai: its project link"           [ "$(project_link Moved)" = claude://claude.ai/project/cloud-9 ]
check "still moving: the local project link"           [ "$(project_link Moving)" = claude://claude.ai/space/local-2 ]
check "never moved: the local project link"            [ "$(project_link Plain)" = claude://claude.ai/space/local-3 ]
check "not in this side's list: fails"                 not project_link Missing
unset -f spaces_file project_link

# ── 9. lock files iCloud never uploads stay out of a handoff ────────────────────────
echo "lock files (bin/tandem)"
eval "$(extract "$REPO/bin/tandem" write_manifest)"
PROJECTS="$TMP/lk/Projects"; HANDOFF="$TMP/lk/_handoff"; mkdir -p "$PROJECTS/P"
echo data > "$PROJECTS/P/Tracker.xlsx"
echo lock > "$PROJECTS/P/~\$Tracker.xlsx"
echo lock > "$PROJECTS/P/.~lock.Tracker.xlsx#"
write_manifest P >/dev/null 2>&1
MF="$(/bin/ls "$HANDOFF/projects/"P.*.manifest.json 2>/dev/null | head -1)"
check "manifest written"                               test -f "$MF"
check "  lists the document"                           grep -q '"Tracker.xlsx"' "$MF"
check "  leaves out Office's ~\$ lock file"            not grep -q '~\$Tracker' "$MF"
check "  leaves out LibreOffice's .~lock file"         not grep -q '.~lock' "$MF"

# ── 10. an empty file counts as arrived ─────────────────────────────────────────────
# It never takes up disk blocks, so a receive once waited 15 minutes for it (2026-12-27).
echo "empty files (bin/tandem)"
eval "$(extract "$REPO/bin/tandem" wait_for_files)"
: > "$PROJECTS/P/empty.jpg"
rm -f "$HANDOFF/projects/"P.*.manifest.json; write_manifest P >/dev/null 2>&1
check "an empty file is received at once"              wait_for_files P 5
unset -f write_manifest wait_for_files

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
