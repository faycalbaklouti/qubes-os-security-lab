# Responses, RESUBMIT-V3-core-admin-linux-2-PR-255 round 1 (plan)

Author: Claude Opus 5.5 (this lane writes no code for #255; the code is Claude Fable 5.2's, lane REV-255-FABLE). Critic: GPT 6.3 Astra, 3 blocking points, choice A for the body. `git diff --shortstat f2120f6 42fdf229`: 2 files changed, 32 insertions(+), before and after (nothing changes in the code).

## Blocking

1. A treats the mixed-VG boot failure (direct boot L1: no root within 200 s; L1b on 4.3.26 boots) as accepted; hold the tree for the maintainer's design answer. Accepted in substance. This lane pushes no code: the tree f35a6e23 has been the PR head since 15 Dec 11:09 UTC, and the question that decides it ("Are the LUKS devices enough for the signed UKI, or should the hook also read an explicit list of devices from the kernel command line?") is open in the thread since our reply of 15 Dec. The item is `pr-keep`: only the body changes. The new body keeps the limitation visible (with LUKS devices on the command line, a no-hostonly initramfs doesn't boot a root LV that needs another PV) and claims nothing about merge readiness. Changing the code before marmarek answers would be guessing his design (code skill C6.3), and a second comment would be a bump (D5.5).
2. "A gives it with the LUKS options GRUB already passes" claims more than the proof: the signed UKI with Secure Boot and GRUB chainloading weren't tested, and the UKI's build dependency doesn't require the new package. Accepted. PLAN.md now says the hook uses the existing LUKS options and whether they cover every supported UKI layout is the open question. FACTS.md puts the untested paths and the build dependency in the testing fold.
3. The decisive lines must show which root came up for both kinds of image, the normal-use checks, the mixed-VG failure and CI, not only the hook's log line. Accepted. The plain fold below the testing fold quotes the result lines of `logs/dom0-runs/lab-summary.txt` (stock, this commit and reverted for the hostonly and the no-hostonly initramfs, the UKI from the UEFI shell, normal boots, the second pool), the two mixed-VG lines of `logs/direct-boots/boots-summary.txt` and the CI line of `logs/checks/30-ci-checks.txt` (`45 passed`). Every quoted line was copied from the published files at da82577fa.

## Non-blocking

- "a no-hostonly image (the signed UKI)" mixes the image type with one user of it. Accepted: "a no-hostonly initramfs, as used in the signed UKI".
- Lead with the effect, then the precondition and what was shown; keep the host-prepared disk in the fold. Accepted for FACTS.md (sentence 1: a malicious qube that can write to a second internal disk can make dom0 boot that disk's system; sentence 2: the precondition and what was shown). The fact that the disk was prepared on the KVM host stays, in the testing fold.
- "LVM in the initramfs scans every disk" overstates the cause. Accepted: without the devices file, LVM in the initramfs can activate a volume group on the second disk; the hostonly copy needs an existing devices file.
- Reuse and packaging rationale. Recorded in DECISION.md: the hook is needed because a no-hostonly initramfs can't carry one host's file; the spec copies `dracut/modules.d/*` and lists `%{_dracutmoddir}/90qubes-udev/*` (spec.in lines 147 and 310), so the new file is packaged without a spec change; no dracut script in this repository has a GPL header (checked: the five `.sh` files under `dracut/modules.d`).
- One fix commit, no unit-test commit; record the tree; tell the release4.3 cherry-pick apart from the upstream tree and the direct reverted UKI run from the dom0 runs. Accepted for FACTS.md and DECISION.md.
- Drop the size targets. Partly accepted: no visible-size target. The three-to-five-sentence testing fold stays; it is the user's 15 Dec rule (lane brief and writer card).
- `Fixes` assumes the issue is fully resolved. Kept: the commit, unchanged and already reviewed, carries `Fixes QubesOS/qubes-issues#11407`, and the PR text must match it. The signed UKI picks the hook up at its next build with this package (stated in the fold); that is the other repository's normal build, not a second change.
- No new comment. Agreed.

Choice: A (body only, kind `pr-keep`), with the limitation visible and the design question left in the thread. Recorded at the end of PLAN.md.
