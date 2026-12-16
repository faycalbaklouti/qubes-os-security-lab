# PR 280 decision: rewrite (code rewritten in this lane, tests not shipped)

PR: https://github.com/QubesOS/qubes-gui-agent-linux/pull/280, head seen
`595931b12e8f82f4a19df717b8c04ebfaa9ab07b`, base `main` `2ff799ab85421dcbb34a2983c8c4e23dd611fc28`
(still upstream main on 2026-12-16). No reviews and no comments (snapshot 2026-12-16T01:58:57Z).
Writer of this rework: anthropic/claude-opus-5-5 (this lane, RESUBMIT-V3-gui-agent-linux).

## Why not keep
- The transcript of the session that wrote 595931b is missing: no lane on aws2 or the lab host
  has it, and the commit carried `Co-authored-by: sisyphus-dev-ai` (a local OmO session of
  8 Dec). The brief says such code is rewritten in this lane.
- The fix and a 519-line test harness were in one commit (rule of 15 Dec: tests in their own
  commits), and the commit carried the banned tool trailer.
- The fix added a second early return that does the same thing as the existing zero-size one
  (C3.7: one place per idea).

## Owner note (C1.2)
1. Owner: `qubes_create_pixmap()` in `xf86-video-dummy/src/dummy_driver.c`. It decides for every
   pixmap whether it is backed by grant pages.
2. Existing helpers: the early return to `fbCreatePixmap()` for empty pixmaps; the X server's
   `CREATE_PIXMAP_USAGE_BACKING_PIXMAP`, which composite passes when it allocates a window pixmap
   (xserver composite/compalloc.c:538).
3. Siblings: the only consumer of the grants is `dump_window_grant_refs()`
   (xf86-input-mfndev/src/qubes.c:594), which takes `GetWindowPixmap()` and already refuses a
   pixmap without grant data. `qubes_destroy_pixmap()` frees grants only when the private is set
   (dummy_driver.c:1027), so ordinary pixmaps take the existing empty-pixmap path. The agent
   redirects all top-level windows with Composite (gui-agent/vmside.c:3047).
4. Places this patch changes: the existing early-return condition in `qubes_create_pixmap()`.

Duplication count: early returns to `fbCreatePixmap()` in `qubes_create_pixmap()`: 1 on base,
2 on the old head, 1 on the new head.

## The change
One commit fc714cd90bc70d0c169c7b30ac539ea0701b7ce2 (tree b69eff53fb9752158ed0819590fcd364be78fa32),
`xf86-video-dummy: share grant pages only for window pixmaps`: the existing early return also
covers every pixmap that isn't a Composite backing pixmap, with a 4-line comment.
`git diff --shortstat 2ff799a`: old head 7 files, 530 insertions; new head 1 file, 7 insertions,
1 deletion (8 changed non-test lines).

## Tests: not shipped in the repository
The harness (75 X server stubs, a hand-written Makefile next to autotools, 359-line test) is new
machinery the maintainer would carry (C3.2). The repository has no unit tests and its CI
configuration (GitLab builds, install checks, openQA) doesn't run it (guide section 3; marmarek
points integration tests to core-admin, #227). Its 47:1 test-to-code ratio is a style-check
test-ratio FAIL. Both council critics' option analysis agreed (round 1). It is kept as stub
evidence on the proof page only (stubcheck.sh: fails on base, passes on the branch, fails with
the branch reverted).

## Verification (council round 1 blocking points accepted; results in RESULTS.md)
Fedora 44 RPMs and Debian 13 packages built the way they ship (`rpmbuild` of
`rpm_spec/gui-agent.spec.in`, `dpkg-buildpackage`; both run `make appvm` with `-Werror`).
Bare-metal perf2bm (Qubes OS 4.3.2, KSM off), throwaway AppVMs e2e-rv3ga-fedora and
e2e-rv3ga-debian. Fedora arms interleaved base, branch, base, branch, base, branch; Debian
base, branch, base. Each arm: repaint frames and Xorg CPU ticks over the same 20 s, resize,
hide/show, override-redirect popup, full-screen shots 2 s apart, the qube Xorg log checked for
refused dumps. The base RPMs from 2ff799a are reused from lane L2-e2e-gui (same base commit).

## Title
`xf86-video-dummy: share grant pages only for window pixmaps [perf:mid]` (the log's prefix;
style-check warned on `dummyqbs:`; verb from council round 2). Kind and priority unchanged.

## Council
- RESUBMIT-V3-gui-agent-linux-PR-280 round 1 plan (blocking, answered), round 2 patch (blocking,
  answered), round 3 shape on tree b69eff53: ship, clean. Critic in every round: GPT 6.3 Astra.
- RESUBMIT-V3-gui-agent-linux-PR-280-prose round 1 (cut-only): clean.
