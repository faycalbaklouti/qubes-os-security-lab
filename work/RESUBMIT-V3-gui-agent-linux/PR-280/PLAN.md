# PLAN: QubesOS/qubes-gui-agent-linux#280 rework (perf:mid)

## Problem
`qubes_create_pixmap()` in `xf86-video-dummy/src/dummy_driver.c` backs every non-empty
pixmap with Xen grant pages shared with the GUI domain. Only window pixmaps are ever sent
(`dump_window_grant_refs()` in xf86-input-mfndev uses `GetWindowPixmap()`, and the agent
redirects all top-level windows with Composite, which allocates them with
`CREATE_PIXMAP_USAGE_BACKING_PIXMAP`, compalloc.c:538). So GTK3's per-frame pixmaps,
glyphs and scratch pixmaps each allocate, grant, map, unmap and revoke pages for nothing;
on bare metal that cost the qube's Xorg about a third to a half of its CPU under repaint loads.

## Current PR head 595931b (one commit)
- Fix: 11 lines, a second early return `if (hint != BACKING) return fbCreatePixmap(...)`
  right after the existing zero-size early return that does the same thing.
- Test: a new 519-line stub harness (`xf86-video-dummy/test/`: Makefile, 75 X server stubs,
  a test program) plus 2 `.gitignore` lines, in the same commit as the fix.
- Commit carries a `Co-authored-by: sisyphus-dev-ai` trailer (now banned); the transcript of
  the session that wrote the code is missing, so the code is rewritten in this lane.

## Options
A. Fix only, one commit. Fold the hint check into the existing early return, so one
   condition says "no grants for this pixmap"; 6-8 changed lines. The stub harness stays on
   our proof page as evidence, not in the repository.
B. Keep the harness, split: fix commit, then the test commit (tests need the fix).
C. Lazy grants: share pages only on the first `dump_window_grant_refs()` of a pixmap.
   Avoids depending on the usage hint, but moves allocation into the input driver, adds a
   copy and a failure path at dump time; much larger and crosses two modules.

## Trade-offs
- A: smallest diff, in the owner of the state, no duplicated early return. Loses an in-repo
  test, but the repository has none and CI (gitlab-base/vm/openQA) would never run it.
- B: keeps a test, but adds new machinery the maintainer must carry: 75 stubs that break
  whenever the driver calls a new X server function, a hand-written Makefile beside autotools,
  and a 47:1 test-to-code ratio (style_check test-ratio FAIL above 120 test lines).
- C: no maintainer would take this over A for a perf fix (C3.2, C1.4).

## Maintainers' preference (evidence)
- Repo guide: "Test: build (`make appvm`, `-Werror`) and openQA; no unit tests in the
  repository"; "integration tests live in qubes-core-admin" (PR #227, marmarek: "this could
  use an integration test (in core-admin)").
- Code skill C3.2 (no new machinery unless asked), C4.1 (repos without unit tests are verified
  by building and testing the installed package), C4.3 test-ratio.
- marmarek merged #233 (framebuffer off grant tables) as a small driver-only change.
- Commit style: `xf86-video-dummy:`/`dummyqbs:` prefixes both in the log; one commit per PR is
  the norm (73% single-file commits).
- Amend + force-push ("I prefer amending commit with such fix + force-push", #259).

## Choice
Option A. One commit, subject prefix changed to `xf86-video-dummy:` after plan round 1 (title
changed to match; see round-1 RESPONSES.md), body without test
paragraph and without the trailer. Re-run the e2e proof as shipped (Fedora 44 RPMs from
base 2ff799a and from the new branch, throwaway qube on bare-metal Qubes OS 4.3.2, 30 fps
GTK repaint CPU, five window types visible in dom0), plus a revert arm. The old harness
can run against the new driver as a scratch check and stays off the branch.

## Hold fix (16 Dec, pre-judge round 1)
The pre-judge held the item: the commit message's first paragraph has a broken wrap ("But the
GUI" alone on a line). Options:
A. Rewrap that paragraph at 72 columns with the same words, amend the commit with the same tree
   b69eff53, author and committer unchanged, then style-check --kind commit-msg and rebuild the
   bundle. The shape round 3 verdict (ship for tree b69eff53) stays valid because the tree doesn't
   change.
B. Reword the paragraph as well. Not needed: nobody asked for different words, and new wording
   would need its own prose round.
Choice: A. Check: the message with all whitespace collapsed equals the old one; the new tree
hash is b69eff53. Also add round-3/RESPONSES.md answering the shape round's non-blocking points.
