# ONE PHONE TEST AT A TIME. Sourced at the top of every script that starts, installs or presses keys in an app on his phone.
# WHY: 2026-12-22 22:12 two of my waiting scripts were alive at once (I believed the first had died on an adb error). The first installed
# a build and started Jak II as a test; he picked up his controller and played in that test copy; the script's own START/X/D-pad presses
# went into his play and it then closed the game under him, while a second run of mine wrote pictures under the same label.
# The lock is a folder (made atomically); it is removed when the script ends; a lock older than 20 minutes is taken as left over.
LOCK=/d/oasis-tools/android/.phone-lock
if ! mkdir "$LOCK" 2>/dev/null; then
  if [ -n "$(find "$LOCK" -maxdepth 0 -mmin +20 2>/dev/null)" ]; then rm -rf "$LOCK"; mkdir "$LOCK"; else echo "another phone test of mine is running ($(cat $LOCK/who 2>/dev/null)): not starting"; exit 4; fi
fi
echo "$0 $* pid $$ $(date +%T)" > "$LOCK/who"; trap 'rm -rf "$LOCK"' EXIT
