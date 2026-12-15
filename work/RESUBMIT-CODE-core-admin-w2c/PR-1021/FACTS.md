# Facts for the prose step: QubesOS/qubes-core-admin#1021

Written by the code author (Claude Fable 5.2) on 14 Dec 2026 after the shape round said "ship" for
tree 3fda70f6. Sources: the final diff, the lab logs of 14 Dec, the probes in `evidence/` and the
unit logs named below. The body now on the PR is not a source; the last section lists what it gets
wrong for the new commit.

## State of the PR

- Open, base `main` d6f47cb4, head 5a27130c (one commit, 11 insertions and 1 deletion). No review,
  no inline comment, no comment by a person (one Codecov comment). Read 14 Dec 20:02 UTC and again
  15 Dec 09:58 UTC, unchanged.
- The revision replaces that commit with one new commit, tree 3fda70f6, 56 insertions: 3 lines in
  `templates/libvirt/xen.xml` and a 53-line test. `templates/libvirt/devices/block.xml`, which the
  commit on the PR changed, is untouched now.
- Main today (a9419362) still has the bug; the branch merges cleanly there and
  `qubes/tests/vm/qubesvm.py` passes on the merge (105 passed, 7 skipped). Upstream main fb2b66d8
  (15 Dec) changes neither file, and the branch merges cleanly there too.

## Fact list (D1.1). V = visible, F = fold, P = proof folder only, X = leave out

1. Symptom (V, first sentence, no code name): a block device that its backend qube offers read-only
   is attached writable when a qube has a required assignment for it.
2. Who and when (V): a qube with `qvm-block assign --required` for a device of another qube, when
   that backend reports the device read-only (QubesDB `mode=r`) and the assignment doesn't say
   `read-only=yes`. `qvm-block attach` and auto-attach are not affected: they make such a device
   read-only by default and refuse `read-only=no`.
3. What the write reaches (V, one sentence): on a loop device made read-only with
   `blockdev --setro`, the write from the frontend qube lands in the backing file. With
   `losetup -r` the loop driver refuses the write by itself.
4. Cause (V): a required device goes into the libvirt config at qube start with the options of its
   assignment. It never passes `pre_attachment_internal()`, where dynamic attach applies the
   device's mode.
5. The change (V): where `xen.xml` renders required block devices, a device in mode r gets
   `read-only=yes`, also when the assignment says `read-only=no`. The stored assignment is not
   changed.
6. Why this design (V as one clause; a maintainer would ask why not `block.xml`): `block.xml` is
   rendered on detach too. The commit on the PR put the check there, and detaching a device that
   was attached writable then read the backend's mode, could render `<readonly />`, and failed when
   the backend's QubesDB was gone (`evidence/detach_probe.out`). Refusing to start the qube instead
   of attaching read-only would be a behaviour change beyond the bug.
7. Verification (V: one or two sentences and at most one small table; F: the runs):
   - Qubes OS 4.3.2 lab, 14 Dec: stock `qubes-core-dom0` 4.3.53, the same version rebuilt with these
     three template lines (the installed `xen.xml` has the sha256 of that build), stock again. A
     backend qube offers a loop device made read-only with `blockdev --setro`.

     | Required assignment | stock 4.3.53 | with the change |
     |---|---|---|
     | no `read-only` option | writable; the write reaches the backing file | `<readonly/>` in the libvirt config; the write fails with "Operation not permitted" |
     | `-o read-only=no` | writable; the write reaches the file | read-only; the write fails |

     After the stock package was restored, both cases were writable again.
   - Normal use, same result with both packages: attach read-write and detach; attach with `--ro`;
     detach after the backend marked an attached device read-only; required assignment of a
     writable device, also after a restart; required with `--ro`; auto-attach at start.
   - Unit tests on the new commit: `test_617_libvirt_xml_required_block_read_only` passes (whole
     module: 103 passed, 7 skipped). It fails with the template of main and with three wrong
     variants: one that leaves `read-only=no` alone, one that changes the stored options, one that
     makes every required device read-only (`logs/1021-final-arms.txt`).
   - black passes; mypy reports no issues; pylint reports only five Sphinx import errors that the
     test container has on main as well (`logs/ci2-new-1021.log`). GitLab CI runs the full lint.
8. Limits (V: at most one):
   - With an assignment that says `read-only=no`, the device is now read-only without a message at
     qube start; dynamic attach refuses that combination with an error.
   - The 14 Dec run is in a nested lab, with PVH qubes and a 4.3.53 package; no package built from
     main was installed. The first version was also run on bare metal on 12 Dec.
9. References:
   - No qubes-issues ticket exists, so no `Fixes` line.
   - release4.3 is affected, and the commit applies there cleanly.
   - Proof folder for this revision: `proof-for-publish/QubesOS__qubes-core-admin__1021` in the
     lane dir (to be published by the judge; README.md there). Earlier folder, first version:
     https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a11cde0bd004b06e66046526b533b04fc46a7807/proofs/QubesOS__qubes-core-admin__required-block-ro-and-busy/README.md

## Title

`ext/block: attach required read-only devices read-only [bug:low]`: the commit subject plus the tag
the PR has. The tag was checked on 14 Dec by the cross-family check of the sec-kind sweep, which
kept `[bug:low]` (the write access comes from a required assignment that dom0's administrator made
without `--ro`). This lane queues no tag change.

## Trailer facts

- Model line, from the records (attribution.json of RESUBMIT-ATTRIB, this lane's transcripts, the
  council summaries):
  finding by Gemini 4 Carbon (lane EXP-U2, 12 Dec);
  verification by Claude Fable 5.2 (lane EXP-U2-ver on 12 Dec; this lane's lab run and unit arms on
  14 Dec);
  patch by Claude Fable 5.2 (14 Dec; it replaces the 12 Dec patch by Claude Opus 5.5);
  review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 (14 Dec, council rounds 1 and 2),
  Gemini 4 Neon and Gemini 4 Carbon (round 3), Gemini 4 Neon and Claude Opus 5.5 (shape round 4),
  and GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (15 Dec, shape round 5 on the same tree);
  text by the model of the prose step.
- `Written with AI assistance.` last.

## Folds for the new body (one per run, role names, from the proof folder)

1. Before, stock 4.3.53: `block-stock-before.log`.
2. After, with the change: `block-patched.log` (cases A2 and A3, then normal use R1 to R6).
3. Stock restored: `block-stock-after.log`.
4. Unit tests and lint: `unit-arms.txt`, `lint.txt`.

## What the body on the PR gets wrong for the new commit

- "This adds `or device.mode == 'r'` to that condition" and "the same package rebuilt with only
  this template line": the change is in `xen.xml` now, three lines.
- "`qubes.tests.devices_block` passes 57/57" and "The new test fails with the template from main":
  the test is in `qubes/tests/vm/qubesvm.py` now.
- Its numbers are from the 12 Dec bare-metal run of the old commit.
- The paragraph about a device that another qube has attached (#840) is about another problem.
- 294 visible words, host details in the visible text, no `Models used:` line.

Edited on 15 Dec by Claude Opus 5.5 (the lane's writer while Fable 5.2 is unavailable): three facts brought up to date (the PR read again, upstream main fb2b66d8, the reviewers of each round, with the shape round 5 rerun on the same tree). Nothing else changed.
