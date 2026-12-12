# BUG_001: Videos opened paused at 0:00 instead of playing

Found: 2026-12-12, first readback   Fixed: first commit   Status: fixed

## Seen
Readback of a video opened in the clean player: the video was loaded (its length was known,
634.6 s) but stayed `paused: true` at `time: 0` for 25 s. The full YouTube page did the same.

## Cause
WebKit ignores `video.play()` when a script inside the page calls it, even with
`mediaTypesRequiringUserActionForPlayback = []`. The first version pressed play from the page
script (`AdScripts.player`). A probe showed the same `play()` sent by the app through
`evaluateJavaScript` starts the video (3.8 s played in 4 s). A plain web view with none of
Joutube's scripts also leaves YouTube's page paused, so the scripts are not the cause.

## Fix
`WebSetup.pressPlay` presses play from the app once a second until the video runs (at most 20
tries), then stops, so a pause by the user is never undone. Used by the clean player for every
video and by the browser view once per full watch page.

## Family
Anything else a page script does that WebKit treats as needing a user action: full screen,
picture-in-picture, unmuting. Full screen is started by the user's click on the player button,
so it is not affected. Picture-in-picture is not offered yet.

## Guard
The readback (`--readback`) reports `paused` and `time` every 3 s; a release is checked with it
(`time` must grow). LESSON_01.
