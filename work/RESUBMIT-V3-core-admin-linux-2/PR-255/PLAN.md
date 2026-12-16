# PLAN: QubesOS/qubes-core-admin-linux#255, "dracut: use an LVM devices file in the initramfs [sec:mid]"

Written by Claude Opus 5.5 (the writer gate's model while Fable 5.2 is constrained), 16 Dec 2026, to bring the PR to the 15 Dec standards. Covers the code and the text.

## Problem
Security grounds: a malicious qube with write access to a second internal disk, or another OS on that disk, can write an unencrypted `qubes_dom0` volume group there. LVM in dom0's initramfs activates it before the passphrase is typed, and after the unlock the system on that disk runs as dom0 with dom0's LUKS container open. Precondition: such a disk is in the machine at the next boot; not a default setup. Shown on Qubes OS 4.3.2 in a KVM virtual machine, with the second disk prepared on the KVM host, not in a qube (QubesOS/qubes-issues#11407, `[sec:mid]`).

The PR today: head 42fdf229, one commit on f2120f6, tree f35a6e23, 2 files, 32 insertions. A hostonly image gets a copy of `/etc/lvm/devices/system.devices`; a no-hostonly image (the signed UKI) gets a cmdline hook that writes the file at boot from the LUKS options on the command line. marmarek, 13 Dec: "for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline." Our reply of 15 Dec 11:09 UTC described the hook and asked whether the LUKS devices are enough or the hook should also read an explicit list. No maintainer comment since.

## What the 15 Dec standards change
- Commits: one fix commit. The repository has no unit tests for dracut modules (guide, section 3: test on a real dom0), so there is no test commit to split out. Commit message: style-check 0 failures, 0 warnings.
- Body: the current one has about 600 visible words and full traces (about 65 KB). It is rewritten by prose_writer.py from FACTS.md: what and why visible, a bold testing fold of three to five sentences, the decisive lines only, the full logs on the proof page, `Fixes QubesOS/qubes-issues#11407`, then one disclosure sentence.
- Code author: Claude Fable 5.2 (lane REV-255-FABLE, attempt 1, transcript on aws2); reused as is.

## Options
A. Keep the code and the commit (tree f35a6e23); new body only (kind `pr-keep`). Shape round on f35a6e23.
B. Read an explicit device list from a new kernel option, as marmarek's sentence says literally. Nothing writes such an option today: the installer and GRUB in other repositories would need changes first. Lane REV-255-UKI tried it (commit 7f5491d4, 87 more lines, a generator with no caller) and it was dropped.
C. Shrink back to the hostonly copy only (the first version, 696df560). The signed UKI stays unprotected, which marmarek said must work.

## Maintainers' preference (evidence)
- marmarek asked for a working no-hostonly mode (comment of 13 Dec). A uses the LUKS options already on the command line. Whether they cover every supported UKI layout, or he wants an explicit list on top, is the open question we put to him; until he answers, the design stays (code skill C6.3: implement the maintainer's design or wait for it).
- Merged human PRs here have a median of 17 visible words and no folds (repository guide, section 6): reference data for the visible text, not a target.
- No new reply: his last word was answered on 15 Dec, and a second comment without news would be a bump (description skill D5.5).

## Text plan
- Visible: sentence 1 the attacker, what they control and the boundary; sentence 2 what was shown; the cause (LVM in the initramfs scans every disk, and dracut doesn't copy the devices file); the change for hostonly and no-hostonly images; the one limitation that changes the merge decision (with LUKS options on the command line, a no-hostonly image no longer boots a root LV that needs a PV outside those LUKS devices).
- Testing fold: where it ran (package built from the commit on release4.3, installed in a Qubes OS 4.3.2 dom0 in KVM), before and after for the three boot paths, normal use checked (boots without the second disk, a qube, a qube on a second LVM pool), not tested (signed UKI with Secure Boot, GRUB chainloading the UKI, real hardware), the proof link.
- Decisive lines: stock boot from the second disk (`TEST-INIT: running as init from the second disk`) and the boot with the commit (the hook's `Limiting LVM ...` line, root on the LUKS device).
- Trailer: `Fixes QubesOS/qubes-issues#11407`, then the disclosure sentence.

## Choice
A.

## Council round 1 (GPT 6.3 Astra): 3 blocking points, answered
COUNCIL/RESUBMIT-V3-core-admin-linux-2-PR-255/round-1/RESPONSES.md. Choice A stands, as a body-only `pr-keep`: no code is pushed, the mixed-VG limitation stays visible, the design question stays in the thread, and the decisive lines quote the result lines of the published run summaries (both kinds of image, normal boots, the second pool, the mixed VG, CI).
