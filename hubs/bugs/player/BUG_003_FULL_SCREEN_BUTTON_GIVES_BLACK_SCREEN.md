# BUG_003: YouTube's full-screen button gave a black screen

Found: 2026-12-14, by the user   Status: open (a likely fix is in; the bug is not reproduced)

## Seen
Full watch page (clean player off), two tabs. Clicking the player's full-screen button showed
"press Esc to exit full screen", but the video stayed small inside the page; then the whole
screen went black, with only the Dock showing.

## Tried
Readback `--fullscreen-at 4 --exit-fullscreen-at 8` on a full watch page asks the page for full
screen from the app. Both with the web views held by layout constraints (old) and sized by frame
(new): the page went into WebKit's own window at screen size (1800x1130), the video kept
playing, and it came back to the window size on exit. So the scripted run does not show the bug.
Screenshots taken then show the user's own desktop: full screen opens on its own desktop space.

## Change made anyway
Pages are now sized by frame (`autoresizingMask`), the way WebKit expects when it moves a page
into its full-screen window and back. Harmless if it is not the cause.

## Not yet tried
A real click on the button with the app in front: the scripted run keeps the app in the
background. (PIN was off when the user saw it, so a pinned window is not the cause.)

## Guard
Readback reports `fullscreen`, the page size and whether the page is in another window.
