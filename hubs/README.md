# Joutube hubs

Every experience with Joutube is written down here: bugs found, bugs fixed, build and tool
failures, lessons, and what YouTube or WebKit does not allow. Nothing is kept only in someone's
head.

| Hub         | Holds                                                            |
|-------------|------------------------------------------------------------------|
| `bugs/`     | wrong behaviour of the app, by family; one file per bug          |
| `failures/` | build, signing, tool and git failures                            |
| `lessons/`  | durable rules learned the hard way, each with the bugs behind it |
| `limits/`   | what YouTube or WebKit does not let the app do, and why          |

## Rules

1. A bug fix, or a fix for a failure, adds or updates its hub entry **in the same commit**.
2. A bug is a **family** first: write which other places could fail the same way, check them,
   and name the guard (a check in `src/Checks`, a readback, a type, or a rule).
3. Entries say what was **seen**, not guessed. Evidence = a readback line, a capture or a check.
4. An entry is never deleted. A wrong entry gets a `Correction:` line.
5. Public repo: no personal paths, account names, emails or work names in any entry.
6. Caps: at most 5 entries per folder, at most 100 lines per file. A full family folder
   is split into two families.
7. When YouTube renames something and a script stops working, that is a bug entry too:
   what broke, the old and new name, the date.

## Entry shape

```
# BUG_NNN: <what the user saw, in one line>
Found: <date, how>   Fixed: <commit>   Status: fixed | open | cannot fix
## Seen          what happened, in the user's words or a readback
## Cause         the real reason, with the file
## Fix           what changed
## Family        other places with the same weakness, and what was checked
## Guard         what stops it coming back
```

Failures use `FAIL_NNN`, lessons `LESSON_NN`, limits `LIMIT_NN`. Numbers are never reused.
