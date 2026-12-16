# Round 1 (plan) responses, author anthropic/claude-opus-5-5

Choice: option A, as the critic also chose.

## Blocking

1. Regression checks of the central assumption: accepted. Each arm of the end-to-end run now
   checks, in the qube's real session: first display of a normal, GTK, RGBA, tray and
   override-redirect window; continuous GTK repaint (two full-screen shots differ in the window
   area); resize of the GTK window; unmap and remap of the xterm; the xterm's override-redirect
   menu; and `grep` of the qube's Xorg log for "can't dump window without grant table
   allocation" (the message `dump_window_grant_refs()` prints when a window pixmap has no grants).
   Destruction path: `qubes_destroy_pixmap()` frees grants only when
   `xf86_qubes_pixmap_get_private()` is non-NULL (dummy_driver.c:1027), the path empty pixmaps
   already take; read in full, no change needed. Checks stay in the test scripts, outside the driver.
2. Performance controls: accepted. The GTK load counts its own repaints; each round reports Xorg
   CPU ticks and frames drawn over 20 s, and the result is stated per 1000 frames. Arms are
   interleaved base, patched, base, patched, base, patched in one qube on bare-metal perf2bm
   (dom0 KSM off, recorded), with run count and range reported. The text will only say what that
   measures.
3. Debian and base freshness: accepted. Upstream main was fetched today and is still 2ff799a,
   the PR's base (lane NOTES.md). Debian packages from base and branch are built with the
   package's own `dpkg-buildpackage` in a trixie container and tested in a debian-13-xfce qube
   (base, patched, base again) with the same window checks; Xorg versions are recorded for both
   templates. `make appvm` runs inside both package builds with the repository's `-Werror`.
   openQA can't be run from here; the proof says so, and GitLab CI runs it on push.
4. Commit vs PR text: accepted. Only the commit drops the test paragraph and the trailer. The PR
   body is regenerated from FACTS.md and the final diff by prose_writer.py, with the visible
   what-and-why, the bold Testing and verification fold, decisive-line folds, the proof link and
   the one-sentence disclosure; the proof page lists the model per step.

## Non-blocking

- Keep the decision in `qubes_create_pixmap()` and extend the existing early return: accepted,
  done (one condition, uses `CREATE_PIXMAP_USAGE_BACKING_PIXMAP`, zero-size case kept).
- Harness off the branch, run as supplementary stub evidence: accepted; labelled as a stub test on
  the proof page.
- Wording of the comment and the claims: accepted for the PR text (facts sheet states what was
  measured). The code comment names `dump_window_grant_refs()` once, because a maintainer
  reading the condition needs to find the consumer; kept to one identifier.
- "No maintainer would take this" and "CI would never run it": accepted; rephrased as facts in
  the decision record ("the current CI configuration doesn't run it").
- Commit granularity and prefix: accepted. One commit because it is one logical change. Subject
  changed to `xf86-video-dummy: grant-share only window backing pixmaps`; the repository's log
  uses `xf86-video-dummy:` (131f362, a7d953a, 270ba11 by Simon Gaiser) and style-check warned on
  `dummyqbs:`. The PR title changes to match; `[perf:mid]` stays on the title only. The #233
  comparison is left out of the text unless its diff supports it.
- Known authorship, no trailer, one force-push: accepted. PR #280 has no reviews or comments
  (snapshot 2026-12-16T01:58Z); the judge pushes only the shape-reviewed tree.
