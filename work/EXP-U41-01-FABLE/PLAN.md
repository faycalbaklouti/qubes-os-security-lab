# PLAN: one security note on QubesOS/qubes-core-admin#1013

Written by Claude Fable 5.2 on 14 Dec 2026. It replaces the plan that Claude Opus 5.5 wrote in this lane's first attempt (council rounds 1 and 2 judged that version). The decision is the same; the evidence is new.

## Problem

#1013 adds the `sriov-pool` feature: a disposable template that has it gives each new disposable a free SR-IOV virtual function (VF) as a required PCI device. A backup restored with `qvm-backup-restore --paranoid-mode` may set features on the qubes it restores but may not assign devices, so with #1013 such a backup gets a PCI device assigned after all.

## Facts

1. PR: open, base `release4.3` at 16d5a733 (tag v4.3.53), head b4f3f4ce, one commit. Seven comments and one review, the last on 12 Dec 10:23 UTC. Nobody has mentioned backups, restore or permissions. Zrubi's announced rework moves the hook to `domain-create-on-disk` and keeps the feature.
2. `qubes/ext/sriov.py` reads `sriov-pool` from the disposable's template, picks a free VF and assigns it with mode `required`. Nothing checks who set the feature.
3. `qvm-backup-restore` sets every feature that the backup lists (`qubesadmin/backup/restore.py`) and tries the backup's device assignments. In paranoid mode the restore runs in a disposable whose policy (`85-admin-backup-restore.policy`) allows `admin.vm.feature.Set` and `admin.vm.property.Set` on the qubes being restored and has no device rule. The manual says the mode defends "against potentially compromised backup" and skips "PCI devices assignments".
4. Shown live on Qubes OS 4.3.2 (qubes-core-dom0 4.3.53, the PR's base) with an emulated igb NIC and two VFs: a paranoid-mode restore of a backup that has a disposable template with `sriov-pool` and with one VF assigned. The feature call was allowed and the device call was refused. Without the PR a new disposable of the restored template had no PCI device. With the PR's files installed it had a VF, assigned as `required` and present inside the started disposable. With a dom0-only check added, the restore couldn't set the feature and the disposable had no device. The runs and their logs are listed in the proof README.
5. Today QubesOS/qubes-issues#9963 stops the step before: creating a disposable from a template restored in paranoid mode fails with `KeyError: 'disp-backup-restore'`, with and without the PR. The runs used the workaround from that issue (replace the creator tag in dom0); the fix is the first commit of our QubesOS/qubes-core-admin#1025.
6. Unit level (qubes-core-admin test classes, fake VF, five trees): the PR base with the #9963 fix gives no device, the PR head with the same fix gives the VF, the check removes it.

## Kind and priority: sec, low (D4.1, D4.2)

Attacker: whoever made a backup that the user restores in paranoid mode, the mode for backups the user doesn't trust. They control the features and properties of the restored qubes and the content of those qubes. Boundary: the restore disposable has no right to assign devices, and with the PR a feature makes dom0 assign one to a qube whose content comes from the backup. Precondition: the PR is merged, dom0 has free VFs with the ID named in the backup, #9963 is fixed or worked around, and the user creates a disposable from the restored template. Shown: fact 4.

It is none of the D4.2 exclusions: no denial of service, not confined to one qube, not dom0 acting on dom0. Assigning devices is a privileged operation, and that is the point: a caller without that privilege causes it. Priority is low because the code is unmerged, the setup is opt-in on both sides (SR-IOV VFs, paranoid-mode restore), and #9963 blocks the path until it is fixed or worked around.

## Options

| | Option | For | Against |
|---|---|---|---|
| A | One top-level comment on #1013 | sits with the design discussion and stays visible through the rework | adds a ninth voice to a busy thread |
| B | One inline review comment where `sriov.py` reads the feature | anchored to code | the rework moves that code, the thread then collapses as outdated, and the point is about who may set the feature |
| C | Tracker note only | no noise for maintainers | a verified security problem in code proposed for merge would go unsaid; the 14 Dec rule allows one short note for exactly this case |

Maintainers' preference: design points in this thread are top-level comments ([marmarek](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7618930814), [marmarek](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7620491034), [ben-grande](https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7638180267)); the one inline comment is about a line that the rework replaces. ben-grande asked that the first implementation be designed for the wider case from the start, so a permission question belongs in the design discussion now. All three critics chose A in rounds 1 and 2.

**Choice: A.**

## What the comment says

Plain paragraphs, no headings, no table, one example, one link:

1. The effect, with the attacker as subject, then how the feature gets there and what the policy and the manual say.
2. What was tried and seen: the two journal lines of the restore (feature allowed, device refused), the #9963 step and its workaround, the VF in the disposable, and the same steps without the PR.
3. The precondition (free VFs with the named ID).
4. The question: should setting `sriov-pool` need the same permission as assigning a PCI device? One known way (a dom0-only check, as for the protected tags of [#904](https://github.com/QubesOS/qubes-core-admin/pull/904)) with its cost (it also refuses a management qube that may assign devices). No handler is prescribed: the PR is someone else's and under redesign.
5. The proof link, then the disclosure line with steps and models.

Left out: the PR's functional defects, the other SR-IOV findings of the audit, severity words, how it was found, lab details, mentions of people.

An unsourced design rule drew "I'd say currently it works as intended" on [qubes-issues#11414](https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602). So the comment rests on the shipped policy and the manual's own line, and asks instead of asserting.

## Proof folder

Live runs first (scripts as run, their logs), unit tests second (five trees, runnable in a container), the two small diffs used as test aids (`fix-9963.diff`, `dom0-only-check.diff`), and a README. No lab host names, no qube names other than role names.

## Record

Round 1 (plan) and round 2 (prose) judged the earlier version: both blocking, every point answered in the round's RESPONSES.md. Round 3 and later judge this version.
