# EXP-U41-ver: adversarial verification of EXP-U41 (SR-IOV: igb, qubes-core-admin#1013, xe, Xen)

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| EXP-U41-02 igb: untrusted VF takes PF RAR[0] and sibling-VF unicast; VF filters survive CLR, FLR and rebind | confirmed for Linux (downgraded from "High"); not reachable on default Qubes | Live repro on emulated hardware: QEMU 8.2.2 `-device igb` (82576), stock v6.18.66 + v7.4-rc7, reference-patch arm + reverted arm (`logs/igb/run-*.log`). No real silicon. | sec:low (Linux) | mail: anonymous `[RFC PATCH net]` to intel-wired-lan + netdev, only after a Fable implementation lane rewrites the patch (queue item `EXP-U41-ver-igb-vf-mac-filter-rfc-mail`) | `proof-for-publish/linux__igb__vf-mac-filter-takeover-and-reset-leak/` |
| EXP-U41-01 #1013: paranoid-mode restore qube can set `sriov-pool`, so disposables of a restored template get a VF | confirmed (downgraded from "Medium") | Live policy on a nested Qubes 4.3.2 dom0 (`logs/pr1013/live-policy-qubes-4.3.2.log`) + harness on real qubesd code, 3 trees (`logs/pr1013/chain-wt-{pr,base,fix}.log`). Whole chain not run live: #1013 isn't packaged and the lab has no VF. | sec:low | comment: one short note on QubesOS/qubes-core-admin#1013 (queue item `EXP-U41-ver-pr1013-sriov-restore-comment`) | `proof-for-publish/QubesOS__qubes-core-admin__1013__sriov-pool-paranoid-restore/` |
| EXP-U41-03 #1013 functional defects (PF/VF conflict, lease after failed start, spec, CI) | not security; not re-run | Finder's container tests only | bug (no tag needed) | tracker only (`tracker-notes.md`); removed from the #1013 comment | none |
| EXP-U41-04 xe PF: no `pci_vfs_assigned()` check, async VF FLR race | unconfirmed (source only, no hardware) | Source read, mainline `xe_pci_sriov.c` (`logs/xe_pci_sriov.mainline.c`) | none (unverified) | tracker only (`tracker-notes.md`) | none |
| EXP-U41-05 Xen `assign_device()` has no PF/VF checks | refuted as security (dom0-only hypercall, intended design) | Source read, Xen stable-4.19 `pci.c` (`logs/xen-pci.stable-4.19.c`) | none | tracker only (`tracker-notes.md`) | none |

STATUS is written last. Queue items: `JUDGE-QUEUE/items/EXP-U41-ver-*.json`. Planned texts: `planned/`.

## Who did what (models)

- Finder lane EXP-U41: its transcript (`/srv/lanes/EXP-U41/out.jsonl` on aws2) has 229 Gemini 4 Neon and 135 Claude Fable 5.2 assistant messages. The finder's patches, PoCs, reports, planned texts and both queue items were written by Gemini 4 Neon, although its SUMMARY credits Fable. None of them may be submitted as they are.
- This lane: Claude Opus 5.5 did the intake, source reads, duplicate searches, the #1013 harness on three trees, the live policy run, the aws3 kernel builds and the four igb arms (including the rerun with PATH fixed after the first run lacked `ethtool`). One Opus turn was declined under the provider policy while reading the igb results. That turn reran on Claude Fable 5.2, which read the igb results, checked the paranoid-mode manual and the Fixes tags, wrote the verdicts, both proof READMEs, the planned texts, the tracker notes, this SUMMARY and the queue items. No Gemini model wrote anything in this lane.
- Cross-family: the finder was effectively Gemini and the verifier Anthropic (Opus and Fable), so a second family has reviewed both security items.

## EXP-U41-02 igb (Linux driver), details

Attacker: a guest that has an igb VF passed through (82576 or I350), with the defaults (trust off, no MAC set by the host admin). Boundary: guest to host. It moves the host PF's unicast receive entry (RAR[0]) to its own pool, gets copies of other VFs' unicast, and leaves filters that the next tenant of the VF inherits. Shown on emulated hardware only. The arms (3 frames per probe, `logs/igb/run-<arm>.log`):

| Probe | v6.18.66 | v7.4-rc7 | reverted | reference patch |
|---|---|---|---|---|
| T1 PF MAC after VF0 filter add | PF 0/3, VF0 3/3 | PF 0/3, VF0 3/3 | PF 0/3, VF0 3/3 | PF 3/3, VF0 0/3 |
| T2 VF1 MAC after VF0 filter add | VF1 3/3, VF0 3/3 | same | same | VF1 3/3, VF0 0/3 |
| T4 deleted macvlan filter | 3/3 | 3/3 | 3/3 | 0/3 |
| T4 old filters after unbind + FLR (`reset_method=flr`, write ok) + rebind | 3/3 | 3/3 | 3/3 | 0/3 |
| T4 new tenant's own MAC (regression) | 3/3 | 3/3 | 3/3 | 3/3 |
| T5 PF MAC with admin MAC on VF0 (mitigation) | PF 3/3, VF0 0/3 | same | same | same |

How I tried to refute it:
- Design. Untrusted VFs without an admin MAC may add filters by design (4827cc37796a). Taking the PF's own entry and keeping filters after reset are not part of that design, and the CLR request is broken by 584af82154f5: `is_valid_ether_addr()` runs before the switch, and igbvf sends CLR with a zero address. The kernel log shows `VF 0 attempted to set invalid MAC filter` for every clear request on stock kernels.
- Freshness. Mainline v7.4-rc7 (0c2bc7e77f8a), net, net-next and the Intel net-queue and next-queue trees have the same code. Kernel.org tarball sha256 checked.
- Duplicates. A web search for an igb VF MAC filter fix in 2021-2026 found only 584af82154f5 and its stable backports. lore and git.kernel.org commit views sit behind a bot wall, so the lore search is partial.
- Real hardware. RAR[0] gets a new pool select in a single register write, which the datasheet defines. Delivery when one frame matches two RAR entries in different pools (T2) is QEMU behaviour and wasn't checked on silicon.
- Qubes. 4.3 has no SR-IOV support, dom0 hides NICs by default (90qubes-pciback), and no Qubes kernel patch touches igb. A default Qubes system is not affected.
- Priority. low: old 1 Gbit NICs, it needs a host that gives VFs to untrusted guests without admin MACs, and a documented mitigation exists.

The finder's claim of a "live repro in nested Qubes 4.3.2" isn't something this verification relies on. Every verdict above rests on my own arms.

## EXP-U41-01 qubes-core-admin#1013, details

Attacker: the content of a backup restored with `--paranoid-mode`. The `qvm-backup-restore` manual says that mode defends against a compromised backup and skips "PCI devices assignments". Boundary: the restore disposable (tag `backup-restore-mgmt`) may set features and properties but not assign devices. Precondition: #1013 merged, VFs enabled in dom0 with a guessable vendor:device ID, and the user starts a disposable from the restored template.

Live (nested Qubes 4.3.2 dom0, qubes-core-dom0 4.3.53, qrexec-dom0 4.3.15, policy sha256 6b899b5f...): `admin.vm.feature.Set+sriov-pool` and `admin.vm.property.Set+template_for_dispvms` were "allowed to dom0", `admin.vm.device.pci.Assign/Attach` were "denied: no matching rule found", and dom0 showed the feature set. Without the tag, the feature call was denied (control).

Harness (Fedora 41 container, real qubesd Admin API handlers and `DispVM.from_appvm()`): on PR head b4f3f4ce the disposable got `dom0:00_03.1 mode=required`. release4.3 16d5a733 gave none. PR + dom0-only check (`harness/dom0-only-guard.diff`) gave PermissionDenied and none. dom0 can set the feature on all trees.

How I tried to refute it: the client restore code (`qubesadmin/backup/restore.py` l.2179) copies all features as they are, and `dispvm.py` (paranoid mode) doesn't filter them. `PROHIBITED_FEATURES` in `qubes/ext/admin.py` doesn't list `sriov-pool`, and it would block dom0 too, so it isn't the right fix place. `fire_event_for_permission` passes the caller, so an AdminVM check in the extension does what's needed. Duplicates: nothing on SR-IOV in `tracker/docs/submissions.md`, JUDGE-QUEUE or the tracker. GitHub search shows #1013 open and qubes-issues#11293 (vGPU feature request), with no comment raising this. Priority low: the PR is unmerged and maintainers asked for a redesign, the feature is opt-in, and the attack needs a guessable VF ID and a user action.

The finder's planned comment was long, Gemini-written and mixed in non-security review points (EXP-U41-03, -04). The new planned comment (`planned/pr1013-comment.md`) covers only the security point. If the redesign drops the `sriov-pool` feature model, the comment should be dropped.

## Lab resources (removed)

Removed on 2026-12-14 at 16:16 UTC (`logs/cleanup.log`). On aws3, `/srv/qubes-lab/runs/EXP-U41-ver` (6.0 GB of sources, builds and initramfs) was deleted, and no QEMU process was left. On the nested lab dom0 there are 0 test qubes, no policy files of ours, and `/root/e2e/exp-u41-ver` was deleted. On aws2, `/var/tmp/exp-u41-ver` (clones and worktrees, 51 MB) was deleted. The chain containers ran with `--rm`. The podman image `localhost/exp-u41-test:f41` was kept: the finder lane built it, and others may still use it.

Note for the orchestrator: a forked reflection run of this session (`omo -p --fork ... reflection-task.md`, model Opus 5.5) wrote files under `/srv/lanes/EXP-U41-ver/work/verification/` on aws2 while I worked, although its task allows writes only to its memory dir. Those files are not part of this lane's output, and nothing in this folder comes from them.
