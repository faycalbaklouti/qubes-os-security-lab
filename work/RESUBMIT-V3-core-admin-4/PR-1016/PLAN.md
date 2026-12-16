# Plan: QubesOS/qubes-core-admin#1016 to the 15 Dec standard

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-4), 16 Dec 2026.

## Problem

dom0's `qubes.GetDate` and `qvm-sync-clock` wait for the clockvm without a time limit. A clockvm that accepts the
call and never answers keeps one `qrexec-client` per call in dom0 and `qvm-sync-clock` never ends; once about 29
clients are held, other qubes stop getting the time.

## State

PR head d70e16bf (two commits by Gemini 4 Carbon, +184 -5: a lock, a timeout, a dom0-clockvm workaround, a
134-line test module). No review or comment by a person. A held rework (lane RESUBMIT-CODE-core-admin-w2b,
commit 074da490, tree 8e99ab47, +118 -1) was written by Claude Fable 5.2 (scripts, tests) and Claude Opus 5.5
(skip condition, message), checked in that lane's transcripts; it was held only because one line of its proof
README matched Gemini-written text. Main has not touched the five files since its base 54618967; it merges into
main fb2b66d8 cleanly.

## Options for the code

1. Keep the PR head: lock plus timeout. Rejected: new machinery (lock file, polling loop, second timeout) the
   symptom doesn't need; it serialises normal calls (60 callers took 41 s in the earlier lane's run); the
   dom0-clockvm commit works around a qubesadmin bug at one call site; the code was written by Gemini.
2. Reuse the held rework (time limit only, 22 non-test lines), split into a fix commit and a tests commit.
   Chosen.
3. Write a shared helper for the two waits. Rejected: the two scripts are separate programs that import only
   qubesadmin and share no module (C3.2: no helper with one caller per program).

Maintainers' preference: smallest change at the code that waits (guide: "one place per piece of state");
marmarek on #999: no "excessive" machinery; the user's 15 Dec rule puts tests in their own commit.

## Commits (tree unchanged, 8e99ab47)

1. `Stop waiting for a clockvm that never answers`: both scripts (the rework's message, unchanged).
2. `tests: check that qubes.GetDate and qvm-sync-clock give up`: `qubes/tests/rpc_getdate.py`, its
   `load_tests` line and its `%files` line. These tests need the fix (they fail on main with "SystemExit not
   raised").

## Kind and title

Kind stays `bug` (availability only; Qubes doesn't count DoS as security, and the kind sweep of 14 Dec kept it).
Priority: keep `mid` (P: default on QubesOS/qubes-issues#11373) unless the critic finds a reason for `low`; no
user reported it, but the default clockvm is sys-net, so a broken or hostile sys-net stops time sync for all
qubes. Title: the old one says "add lock and timeout", and there is no lock now, so the new title is the fix
subject plus the tag: `Stop waiting for a clockvm that never answers [bug:mid]`.

## Text

Visible: what breaks (calls held, sync never ends, others stop getting time), cause (no time limit on the wait),
change (20 s limit, kill the client, exit 1; the read in qvm-sync-clock now waits for the client first), why 20 s
(qrexec-client's own 10 s connect timeout), the one behaviour change (a clockvm that sends a date and keeps the
call open no longer gets the date accepted). Testing fold: live run on Qubes OS 4.3.2 stock / commit / stock,
normal-use checks, bare-metal 24-call bursts, unit arms; a new proof page (README written in this lane from the
raw logs, so no earlier Gemini line is reused). Decisive lines: the six-call case before and after, and
qvm-sync-clock before and after. Trailer: `Related to QubesOS/qubes-issues#11373` (the limit on how many calls
dom0 holds at once is not addressed, so no `Fixes`), then the disclosure sentence.

## Proof

No new live run: the tree is unchanged, and the installed scripts of the 14-15 Dec run have the sha256 of the
final tree's files. New this lane: CI commands on main and on both commits, unit arms on the final tests.
