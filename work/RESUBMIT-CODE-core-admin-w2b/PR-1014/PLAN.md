# Plan: revision of QubesOS/qubes-core-admin#1014

Author: Claude Fable 5.2. Base: `main` 54618967. Current PR: head 2e89e6fd, +63 -1.

## Problem

A disposable of a disposable template with a non-default `guivm` or `audiovm` keeps the system default's
`guivm-*` or `audiovm-*` tag. The fix in the PR is kept; the shape round on its tree (council RCW2B-1014
round 1) said "shrink" for the tests.

## Options

A. Keep the two handlers and the filter entry byte for byte. Tests: use the fixture's `self.appvm_alt` as the
   system default instead of creating a qube, drop the two assertions that pass on main and the two `del` lines.
   Commit body cut from 14 to 9 lines. +47 -1 instead of +63 -1.
B. Leave the head as it is (no push).
C. Also stop `DispVM.__init__` from copying the template's `guivm-*`/`audiovm-*` tags.

## Trade-offs

- B leaves 16 test lines a reviewer called removable, and a commit body above the repository's usual length.
- C fixes a second, unreported case (a disposable created with an explicit guivm that differs from its
  template's). It is a separate change and goes to a tracker note.

## What the maintainers would prefer, with evidence

A. The repository's tests reuse the class fixture, and `TC_90_Qubes.setUp` already provides `appvm_alt`. Commit
bodies here have a median of 3 lines and a p90 of 9 (guide, section 5). "lets try to not test several changes at
the same time." (marmarek, https://github.com/QubesOS/qubes-core-libvirt/pull/53) speaks against C.

## Choice

A, decided by the shape round (see its RESPONSES.md). One commit replaces 2e89e6fd; the PR text is written again
from the final diff by the prose step.

## After round 2 (2026-12-14T16:14:55Z)

Round 2 judged commit 3283b049 and blocked on the commit message only. Commit c1edd258 has the same code and
tests, the two handler comments reworded, and a message that starts with the symptom. Rejected with reasons in
round 2's RESPONSES.md: a check on `proplist` in the handlers and a mock test for the event-filter entry.

## After round 3 (2026-12-14T16:34:46Z)

Round 3 blocked on the first sentence of the commit body. Commit cd7808ed (tree 6481b6cf): that sentence and
one more reworded, both handler comments reworded, and one setup line removed from `test_121` after checking
that the test still fails without the fix. +46 -1. Answers in round 3's RESPONSES.md.
