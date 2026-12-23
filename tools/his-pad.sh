# Sourced by the Jak phone test scripts. his_pad: true when a game controller is connected to the running Jak game (the game's own log:
# the last "Found N controllers" line, N > 0). WHY: twice on 2026-12-22 (22:12 and 22:19) he picked up his controller during a test of
# mine and played in the test copy; the test still pressed its keys into his play and closed the game under him at its end. His rule:
# "If he takes a test over, never close it or send input." With a pad connected a test presses nothing and closes nothing.
his_pad() { local n; n=$(timeout 15 /d/oasis-tools/android/sdk/platform-tools/adb.exe shell "run-as com.oasis.jak grep -a 'Found [0-9]* controllers' files/log.txt" 2>/dev/null | tail -1 | sed 's/.*Found \([0-9]*\) controllers.*/\1/' | tr -d '\r'); [ -n "$n" ] && [ "$n" -gt 0 ] 2>/dev/null; }
