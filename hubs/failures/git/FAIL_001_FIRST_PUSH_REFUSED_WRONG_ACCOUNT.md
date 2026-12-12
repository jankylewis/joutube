# FAIL_001: First push refused (403): wrong GitHub account active

Status: fixed (2026-12-12)

## Seen
`git push` of the first commit returned 403 ("Permission denied") for the owner's own new repo.

## Cause
The machine has more than one GitHub account signed in to `gh`, and the active one was not the
repo owner. The same thing happened to the author's earlier app, and was not checked first.

## Fix
A repo-local credential helper gives git the owner's token (`gh auth token --user <owner>`),
without changing the machine-wide active account.

## Guard
Before the first push of a new repo on a multi-account machine: check `gh auth status`, and set
the repo-local helper when the active account is not the owner.
