# FACTS: QubesOS/qubes-vmm-xen#226 (revision of 15 Dec 2026)

For the prose step (Claude Opus 5.5 or Fable): write the PR body again from these facts and the final diff (D2.9). The body on the PR today was last edited on 12 Dec by Gemini 4 Carbon (attribution record), so none of its text may be kept. Place: V visible, F fold, P proof folder only, X leave out.

## Title
V: `Fix domctl lock leak in sequential domid patch [bug:mid]` (unchanged; it is the commit subject plus the tag).

## Symptom
V: On R4.3, after one domain creation fails because a toolstack asked for an explicit domain ID or because Xen ran out of domain IDs, every later toolstack call that needs Xen's domctl lock hangs until dom0 reboots. `qvm-start` of any qube doesn't return.

## Who and when
V: R4.3 systems only. The domain IDs run out at the 32,752nd domain creation attempt since boot: every qube or disposable start, and every stubdomain, takes a new ID, and patch 1011 never reuses one (on purpose: "reboot the system"). Without this fix that point turns from "can't start new qubes" into "toolstack hangs".
X: estimates of how long a system must run to get there.

## Cause
V: Patch 1011 (Qubes' "Always allocate domid sequentially") returns from do_domctl() on three errors, which skips the release of the domctl lock at the end of the function. Xen then retries every later domctl that needs the lock as a continuation, forever.

## Change
V: Set ret and break instead of return, so the normal unlock path runs. Only patch 1011 changes. main is not affected: there the logic is in domid_alloc(), and do_domctl() handles its failure with break.
F/P (only if asked): the earlier version of the PR also moved a brace and changed "! is_free_domid" to "!is_free_domid" in Marek's lines; the revision keeps his lines as they are. Never as "Changes in v2".

## Why this design
V (one clause, if needed): it restores the "ret = error; if ( cond ) break;" pattern that the upstream code replaced by 1011 used, and edits 1011 in place, as Marek does for Qubes patches (d648b55).

## Verification (one or two visible sentences, folds per run)
V: Built as shipped and booted in a Qubes OS 4.3.2 dom0: release4.3 (4.19.6-8) rebuilt as is leaks the lock on both triggers and qvm-start then hangs; with this commit both triggers fail with their error and later domctls work, and a test qube starts, runs and stops. The shipped 4.19.6-7 hypervisor leaks the lock the same way.
F: one fold per trigger and build, with the probe output: explicit before/after/reverted, exhaustion before/after/reverted, qvm-start reverted/after, lifecycle after. PROOF_URL traces/run-*.log (each about 20 lines; the 4096-step progress lines can be dropped from folds).
P: build details (official source RPM, signature key, byte-identical patches, rendered spec, RPM hashes), the 4.19.6-7 runs on the PR's old base, the probe source and hash, sysrq reboots, environment (nested QEMU/KVM lab, KSM on at L0; the only timing is the probe's 20 s wait).
X: lab names, lane names, boot ids, the 12 Dec records (superseded), the minimal-dom0 QEMU runs of 12 Dec.

## Limitations
V (one sentence): the 32,752 creations came from a test program, not from qubes started through qubesd.
P: no bare-metal boot; the -EEXIST path is changed the same way but not reachable in normal use (sequential allocation never hands out a used ID).

## Kind and priority
V: tag stays [bug:mid]. Fact for the judge: only dom0's toolstack issues domctls, and the effect is denial of service (later domctls hang), which the Qubes security policy doesn't count as a security issue. No security claim.

## References
V: `Fixes QubesOS/qubes-issues#11354` (in the PR text exactly so, D2.3).

## Trailer
V: `Models used: finding by an unrecorded model, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by <council critics from the council record>, text by <the prose model>.` then `Written with AI assistance.` last.

## Proof
PROOF_URL: aws:/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-vmm-xen-w2/proof-for-publish/QubesOS__qubes-vmm-xen__226/ (README.md by Claude Opus 5.5; replaces proofs/QubesOS__qubes-vmm-xen__226 of 12 Dec, which tested the old head).
