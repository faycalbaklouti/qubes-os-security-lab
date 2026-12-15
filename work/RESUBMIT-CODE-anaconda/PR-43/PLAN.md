# Plan: QubesOS/qubes-anaconda#43 (OEMDRV autoload in the installer's dracut stage)

Author: anthropic/claude-fable-5-2. PR head today: f5dbb1b on main 388f85b, one commit adding `0048-dracut-do-not-autoload-kickstart-or-drivers-from-OEM.patch` (70 lines) and its `Patch0048:` line. No review or comment on the PR.

## Problem

When the boot entry has no `inst.ks=` and no `inst.dd`, the installer's dracut stage waits for a volume labelled `OEMDRV`. If one is attached, it runs `/ks.cfg` from it and applies its driver-update RPMs, with nothing in the boot menu or the installer showing it (QubesOS/qubes-issues#11406). marmarek on the issue: "Ok, we can disable OEMDRV as an extra hardening"; the issue is labelled `security`, `diagnosed`, `pr submitted`.

## What the repository already has

- Owner of the behaviour: two dracut generators in upstream Anaconda. `dracut/kickstart-genrules.sh` (the `""` case) registers the udev rule that fetches `/ks.cfg` from `LABEL=OEMDRV`; `dracut/driver-updates-genrules.sh` (`DD_OEMDRV`) registers the one that runs `driver-updates` on it. Nothing else acts on the label. Stage 2 only hides such disks from the destination list (`ignore_oemdrv_disks`).
- Existing helper: upstream has no switch for this. Qubes' own unattended path is the visible boot entry "OEM installation (with kickstart file)", which passes `inst.ks=hd:LABEL=QUBES_OEM` and goes through the `hd)` case of the same script.
- Sibling handling: Qubes removes unwanted upstream behaviour with a small deletion patch in the queue (0034 "Do not add resume= to the kernel cmdline", 6 deletions; 0019 for mounting existing partitions).

## Options

A. Keep the code of the PR: `Patch0048` deletes the two automatic rules (inside the patch: 2 files, +2/-13) and the variable that only served them. Rewrite the patch header only: our commit identity in `From:`, and a description limited to what was shown. Today it says the RPMs go "into the installer overlay and target system"; the runs showed the installer only.
   - For: both halves of the issue, deletions only, the repository's idiom.
   - Against: a default boot also loses the 5-second wait for disks that upstream added for OEMDRV.

B. Kickstart half only (7 deletions, one file).
   - For: smaller.
   - Against: the installer still applies driver-update RPMs from an `OEMDRV` volume, and `dracut/dd/rpmutils.c` reads them with digest and signature checks off. In the 12 Dec runs an unsigned one ran as root before stage 2.

C. Keep both features behind a new boot option.
   - Against: new code and an option to carry and document; nobody asked for it; the `QUBES_OEM` entry already covers unattended installs.

## Which one the maintainers would prefer: A

- marmarek agreed to disabling OEMDRV as a whole (issue comment of 12 Dec 19:03 UTC), not one half.
- Deletion patches are how this queue turns off upstream behaviour (0034, 0019).
- Repository guide: new fixes are appended as the next numbered patch with a self-contained description.

## Must keep working, and how each is checked

1. Default boot with no extra volume reaches the interactive installer.
2. Explicit `inst.ks=hd:LABEL=...:/ks.cfg` and `inst.dd=hd:LABEL=...` still work.
3. The `QUBES_OEM` entry's arguments (`inst.ks=hd:LABEL=QUBES_OEM`) still start an automated install. Not run on 12 Dec.

All three by booting the R4.3.2 ISO's Xen, kernel and initrd in KVM, as on 12 Dec, with the two hook scripts taken from an `anaconda-dracut` RPM that is really built from the branch (the 12 Dec run took them from the patched source tree after `rpmbuild -bp`). Arms: stock initrd, branch build, base build put in the same way (reverted), then items 1-3.

## Tests

CI builds the RPM. So: full `rpmbuild -ba` in a Fedora 41 container with `--fuzz=0` patch application, upstream `tests/unit_tests/dracut_tests`, `shellcheck` on the two scripts before and after, then the boots above.

## Left out

Stage 2's `ignore_oemdrv_disks` and its `/run/install/ks.cfg` branch (harmless without the rules), upstream documentation files, version or changelog bumps.

## Choice

A, unless the council shows a maintainer preference for another option.

## Decision after the council's plan round (14 Dec)

A, with the disk wait removed (two critics; the third wanted it kept, answered in round-1/RESPONSES.md).

- Code: the two deletions as in the PR (inside the patch +2/-13). New: patch description and `From:` line, subject "Do not auto-load kickstart or driver updates from OEMDRV", file name and `Patch0048:` line to match, outer commit without the co-author trailer.
- Conditions, stated separately: the kickstart rule runs without `inst.ks=`; the driver-update rule runs in every boot without the interactive `inst.dd` menu, so also on the `QUBES_OEM` entry.
- Only these two rules fetch files from an OEMDRV volume. Stage 2's `ignore_oemdrv_disks` and its `/run/install/ks.cfg` branch stay (every fetched kickstart reaches stage 2 through the latter).
- Behaviour change beyond the two rules: boots without `inst.dd=<disk>` lose the 5-second disk wait upstream added for OEMDRV. Named in the patch description.
- Stays a Qubes patch: Fedora supports OEMDRV on purpose. Precedents: 0034, 0018, 0029, 0015. Version, rel and changelog untouched.
- Proof: `anaconda-dracut` RPMs built from main and from the branch; payloads compared; the two hook scripts put into the ISO's initrd the same way for both builds; boots of the R4.3.2 ISO's Xen and kernel in KVM with an OEMDRV stick: no option (stock, pre-patch build, branch), `inst.ks=` alone, `inst.dd=` alone, bare `inst.dd`, `QUBES_OEM` kickstart with the stick attached, the menu's default entry arguments. Dracut unit tests only as an unaffected regression check.
