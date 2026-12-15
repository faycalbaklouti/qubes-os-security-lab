# PLAN: security note on QubesOS/qubes-core-admin#1013 (EXP-U41-01)

## Problem
With #1013, the `sriov-pool` feature on a disposable template makes qubesd assign a free SR-IOV VF to every new disposable of that template. The paranoid-mode restore qube (tag `backup-restore-mgmt`) may set features and properties on the qubes it restores but, by the shipped policy, may not assign devices, and the `qvm-backup-restore` manual says paranoid mode skips "PCI devices assignments"; so with #1013 a crafted backup restored with `--paranoid-mode` can still give disposables of a restored template a PCI device.

## Facts it rests on (all re-checked in this lane)
1. PR head b4f3f4ce unchanged (git ls-remote, 14 Dec 17:03 UTC); no comment since Zrubi's answer of 12 Dec 10:23 UTC. His announced rework moves the hook to `domain-create-on-disk`, still reading the template's feature.
2. `qubes/ext/sriov.py` reads `vm.template.features["sriov-pool"]`, picks a free VF and assigns it with mode `required`; nothing restricts who may set the feature.
3. `85-admin-backup-restore.policy` lines 15 and 17 allow `admin.vm.feature.Set` and `admin.vm.property.Set` from `@tag:backup-restore-mgmt` to `@tag:backup-restore-in-progress`; it has no device rule. Same file on the PR base and on release4.3 HEAD (4.3.55); main only adds `CreateInPool` lines.
4. Client: `qubesadmin/backup/restore.py` copies every feature of a restored qube as it is and tries its device assignments, logging failures; the paranoid wrapper (`qubesadmin/backup/dispvm.py`) filters neither. Paranoid mode's skipping of PCI assignments therefore comes from the policy refusing `admin.vm.device.*`. A backup only has to list the feature; no exploit of the restore qube is needed.
5. Shown: live on Qubes OS 4.3.2 the restore-tagged qube's feature and property calls were allowed and `admin.vm.device.pci.Assign` was refused; in the qubes-core-admin unit test setup a disposable of that qube got a VF on the PR head and none on the PR base.
6. (Added after round 1.) Today QubesOS/qubes-issues#9963 stops the chain: a paranoid-restored qube keeps `created-by-disp-backup-restore`, disposables copy their template's tags (`dispvm.py` l.405), and the created-by handlers raise `KeyError` for the gone creator. Our QubesOS/qubes-core-admin#1025 shows this live on 4.3.53; its first commit fixes it.

## Kind and priority: sec:low (D4.1, D4.2 re-judged)
Not DoS, not in-VM only, not dom0 acting on dom0, and not a privileged-by-design operation: the policy withholds device assignment from the restore qube on purpose and the manual lists PCI assignments as skipped; the PR adds an indirect path around both. Low: the PR is unmerged and under redesign, SR-IOV needs hardware and VFs set up in dom0, paranoid restore is rarely used, the backup must guess the VF's vendor:device ID, and the user must start a disposable from the restored template.

## Options
A. One top-level comment on #1013: effect first, security grounds, two sentences of evidence, a pointer to the existing dom0-only pattern, the proof link. Stays visible through the announced rework and sits with the design discussion.
B. One inline review comment on `sriov.py` line 181, where the feature is read. Line-anchored, as the maintainer-review skill prefers for line findings; but the rework will move this code, the thread then shows as outdated and collapses while the point still holds, and the point is about who may set the feature rather than about that line.
C. Tracker note only. Rejected: this is a verified security issue in code proposed for merge, the one case where a note on someone else's code is allowed (user, 14 Dec).

Maintainers' preference, with evidence: in this thread, design-level points are top-level comments (marmarek 11 Dec 11:28 and 12:30, ben-grande 11 Dec 23:08); the one inline comment (ben-grande, `dispvm.py`) is about a specific line that the rework replaces. `qubes/ext/admin.py` `on_tag_set_or_remove()` is the repository's existing "only dom0 may change this" check: on the PR base it covers `created-by-` tags, and QubesOS/qubes-core-admin#904 (merged by marmarek, cherry-picked to release4.3 after 4.3.53) extended it to the guivm, audiovm and relayvm prefixes. Pointing at #904 suggests a fix in the project's own idiom. `PROHIBITED_FEATURES` blocks dom0 too, so it doesn't fit.

Choice: A.

## The text (what goes where)
Visible, in this order: (1) one plain sentence on the effect and the manual's promise; (2) the grounds: who controls what (whoever made the backup; the restore code copies features as they are), the boundary (the restore qube may set features but not assign devices), the precondition; (3) what was shown, two sentences; (4) one way to close it: accept `sriov-pool` changes only from dom0 with an `admin-permission:admin.vm.feature.Set`/`Remove` handler, as `on_tag_set_or_remove()` does, which also covers the `domain-create-on-disk` version; (5) proof link; (6) the disclosure line with steps and models. Prose only, no table and no folds (the proof README has the table and the logs). About 150 words.
Left out: the PR's functional defects and the igb/xe/Xen findings (tracker only), how it was found, lab details, any opinion on merging, mentions of people.

## Proof folder (re-run in this lane, no lab or lane names)
Live policy check on a shared nested Qubes OS 4.3.2 dom0 with two role-named throwaway qubes, removed afterwards. Harness on four trees: PR base, PR head, PR plus the dom0-only check, and the check reverted. Must keep working: dom0 can still set and remove `sriov-pool`, and the restore qube can still set an ordinary feature. README written here, checked with `style-check --kind issue`.

## Decision after council round 1 (all three critics chose A; their blocking points are answered in round-1/RESPONSES.md)
Option A, one top-level comment, with these changes:
- Claims: the two shown halves with their tiers (live policy decisions on 4.3.2; VF assignment in qubesd's unit test setup with a fake VF), the #9963 condition stated plainly, the chain under "would". No claim of physical device access; no full paranoid restore claimed.
- Grounds: attacker as subject ("a malicious backup restored in paranoid mode"), what they control (the features; the restore sets them as listed), the boundary as a permission mismatch (may set features, no policy rule to assign devices; the manual line as support only), effect and limit ("a VF of host hardware that the user never assigned, and nothing else"), precondition (VFs in dom0 with the named ID; #9963 fixed or worked around; a disposable created).
- Fix: state the requirement, not a handler: changing `sriov-pool` should need the rights that assigning a PCI device to that qube needs. Name the simplest form (dom0-only, precedent #904) with its cost (refuses a management qube that may assign devices).
- Evidence example: the two journal lines (allowed feature call, denied device call).

Fix options weighed (for the plan only):
| Option | Covers | Cost |
|---|---|---|
| dom0-only admin-permission handler in the extension | every non-dom0 caller | refuses GUI or management qubes that may assign devices (admin-local-rwx gives both calls) |
| deny line for `admin.vm.feature.Set +sriov-pool` in 85-admin-backup-restore.policy | paranoid restore only, in the file that owns the restore rights | other feature-only grants stay open; one line per new device-driving feature |
| permission handler that evaluates the caller's `admin.vm.device.pci.Assign` right on the target (main has `AdminExtension.policy_allows()`) | exactly "needs device-assignment rights" | more code; release4.3 lacks the helper |
| configure the pool through a device assignment instead of a feature | the existing `admin.vm.device.*` policy decides | redesign; fits marmarek's start-time pool for any qube |

Preference evidence (links): top-level design comments https://github.com/QubesOS/qubes-core-admin/pull/1013#issuecomment-7618930814, #issuecomment-7620491034, #issuecomment-7638180267; the one inline, line-bound comment https://github.com/QubesOS/qubes-core-admin/pull/1013#discussion_r4895015326 (code the rework removes); protected tags merged by marmarek in https://github.com/QubesOS/qubes-core-admin/pull/904; marmarek on our paranoid-restore issue, "I'd say currently it works as intended" (https://github.com/QubesOS/qubes-issues/issues/11414#issuecomment-7696352602), the reason not to argue design beyond the manual's line.

Duplicate search (14 Dec, 17:05-17:20 UTC): GitHub org:QubesOS "sriov-pool" -> #1013 and qubes-issues#11293 only, no security remark in either (all 9 comments of #11293 read); repo:QubesOS/qubes-core-admin sriov -> #1013 only; no #1013 comment since 12 Dec 10:23 UTC; nothing in RESUBMIT-20261214/ACTIONS.md, tracker docs/submissions.md or the tracker tree; JUDGE-QUEUE holds only the two superseded EXP-U41 comment items.

Who writes and posts: the comment, README and these files are written by Claude Opus 5.5, because Claude Fable 5.2 declined this lane's turn (refusal fallback); never Gemini. A judge posts after a clean council record; the disclosure line takes its models from the lane records and the council rounds.

Evidence added after round 1: the harness now has five trees (PR base, PR head, PR head plus #1025 commit 1, plus the dom0-only check, check reverted) and two templates (with and without the creator tag). A live paranoid restore on a bare-metal host stopped early (no qubes-core-admin-client in the shared default disposable template); the README says the feature copy comes from the client code and points to the live restore in #1025.
