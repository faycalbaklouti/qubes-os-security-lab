# CLOSE-XEN-REGULAR-20261221 lane notes

skills loaded: clear-human-communication, qubes-description-quality, qubes-maintainer-review, qubes-submission-council 2026-12-21T12:37Z (no context compaction happened)
model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, reasoning max; family.note: Fable unavailable at lane start)
hosts: aws2 qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636; lab host aws boot_id 01ef7bf1-d7c3-428f-b267-d98f2b13ad88
GitHub: anonymous API, 6 calls (issue #11439, five timelines), quota 54 left; GITHUB-SNAPSHOT taken_at 2026-12-21T11:56:06Z for the other four bodies.

## Fact check per issue (21 Dec, timelines read ~12:45 UTC)

| Issue | State, comments, events | Facts in the brief | Result |
|---|---|---|---|
| #11432 | open, 0 comments; events: our two labels and issue type, 09:06Z | Xen 4.19 PV host crash; fixed by 5642a6055c. xen.git: `git tag --contains 5642a6055c` gives 4.21.0-rc1 and later; PLAN.tsv row 80 "already fixed (4.21+); 4.19/4.20 with security@ since 18 Dec". Under the Qubes threat model a host crash is DoS (D4.2) | close |
| #11434 | open, 0 comments; events: ours only, 09:27Z | Linux xen-blkfront BUG; only the frontend qube crashes. Not xen.git, so no PLAN.tsv row (PLAN.tsv covers xen.git only, SUMMARY "Left out ... Linux"). Our RFC 0/2 is xen-devel 2026-12/msg00904 (12 Dec, subject "[RFC PATCH 0/2] xen-blkfront: survive a misbehaving backend", checked in the archive) | close; the link is that thread |
| #11436 | open, 0 comments; events: ours only, 10:05Z | msixtbl_pt_register NULL pdev->msix, host crash from a compromised stub domain. PLAN.tsv row 49: route "stubdom: pending user", series S12 4/6. The security@ mail was superseded (held/XEN-U39-05-mail.md, 11:23Z, the user's "Stubdom: Yes, xen-devel") | close; link = our proof page, no claim of a report (see below) |
| #11439 | open, 0 comments; events: ours only, 12:16Z | allocate_pirq multi-MSI count skipped for an explicit pirq, host crash from a compromised stub domain. PLAN.tsv row 47: "stubdom: pending user", S12 2/6. security@ mail superseded (held/XEN-U39-03-mail.md) | close; same link shape |
| #11403 | open, 0 comments; andrewdavidwong labelled it `C: Xen`, `needs diagnosis`, `affects-4.3` on 13 Dec; we renamed it 16 Dec | **Doesn't hold.** The bug is in Qubes OS's own QEMU patch 0005 in QubesOS/qubes-vmm-xen-stubdom-linux (author Marek Marczykowski-Górecki, 2022; line 51 `emul_mask` shift), still on main 33cfacfd. Upstream QEMU's `hw/xen/xen_pt.c` (master, v10.1.0, v9.2.0, v8.2.0) has no `emul_mask` code. So it isn't an upstream Xen bug and the issue tracker is where a Qubes patch bug belongs. No PLAN.tsv row either. | **skipped**, no item queued |

#11403 for the orchestrator: if the intent is still to close it, it needs a different text (a bug in a Qubes patch, minor, no PR) and the user's or orchestrator's decision, because closing it would drop the only record of a bug in Qubes-maintained code that a maintainer already triaged.

## Wording decisions

- "where the bug is followed now": PLAN.tsv routes #11436 and #11439 to "stubdom: pending user" and SERIES.md says "send nothing until the user decides". The orchestrator's held notes of 11:23Z say the user decided "Stubdom: Yes, xen-devel", but PLAN.tsv (12:12Z) wasn't updated to route them to xen-devel. The brief says to name a xen-devel report only if PLAN.tsv routes it there, so the comments link only our proof page ("The finding and its logs stay in ..."). If the orchestrator wants the line "It will be reported to xen-devel" added, that is a text change that needs a new council round.
- #11434: the link is our own RFC thread; the text calls it "My RFC patches", not an accepted fix (critic point 3).
- #11432: the version claim "4.21 and later" is backed by `git tag --contains` and the issue body.
- All four close as `not_planned` (nothing changed in Qubes OS); post_apply.py requires a state_reason for issues.

## Duplicate check

No item in JUDGE-QUEUE items, claimed, done, held, held-items, held-released, parked or prejudge comments on or closes any of these issues (grep for `qubes-issues#N` and `/issues/N`): the hits are the filings (XEN-QI-14, XEN-QI-45, XEN-QI-5-05, XEN-QI-5-03, T6-live) and the 16 Dec body edit of #11403. No closing comment of ours exists on any of the five threads (0 comments each).
