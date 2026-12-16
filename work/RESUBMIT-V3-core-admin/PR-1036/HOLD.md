Answered on 16 Dec 2026 by this lane's second session: the run this file asks for ran on a private nested lab (lab-rv3ca, 02:43Z to the end of the chain); the results are in DECISION.md ("Live run of this tree") and in proof-for-publish/QubesOS__qubes-core-admin__1036-r3/. This file stays as the record of why the item waited.

# QubesOS/qubes-core-admin#1036: what the held revision needs before it can be queued

The code is final: branch v3c/1036 on `main` e4f81ba1, three commits (9a518573 fixture, 534bc99e fix, 2a29fa62 test), tree 4207ceb7078d32d28ce309b858093929ac2214e8, shape round 3 clean (COUNCIL/RESUBMIT-V3-core-admin-PR-1036-rework/round-3). The bundle is `PR-1036/qubes-core-admin-1036.bundle` in this lane dir. What is missing is the live proof of this tree: the published one (`proofs/QubesOS__qubes-core-admin__expire-on-resume`, tracker a66993cb) ran with the separate-loop form of the hook.

## The run

1. Lab: a private nested Qubes OS 4.3.2 lab, because the test suspends dom0 and that would freeze other lanes' qubes on a shared lab. `sh /srv/e2e/scripts/lab-capacity.sh 12` on e2e1, aws3 or aws4 must say `CAPACITY OK`; boot with `/srv/e2e/scripts/boot-lab.sh <lab>` (12 GiB, 4 vCPUs, overlay on `base-20261212.qcow2`). Record that KSM is on at L0 and off in dom0; the claim rests on seconds to minutes, not on sub-second timing.
2. Package: `qubes-core-dom0` built with `rpmbuild` from tag v4.3.53 (the version of the lab image) plus commit 534bc99e, which changes only `qubes/api/internal.py`. Compare it with the signed package as the earlier proof did (`checks/cmp-rpm.txt` there).
3. Harness: `tools/` of the earlier proof (create.sh for the client, firewall and upstream qubes; arm.sh; f1-plain.sh; f1-run.sh with the RTC alarm and `systemctl suspend`; analyze-f1.py), with the lab name changed. Package swaps under the lab's lock, `rpm -V` clean after the last arm.
4. Arms: the signed 4.3.53-1, the patched package, the signed package again. Per arm record what the earlier table has: time asleep, the time rule A had left at sleep, when rule A left the firewall qube's QubesDB and its nftables after the wake-up, the packets only rule A allowed that reached the upstream qube after its end, and rule B (ends 60 s after the wake-up). QubesDB removal and enforcement stay separate columns (patch round 2).
5. Must keep working, with the patched package: a temporary rule still valid at the wake-up keeps working and ends on time; permanent rules after the resume; every qube `Running` after the wake-up; a halted qube with a truncated `firewall.xml` logs `Failed to expire firewall rules` and the resume goes on; a temporary rule without any suspend ends on time.
6. Remove the lab and every qube it created.

## Then

- Publish the run as a new proof folder (README written by Claude) and write PR-1036/FACTS.md from its numbers, with the security grounds first (software in a qube the user restricts with firewall rules keeps network access a temporary rule granted after that rule's end, for up to the time the rule had left when the system slept).
- `prose_writer.py --kind pr-body` with the three examples in `examples/`, one cut-only round `council.py --kind prose`, the one-sentence disclosure added last, `style-check --kind pr-body`.
- Queue a `pr-revision` item with the bundle, `tree_hash` 4207ceb7078d32d28ce309b858093929ac2214e8, branch `fix/firewall-expire-on-resume`, base `main`, title `Drop expired firewall rules on resume [sec:low]`.
- If the run shows a defect, the code goes back to an implementation lane; any change to the tree needs a new shape round.
