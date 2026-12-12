# BUG_002: A hidden tab started playing by itself

Found: 2026-12-12, tab readback   Fixed: tabs commit   Status: fixed

## Seen
Readback with two video tabs: after switching to the second tab, the first (hidden) tab's
video went from 0.0 s to 5.4 s while hidden, so two videos played at once.

## Cause
`WebSetup.pressPlay` (BUG_001) presses play once a second until the video runs. Switching tabs
paused the video, but the timer was still running and pressed play again.

## Fix
`Tab.deactivate` stops the player's and the page's play-pressing timers before pausing
(`stopPressingPlay`). Readback after the fix: only the shown tab's time grows; a tab shown
again resumes where it was paused (11.7 s -> 11.7 s).

## Family
Anything the app does on a timer for a page: the play-pressing timer is the only one today.
Rule: a hidden tab runs no timers of the app.

## Also seen in the same run
The test window came to the front and took the keyboard, so the user's typing reached it
(Space pauses YouTube; one extra tab switch was seen). A `--readback` run now shows its window
without making the app active, so keys stay with the app the user is typing in.

## Guard
The readback lists every tab's video time and paused state (`videos`), and `--tab` plus
`--next-tab-at` replay a tab switch.
