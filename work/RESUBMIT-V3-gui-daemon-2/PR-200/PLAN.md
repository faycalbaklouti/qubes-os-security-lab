# Plan: QubesOS/qubes-gui-daemon#200 (pulse), rework of 16 Dec 2026

Author: Claude Opus 5.5 (this lane's writer; Fable 5.2 is constrained, Fable 5.1 didn't answer the writer gate).

## Problem

A qube's audio daemon in dom0, `pacat-simple-vchan`, aborts with a core dump when the qube sends CORK or UNCORK after closing its playback vchan: the playback stream is already freed, and libpulse asserts on the NULL stream. Every `pa_stream_cork()` also leaks its `pa_operation`, so a qube that keeps sending UNCORK makes the daemon grow without limit (about 10 MB per 100,000 commands on real hardware).

The PR head (91b48a02, 65+ 45-) fixes both but also reads all queued commands first and acts once per batch, which restructures the whole command switch and changes the order in which mixed commands take effect.

## Options

- A. Keep the head. Fixes both, but the coalescing is a behaviour change beyond the bug (C3.3) and most of the diff; one commit for three changes (C1.6).
- B. Two small commits in `pulse/pacat-simple-vchan.c`: (1) skip the libpulse call in the CORK and UNCORK cases while `u->play_stream` is NULL, keeping `u->play_corked` as the stored state; (2) a `stream_cork()` helper that drops the returned operation, used at the 6 existing `pa_stream_cork()` call sites. 15+ 7-.
- C. Withdraw (found by code analysis, no user report; C0.2).

## Trade-offs

- B leaves a qube able to make its own daemon log one line per command; that costs CPU of one per-qube process, not memory, and is a tracker note.
- B's helper has 6 callers; without it each site needs three lines (`pa_stream_cork()` returns NULL for a stream that isn't ready, and `pa_operation_unref(NULL)` asserts).
- C drops a real abort and leak in a dom0 daemon that handles qube input; the PR is open and unreviewed, and B makes it a short review.

## What the maintainers would prefer

B. Evidence: marmarek fixed the same assertion for the record stream at the use site (c6ce403 "Prevent PulseAudio assertion failure" added `u->rec_stream &&` before `pa_stream_is_corked()`); this file already drops the reference of its drain operations (`start_drain()`, `playback_stream_drain()`); related changes go in separate commits of one PR (QubesOS/qubes-gui-daemon#187); the guide's reviewers reject behaviour changes beyond the issue.

## Tests and commits

No C test harness exists in this repository (guide section 3), so there is no test commit. Each commit builds with the Makefile's -Werror (checked on aws2 in this lane: 0 warnings). The tree of B equals the revision proven on Qubes OS 4.3.2 on real hardware on 15 Dec (ef5f0f0a): abort before, none after, RSS flat over 500,000 UNCORK, normal playback, recording and agent restart work. That proof is reused; no new run.

## Text

- First: the abort and the leak, in user terms (the qube's audio daemon in dom0).
- Visible: cause and fix in two short paragraphs; no tables, no testing narration.
- Bold Testing fold: where it ran, before/after, regression, untested scope (sys-audio, audio-server reconnect), proof link. One trace fold with the decisive lines.
- Drop the head body's wrong `Related to QubesOS/qubes-issues#11330` (that issue is about `-p` parsing).
- Kind `[bug:mid]` stays: a qube can only stop or slow its own audio daemon; no boundary is crossed (DoS only, D4.2). Title changes to the two-commit summary, see below.
- Title: `pulse: avoid abort and leak on cork commands [bug:mid]`.

## Choice

B, after round 1 (GPT 6.3 Astra, choice B). Withdrawal (C) is recorded for the orchestrator. Wording fixes from round 1 go into FACTS.md and commit 2; the tree stays ef5f0f0a.
