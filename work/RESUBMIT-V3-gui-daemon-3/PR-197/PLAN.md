# Plan: QubesOS/qubes-gui-daemon#197 to the 15 Dec standard (author: Claude Opus 5.5)

## Problem

With the Xen vchan backend, every `libvchan_buffer_space()` call asks the GUI agent to signal after its next read, and `write_data()` makes that call for every message dom0's `qubes-guid` sends. So nearly every pointer, key or focus message wakes `qubes-guid` once more for nothing; the PR head fixes this but carries a 455-line test model of both vchan libraries and a tool trailer.

## Options for the code

A. Keep the head with a new message: fails test-ratio (455 test lines, 54 non-test), adds a `make check` target and a model of two libraries that the repository has no place for (guide section 3: no C test harness).
B. Remove the harness and keep the shipped files as tested: `txrx-vchan.c` and `gui-daemon/Makefile` byte-identical to aa2cd140, 2 files, 50+ 7-. Same `qubes-guid` binary (sha256 `c50997b16adfaee1` from both trees), so the 12 Dec hardware run holds.
C. Shrink the code further: an early return for the empty flush alone keeps one event per message (each send still calls `libvchan_buffer_space()`), so it doesn't fix the symptom; dropping the socket variant breaks the socket build (no `libvchan_set_blocking()` there).
D. Withdraw (earlier lane w2a, 15 Dec): no user-visible gain was measured.

## Maintainers' preference, with evidence

- Guide section 3 and 8: C changes are checked by a `-Werror` build and a live run; no C harness exists. marmarek on clean, single-purpose history: "One commit changes few lines and the next one reverts it. Please clean it up" (https://github.com/QubesOS/qubes-gui-daemon/pull/178).
- The build define copies `shmoverride/Makefile` (`-DBACKEND_VMM_$(BACKEND_VMM)`).
- On withdrawal: marmarek calls an overcomplicated shortcut "excessive micro-optimization" (https://github.com/QubesOS/qubes-core-admin/pull/999), and labels low-priority PRs to defer their review (qubes-devel msg06016). The tag `[perf:low]` lets him defer this one; the user's 16 Dec decision brings every submitted PR to the standard rather than closing it.

## Choice: B

54 changed non-test lines (over 30, C3.1): two variants of one small function with a comment that explains the non-obvious event request (about 30 lines), the restructured `write_data()` (about 20), the Makefile define (3). Option C shows no smaller form fixes the symptom. One behaviour change is kept and stated: on a closed vchan `write_data()` now leaves the EOF to the poll path (`vchan_at_eof`, restart) where `main` called `exit(0)` when the ring had room; with a non-blocking write the old split can't be kept cheaply, and the restart is what `main` already did when the ring was full.

## Commits

One commit, the fix (tests are removed, so there is no test commit). It builds and passes what the repository has: `make all BACKEND_VMM=xen` (12 compiler calls with `-Werror`, 0 warnings), CI's `black` command, the 9 Python unit tests; same on `main`.

## Text plan

- Title unchanged: "gui-common: ask for vchan read events only on a full ring [perf:low]" (the prefix has precedent in this file's history).
- Visible: what wakes `qubes-guid` and why (two or three sentences), what the change does, the closed-vchan behaviour change in one sentence. No issue line (no issue exists). Plain paragraphs like marmarek's #177 and #173.
- Fold `Testing and verification`: three to five sentences: bare metal Qubes OS 4.3.2, KSM off, dom0 RPMs of `main` and of this change, one PVH qube; the decisive counts (3000 pointer moves: 3073, 3100, 2997 interrupts on `main`, 0, 0, 0 with the change; 500 key presses: 1060 and 113; all 500 keys reached the qube's xterm); no CPU or latency saving is claimed; not tested: stubdomain HVM, a GUI domain other than dom0, the socket backend. Link the proof page.
- Left out: the first run on 4.3.20 rebuilds (another repository, different key-press result), the harness, the history of the PR.
- Last line: `Written with AI assistance: ...` added by me from the records.
