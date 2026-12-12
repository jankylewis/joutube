# Limits

What YouTube or WebKit does not let Joutube do, and what the app does about it.

| Id       | Limit                                                                  | What Joutube does                          |
|----------|------------------------------------------------------------------------|--------------------------------------------|
| LIMIT_01 | The embedded player refuses to play with no referring page (Error 153) | Sends the repository page as the referrer  |
| LIMIT_02 | A video's owner can turn the embedded player off                       | Opens YouTube's full page instead          |
| LIMIT_03 | YouTube can mix ads into the video stream itself                       | Skips and mutes them when they show        |
| LIMIT_04 | YouTube changes its page names often                                   | One-line fixes in `AdScripts`, hub entries |

## LIMIT_01: Error 153 without a referrer
Seen 2026-12-12: loading `youtube-nocookie.com/embed/<id>` straight into a web view shows
"Video player configuration error, Error 153". The same request with a `Referer` header plays.
Joutube names its own public repository (`Links.embedReferrer`), which says honestly who asks.

## LIMIT_02: Embedding turned off
The player then shows an error instead of the video. `AdScripts.player` reports the error text,
and `Player` opens YouTube's full watch page for the same video, where ads are still removed.

## LIMIT_03: Ads inside the stream
When an ad is part of the video stream itself, there is no separate request to block and no
schedule to remove. The skipper jumps to the end of anything YouTube marks as an ad
(`.ad-showing`) and keeps it muted; a short flash of the ad can still be seen.

## LIMIT_04: Renames
Ad boxes, the skip button and the "ad blockers are not allowed" dialog are found by YouTube's
element names. When YouTube renames one, that part stops working until the name is updated.
The readback shows `visibleAdBoxes` and `adShowing` to spot it.
