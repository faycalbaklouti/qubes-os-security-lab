# PR-49 decision: rewrite

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T02:36Z
guide read: qubes-core-vchan-xen 2026-12-16T02:36Z (code skill references/repos/qubes-core-vchan-xen.md)
writer: anthropic/claude-opus-5-5 (Fable unavailable at lane start, see lane family.note)

## State read (16 Dec 02:3x UTC, GitHub snapshot taken 01:58Z)

- QubesOS/qubes-core-vchan-xen#49 open, not a draft, head `505731685e9f`, base `main`,
  one commit, no comments, no reviews, no labels, `mergeable: CONFLICTING` (upstream merged #48
  as `4a64dca` and `866285a` on 28 Nov; main is still `866285adb878`).
- Nobody asked for a change, so no reply goes with the revision.
- Earlier rework: VCHAN-49-REV (held 14 Dec, only because non-security work was paused) left
  `aa5f0b9` on `866285a` with a three-build nested proof.
- Duplicate check: docs/submissions.md lists #49 as our only PR in this repository; JUDGE-QUEUE
  holds only the held `VCHAN-49-revision`, which this item replaces.

## Why rewrite, not keep

1. Provenance. The rebased code is UPSTREAM-DELTA-REVIEW-20261214's candidate `079bfdbb`
   with one comment changed by VCHAN-49-REV (Opus 5.5, 250 turns). The candidate is a rebase of
   the original #49 code from EXP-U49. In that transcript, 9 of the 11 assistant turns that touch
   `io.c` or `evtchn_fd_status` together with an edit, write or commit ran on Gemini (gemini-4-neon 5, gemini-4-carbon 4; claude-fable-5-2 2). The
   candidate lane itself has no transcript on aws2. Under the brief this code counts as Gemini or
   unverified, so this lane writes every changed line again.
2. Shape. The candidate issues EVTCHNOP_status in two places, each with its own "try
   IOCTL_EVTCHN_STATUS, else libxenctrl" logic (`libvchan__check_domain_alive()` and
   `libvchan_is_open()`), plus a separate lazy-open helper and a status-to-state helper. One
   function that owns "ask Xen for an event channel's status" removes the second copy (C3.7).
   `libvchan__use_xc_at_init()` is used only in init.c but exported from io.c; it can be static.

## What stays (behaviour, from the proof that VCHAN-49-REV ran)

- dom0 (`control_d` in /proc/xen/capabilities) and stubdomains open libxenctrl at init as today,
  so #48's domctl dying check and @releaseDomain watch don't change.
- Other domains don't open /dev/xen/privcmd at start. Event channel status goes through
  IOCTL_EVTCHN_STATUS on /dev/xen/evtchn (the vchan's fd once connected, a client's own fd while
  it waits). On ENOTTY/ENOSYS libxenctrl is opened once, lazily. Where that also fails (or
  hypercalls return EPERM), `libvchan_is_open()` relies on the ring flags.
- One commit. The repository has no unit tests (guide: CI builds packages only), so no test
  commit exists to split out; the old mock ASan/UBSan harness was never in the PR.

## Shortstat

- PR head `505731685e9f` against its merge base: 3 files, +174 -19.
- Rebased candidate `aa5f0b9` against main `866285a`: 3 files, +179 -22.
- Rewrite, final tree `4871cd114c07bf424dde0f75be859510c9688324` (commit `9abc46f9a024`, parent
  `866285adb878`): 3 files, +108 -29. Smaller than the candidate; 137 changed non-test lines.

## The rewrite (written in this lane by anthropic/claude-opus-5-5)

Owner note (C1.2): (1) Owner: `libvchan__check_domain_alive()` and `libvchan_is_open()` in
vchan/io.c, which already query EVTCHNOP_status. (2) Reused: `libvchan__domctl_alive()` (now
takes a NULL handle), `libxenvchan_fd_for_select()`, the existing ring-flag handling.
(3) Siblings: `libvchan__watch_peer_death()` / `libvchan__arm_death_watch()` are dom0 only and
unchanged apart from the call signature. (4) Places changed: io.c, init.c, the private header.

- `libvchan__evtchn_status()` (io.c, static) is the one place that issues EVTCHNOP_status: the
  ioctl when the Linux UAPI header `<xen/evtchn.h>` defines `IOCTL_EVTCHN_STATUS` and libxenctrl
  isn't open, else libxenctrl, opened on first use. -2 means neither device could be opened.
- `use_xc_at_init()` (init.c, static): dom0 (`control_d`) and stubdomains keep today's init. A
  missing /proc/xen/capabilities means "not dom0": qubes don't mount xenfs (found by the e2e run).
- `libvchan__check_domain_alive(ctrl)`: ESRCH or -2 means dead (fail instead of waiting forever).
- `libvchan_is_open()`: only EPERM from the query falls back to the ring flags.
- No local ioctl definition and no stored descriptor: a waiting client opens /dev/xen/evtchn for
  one call.

Why 141 changed lines and not 1-5 (C3.1): the smallest variant (map EPERM to "can't tell") leaves
privcmd open in every agent, which is what QubesOS/qubes-issues#9717 wants gone; the rest is the
init decision in both constructors, the one helper, and its two callers.

Duplication (C3.7), `git grep -c` lines under vchan/: `xc_evtchn_status(` 2 on main (two calls),
2 on the branch (one call in the helper plus its comment); `IOCTL_EVTCHN_STATUS` 0 on main, 3 on
the branch (one `#if`, one ioctl call, one comment); `libvchan__check_domain_alive(` 7 on both
(5 call sites, definition, prototype); `xc_interface_open(` 2 on main, 3 on the branch (the third
is the lazy open in the helper, the only place outside init).

## Council

Round 1 plan, round 2 patch, round 3 patch: all three blocking (GPT 6.3 Astra), every point
answered in RESPONSES.md. Round 3's two code points and the xenfs finding were fixed on tree 4871cd11, which no council
round has reviewed. The three-round limit is reached, so the item is queued with a held note.
