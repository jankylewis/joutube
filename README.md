# Joutube

A small macOS app for watching YouTube, and nothing else. It is not a browser: one window, YouTube
only, ads removed, videos in a clean full-window player.

> Joutube is an independent project. It is not made by, endorsed by or affiliated with YouTube or
> Google. Removing ads breaks YouTube's Terms of Service; use it for yourself, at your own risk.

## What it does

| Part             | How                                                                                       |
|------------------|-------------------------------------------------------------------------------------------|
| Browse           | YouTube's own pages (home, search, subscriptions, sign-in) in a window locked to YouTube  |
| Clean player     | A clicked video plays in YouTube's embedded player (the one other sites use), full window |
| Network blocking | WebKit drops ad and ad-tracking requests before they leave the app                        |
| Ad schedule      | The ad list is removed from the player's data before the player reads it                  |
| Ad boxes         | Feed, search and page ad boxes are hidden                                                 |
| Ad skipping      | A video ad that still starts is skipped (and muted while it shows)                        |
| Outside links    | Any non-YouTube link opens in your default browser                                        |

If a video's owner does not allow the embedded player, Joutube opens YouTube's full page for it
instead (ads still removed there). **FULL PAGE** in the bar does the same on request.

## Keys

| Keys                        | Action                                         |
|-----------------------------|------------------------------------------------|
| `Cmd [` / `Cmd ]`           | Back (closes the player) / Forward             |
| `Cmd Shift H`               | Home                                           |
| `Cmd R`                     | Reload                                         |
| `Cmd L`                     | Search box                                     |
| `Cmd =` / `Cmd -` / `Cmd 0` | Zoom in / out / actual size                    |
| `Cmd Shift C`               | Clean player on / off                          |
| `Cmd Shift O`               | Open YouTube's full page for the video playing |
| `Cmd T`                     | Float on top of other windows                  |
| `Ctrl Cmd F`                | Full screen                                    |

The search box takes words or a pasted video link (`youtu.be/...`, `watch?v=`, shorts).
A link with a playlist (`list=`, e.g. a Mix) passes the playlist to the clean player.

## Build

Needs macOS 14 or later and the Command Line Tools (`xcode-select --install`); no Xcode.

```
zsh src/scripts/build_app.sh            # checks, then .build/app/Joutube.app
zsh src/scripts/build_app.sh --install  # also copies it to /Applications and opens it
```

**Icon:** bring your own. Put a PNG at `~/Library/Application Support/Joutube/icon.png` and the
build turns it into the app icon. No picture is kept in this repository.

## Check it yourself

```
Joutube.app/Contents/MacOS/Joutube --readback /tmp/jt.jsonl --open "lofi hip hop" --click-first-video
```

writes a line every 3 s for a minute: page address, video time, paused, ad state, player
errors. A playing video's time grows between two lines.

## Layout

```
Package.swift   JoutubeCore (links, block list), Joutube (app), JoutubeChecks
src/Core        pure logic, checked by src/Checks
src/App         Main (start, menus, readback), Window (bar, buttons), Web (pages, player, scripts)
src/scripts     build_app.sh
hubs/           every bug, failure, lesson and limit, written down
```

## When it breaks

YouTube changes its pages often. A break is usually one name in `src/App/Web/AdScripts.swift`
(an ad box or a skip button renamed). Every break and fix is recorded in `hubs/`.

## Licence

MIT, see `LICENSE`.
