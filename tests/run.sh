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

echo
echo "$pass passed, $fail failed"
[ "$fail" -eq 0 ]
