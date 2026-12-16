# QubesOS/qubes-core-admin#1029: rewrite (the earlier rework's code, split into a fix commit and a tests commit)

Decision by the code author of this round, Claude Opus 5.5, 16 Dec 2026. Opus writes because Fable access is constrained (writer gate, `family.note`). The code itself is the earlier rework's (Claude Fable 5.2, with test lines and one docstring word by Claude Opus 5.5 that Fable read and kept); this round adds no code line.

## The PR today

Open, head 639dab77, one commit on d6f47cb4, +169 -12 in four files. It is the head the earlier rework read on 14 Dec. No review and no comment by a person, only the codecov bot. The issue is user-reported: QubesOS/qubes-issues#6829 (open, labelled `security` and `waiting for upstream`), with the maintainers' discussion on its duplicate #10459.

## Why the head doesn't stay (earlier rework, still valid)

- 98 test code lines for 20 non-test lines, three test blocks written three or four times, and the filter line written a third time in `qubes/app.py` (C3.7, C4.3).
- It moves the existing "new netvm is halted" check into a new method: 12 moved lines a stopgap doesn't need.
- Fix and tests are one commit (C4.7); `vm/net:` prefix the file's history doesn't use.

## What ships: the earlier rework, read again

The held item RESUBMIT-CODE-core-admin-1029 has a one-commit revision (bb91b99f, tree 655b64f8). I read it again against `qubes/vm/mix/net.py`, `qubes/app.py` and `qubes/vm/qubesvm.py` on `main` 54618967 and would write the same code:

1. Owner: `NetVMMixin.on_property_pre_set_netvm()` ("Run sanity checks before setting a new NetVM"). Every way netvm changes reaches it: a set, a reset (it fires `property-pre-set:netvm`), and a `default_netvm` change (`Qubes.on_property_pre_set_default_netvm()` fires it on each qube that uses the default).
2. Reused: `QubesVM.is_running()`, `QubesVM.stubdom_xid` and `self.app.vmm.xs`, read as `stubdom_xid` itself reads xenstore; `qubes.exc.QubesVMNotHaltedError` for the refusal; the fixtures of `TC_00_NetVMMixin` and `TC_90_Qubes`.
3. Siblings: the existing check in the same handler refuses a change to a stopped net qube for every running qube alike, so a `default_netvm` change never got past the first running qube. The new check refuses per qube, so the `default_netvm` handler asks every qube before the first one detaches (without that, a refusal halfway left the earlier qubes detached; seen live by the earlier lane).
4. Places changed: one method beside the handler and one call in it; the `default_netvm` handler; one test in each of the two existing classes.

Checked on the base: `is_running()` comes before `stubdom_xid`, because that property returns its cached domid before it looks at the running state. Only `QubesVM` subclasses have `netvm` (through `NetVMMixin`); `AdminVM` and `RemoteVM` don't, so the direct call in the `default_netvm` loop reaches only qubes that have the method. The check reads neither `vmm.is_xen` nor `offline_mode`: `main` has `is_xen` and `release4.3` doesn't, and an earlier form that read it raised `AttributeError` on every netvm change in the first live run.

Why xenstore and not `virt_mode` or the `os` feature: an HVM whose PV driver has unplugged the emulated card switches correctly today, and ben-grande wrote on #10459 that "checking for HVM virt_mode is not enough reason" (https://github.com/QubesOS/qubes-issues/issues/10459#issuecomment-3755129181). The stubdomain's interface tells the two apart.

## The split (C4.7)

1. 2e83cc6b `Refuse netvm change while the stubdomain has a vif`: `qubes/vm/mix/net.py` and `qubes/app.py`, with the reviewed commit message of bb91b99f unchanged (bare `QubesOS/qubes-issues#6829` line: a stopgap, not a fix).
2. 0a6ccb7c `tests: refuse netvm change while the stubdomain has a vif`: `test_147` in `TC_00_NetVMMixin`, `test_210` in `TC_90_Qubes`.

Tree of commit 2: 655b64f80aa12ca887177435cf811490ce41c748, identical to bb91b99f's tree. The live package was built from the tree before council round 3 (fdbe8d38), whose two non-test files are the same git blobs (`checks/tested-tree-vs-final.txt` of the published proof `proofs/QubesOS__qubes-core-admin__1029-r2`). The live run is not repeated.

## Sizes

`git diff --shortstat` against the base: PR head 4 files, 169 insertions, 12 deletions; revision 4 files, 109 insertions, 12 deletions. Of the 54 changed non-test lines, 31 are the existing loop body re-indented (`git diff -w`: 9 added and 2 removed lines in `qubes/app.py`).

## Behaviour changes beyond the symptom (go into FACTS.md)

- A `default_netvm` change or reset is refused as long as one affected HVM runs on the default net qube, and the error names that qube.
- A paused HVM on its emulated card is refused at once, where the change used to be deferred until it resumed. Read from the code (the check runs before the paused branch), not run.
