# FACTS: QubesOS/qubes-vmm-xen#226 (revision of 16 Dec 2026)

Written from the final diff (commit cf50c2ba on release4.3 b65c59e, tree 4e0ce031) and the proof page. Placement: V visible, T bold Testing and verification fold, F plain trace fold, P proof page only, X leave out. The whole body is written again; nothing of the current body is kept.

## Title
V: `Fix domctl lock leak in sequential domid patch [bug:low]` (the commit subject plus the priority tag).

## Symptom
V: On R4.3, once one domain creation fails because Xen ran out of domain IDs or because a toolstack asked for an explicit domain ID, every later toolstack operation that takes Xen's domctl lock hangs until dom0 reboots: starting, stopping and pausing qubes, `xl` commands.

## Who and when
V (one clause): Domain IDs run out after 32,751 allocations since boot. Patch 1011 never reuses an ID, and every qube start, disposable and stubdomain gets one, so this needs very long uptime. Xen already logs "out of available domid values, reboot the system" at that point. The Qubes toolstack doesn't send explicit IDs in normal use.
X: estimates of uptime, attack scenarios (none: dom0 is the only caller).

## Cause
V: Patch 1011 returns from do_domctl() on its three error paths (explicit domid, domids used up, domid not free). That skips the release of domctl_lock at the end of the function, so Xen retries every later domctl that needs the lock forever.

## Change
V: Set ret and break instead, so the normal unlock path runs. Only patch 1011 changes, and Marek's other lines in it stay as they are. main isn't affected: there the logic is in domid_alloc(), and do_domctl() handles its failure with break.
X: the PR's earlier version, any "changes since" note.

## Base
V or T (one clause, if needed): the branch is on release4.3 4.19.6-8 and merges cleanly into 4.19.6-9, whose only new patches (XSA-552) don't touch domctl.c.

## Verification
T (three to five sentences):
- Built the RPMs from release4.3 4.19.6-8 as is and with this commit, and booted each in a Qubes OS 4.3.2 dom0 running in a virtual machine. The shipped xen-hypervisor-4.19.6-7.fc41 was also booted as the before case.
- A test program in dom0 triggered each failure on a fresh boot (explicit domain ID 5, then creating domains until IDs ran out), then tried a locked createdomain and waited 20 seconds.
- Shipped and unpatched builds: the locked call never returned. On the unpatched 4.19.6-8 build, qvm-start of a qube then didn't finish within 120 s (qvm-start wasn't tried on the shipped build). With this commit: the locked call returned at once, qvm-start worked, and a test qube was created, started, ran a command, shut down and was removed.
- Not covered: no bare-metal boot; the 32,751 creations came from the test program, not from qubes started through qubesd; the -EEXIST path isn't reachable in normal use and wasn't exercised; the 4.19.6-9 merge wasn't built.
- Proof link: PROOF_URL
F: two plain folds below the bold Testing fold, decisive lines only, verbatim from the traces. Each starts with the commands (from scripts/t226.sh and t226hang.sh on the proof page: `./domctl-probe explicit` and `./domctl-probe exhaust` on fresh boots, then `timeout 120 qvm-start <qube>`). One line under each says each trigger ran on a fresh boot and the full traces, including the shipped 4.19.6-7 runs, are on the proof page.

Fold 1, "Before: release4.3 rebuilt without this commit" (traces/run-reverted8-explicit.log, run-reverted8-qvm-start.log, run-reverted8-exhaust.log):

```
-- xen-hypervisor-4.19.6-8.fc41.rcw2stock8.x86_64
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
qvm-start exit=124 (124 = still not started after 120 s)
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (5s)
[probe] after domid exhaustion: RESULT locked domctl did NOT return within 20 s -> domctl lock leaked
```

Fold 2, "After: release4.3 with this commit" (traces/run-after8-explicit.log, run-after8-qvm-start.log, run-after8-lifecycle.log, run-after8fresh-exhaust.log):

```
-- xen-hypervisor-4.19.6-8.fc41.rcw2merge8.x86_64
[probe] XEN_DOMCTL_createdomain(explicit domid 5) -> -22
[probe] after explicit-domid create: locked XEN_DOMCTL_createdomain -> 0 (d1)
[probe] after explicit-domid create: XEN_DOMCTL_destroydomain(d1) -> 0
qvm-start exit=0 (124 = still not started after 120 s)
lifecycle: OK
[probe] createdomain #32752 failed with -12; last domid handed out was d32751 (5s)
[probe] after domid exhaustion: locked XEN_DOMCTL_createdomain -> -12 (d65535)
[probe] after domid exhaustion: RESULT domctl lock free (locked domctl completed)
```
P: RPM hashes, build scripts, probe source and hash, sysrq reboots, KSM on at the lab's host (no timing claim beyond the 20 s wait), the 4.19.6-7 rebuild runs.
X: lab names, lane names, boot ids, the 12 Dec records, internal suffixes beyond the package names shown.

## Limitations
V: none needed beyond the T sentence.

## Kind and priority
[bug:low], set by the priority judge: only root in dom0 can trigger it, the effect is availability, and neither trigger occurs in common setups. No security claim anywhere in the body.

## References
V: `Fixes QubesOS/qubes-issues#11354` (exactly so, before the disclosure sentence).

## Disclosure
Added by the lane after the writer, last line: `Written with AI assistance: <...>.`
