# Lessons

| Id        | Rule                                                                         | From    |
|-----------|------------------------------------------------------------------------------|---------|
| LESSON_01 | Judge a player by its numbers (time, paused, error text), never by a picture | BUG_001 |

## LESSON_01: Judge a player by its numbers, never by a picture

A snapshot of a web view playing video often comes out black or white: video is drawn on a
separate layer that a snapshot does not include. On the first day a black snapshot looked like
"nothing loads" while the player was fine, and a nice-looking player was in fact paused at 0:00.

Rule: a claim that a video plays is backed by two readback lines where `time` grows and
`paused` is false. A claim that an embed fails is backed by the player's error text.
