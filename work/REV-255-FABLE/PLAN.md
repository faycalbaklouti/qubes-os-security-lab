# Plan: revision of QubesOS/qubes-core-admin-linux#255 after the maintainer's review

Revised after council round 1 (the judged text is `PLAN-round1.md`; every point is answered in `round-1/RESPONSES.md`). One later change by the author, before the patch round: the hostonly copy is one `inst_multiple -H -o` call instead of the three lines of `696df560` (sub-decision 2).

## Problem

#255 (head `696df560`) copies dom0's `/etc/lvm/devices/system.devices` into hostonly initramfs images, so LVM there no longer activates an unencrypted `qubes_dom0` volume group from another disk while the initramfs waits for the LUKS passphrase. marmarek, 13 Dec: "This might work as a temporary solution, but for the signed UKI build the no-hostonly mode should also be fully functional. I guess that means providing list of devices for LVM via cmdline." The signed UKI (qubes-vmm-xen-unified) embeds an initramfs built with `dracut --no-hostonly` on the build host, so only the kernel command line can tell it which devices are dom0's.

## Facts (sources in CONTEXT.md)

1. dom0's command line already names the PV of a default (encrypted) install: `rd.luks.uuid=luks-<UUID>`. The opened device has the device-mapper UUID `CRYPT-LUKS2-<UUID without dashes>-luks-<UUID>`, and that string is the `IDTYPE=crypt_uuid IDNAME=` of dom0's own devices-file entry.
2. lvm2 2.03.25 needs only `IDTYPE` and `IDNAME` on a devices-file line. LVM matches an entry without a PVID by device ID only, and its search for a PVID on other devices skips that entry.
3. A no-hostonly initramfs has no `/etc/crypttab`. systemd-cryptsetup-generator opens the LUKS devices there: it reads `luks.uuid=` and `luks.name=<UUID>=<name>`, with or without the `rd.` prefix, takes the device as `UUID=<value as written>`, and names the mapping `<name>` or `luks-<UUID>`.
4. A PV dom0 gets at most 1024 bytes of command line from Xen. The default 4.3.2 line has about 245.

## Options

A. A new option that carries devices-file entries (commit `7f5491d4` of the earlier lane): `rd.qubes.lvm_device=<IDTYPE>:<PART>:<IDNAME>` per PV, a cmdline hook that writes the devices file from it, and a `cmdline()` generator for `dracut --print-cmdline`. 87 added lines.
- For: covers any PV type (partition, md).
- Against: nothing in Qubes writes the option. The signed UKI stays unprotected until the installer, an upgrade step or `25_unified_xen_linux` changes in another repository. On a default install the option repeats what `rd.luks.uuid=` says, in 119 more bytes. The 44-line generator has no caller.

B. No new option. In a no-hostonly initramfs a cmdline hook writes the devices file from the LUKS devices that the command line names. It writes one PVID-less `crypt_uuid` entry for LUKS1 and one for LUKS2. A hostonly image gets the host's devices file, as with `696df560`. 32 added lines, 16 of them hook code.
- For: once rebuilt, the signed UKI protects every default install. The installer, upgrades, GRUB and the command line stay as they are. The hook reuses `getargs`, the options the installer already writes, and LVM's devices file.
- Against: LVM in a no-hostonly initramfs sees PVs only on the named LUKS devices. A root volume that needs another PV (an unencrypted PV in the root VG, md on LUKS, LUKS inside an LV) doesn't boot from the signed UKI. An unencrypted install has no PV identifier on the command line, so the hook writes nothing there and the no-hostonly initramfs behaves as it does today.
- Considered and dropped: an `lvm.conf` `global_filter` on `/dev/disk/by-id/dm-uuid-CRYPT-LUKS?-<UUID>-*`. It needs no mapping name, but LVM ignores regex filters when a devices file is active, and dom0 and the hostonly image use the devices file.

C. B in every image, without the hostonly copy. One code path, but existing hostonly installs with a custom `/etc/crypttab` mapping name or md on LUKS would stop booting.

D. An `rd.lvm.devices=`-like option in upstream dracut's `90lvm`: upstream's decision, and dom0 ships Fedora 41's dracut 103.

## Decision

B, chosen by all three critics, with these sub-decisions:
1. One commit that replaces `696df560`, pushed with a lease. The PR has a single commit that has to be rewritten anyway (its `Co-authored-by` trailer is no longer used), and both branches of one `if`/`else` are one behaviour.
2. The split happens at build time: `if [[ $hostonly ]]; then inst_multiple -H -o /etc/lvm/devices/system.devices; else inst_hook cmdline 30 ...; fi`. `inst_multiple -H -o` is dracut's own call for an optional host file (eight uses in dracut 103's modules, for example `00systemd`), and it skips a missing or unreadable file without an error, as the `-r` test of `696df560` did. The hostonly image is byte-identical to the one `696df560` builds. Cost of the build-time split: a hostonly image booted with `rd.hostonly=0` drops the copied file and behaves as stock.
3. The hook reads what the generator reads: `rd.luks.uuid=`, `luks.uuid=`, `rd.luks.name=`, `luks.name=`. It adds no validation, no on/off switch and no escape option; the reply asks marmarek whether he wants an explicit option for PVs outside LUKS.
4. Bash like the module's neighbour `qubes-pciback.sh`, no licence header (none of the 10 files under `dracut/` has one), no `VERSION=` line (LVM reads the file without it).

Evidence for the maintainers' preference: marmarek's comment on #255 asks for no-hostonly to be "fully functional" and names the mechanism only tentatively; the repository guide, section 7, lists "Use the helper that exists" (#85) and "Don't break other callers and setups ... no-hostonly and UKI initramfs" (#161, #191, #193).

## Must keep working

Normal boot from a hostonly and from a no-hostonly initramfs; a qube start; a second LVM pool on another disk; a LUKS1 container; `rd.luks.name=` alone and with `rd.luks.uuid=`; `luks.uuid=`; a root VG on two LUKS devices; a command line without LUKS options; a Btrfs install. Known side effect, as with the hostonly copy: `lvm_scan` prints "Please remove the lvm.conf filter, it is ignored with the devices file." on the console.

## Test

1. The hook alone with dracut 103's `getargs` under `sh`: the file it writes for each kind of command line.
2. Images built by a Qubes OS 4.3.2 dom0's dracut from the package's module files (stock, patched, reverted; hostonly and no-hostonly), listed with `lsinitrd`, and booted with that dom0's Xen and kernel in a small VM against test disks: a LUKS disk with dom0's LUKS UUID and a second disk with an unencrypted `qubes_dom0` VG. Then the "must keep working" layouts, one layout from the limitation, and a partial and an upper-case UUID on the stock image (to confirm that those forms open no device today).
3. In a private nested Qubes OS 4.3.2 lab, when the hosts have capacity: the RPM installed (`rpm -V`), the unified image built as the qubes-vmm-xen-unified spec builds it, its initramfs byte-compared and booted on the real dom0 under BIOS, the hostonly initramfs regenerated and booted, a qube started. Not possible there: the unified image itself under UEFI (the earlier lane's finding).
4. CI's commands on the branch (black, pylint, pytest for `vmupdate/`), `bash -n`, shellcheck, `rpm -qlp`.

## Texts and timing

- No fixed wait before the push and the reply. The plan first held them until 2026-12-14T20:46Z; the user dropped fixed waits on 14 Dec ("no need for arbitrary delays like 24h for anything"), so both go out once the council rounds and the proof are done.
- Commit subject `dracut: limit initramfs LVM to dom0's own devices`; body: cause, the two cases, the limitation; `Fixes QubesOS/qubes-issues#11407`; no trailer. PR title: the subject plus `[sec:mid]`.
- PR body, rewritten in place as plain paragraphs. Visible: what breaks; the security grounds (who can write a second internal disk, their root filesystem runs as dom0 with the real LUKS container open, the precondition, what was shown); cause and the two cases of the fix; the limitation in one sentence; the `lvm_scan` console line in one clause; the result as one table of three rows; the one untested item (the unified image under UEFI); the proof link; `Fixes`, the 4.3 clause, the disclosure line. Folded: one trace each for before, after and the regression list. Proof folder only: the other layouts, versions, scripts.
- Reply: the answer first (no-hostonly images are covered, and how), then the limitation as a question to marmarek, then the disclosure line.

## Decisions after the patch, shape and reply rounds (anthropic/claude-fable-5-2, 14 Dec 19:45 UTC)

An earlier version of this section was written by anthropic/claude-opus-5-5 during a refusal fallback (17:50 UTC); it is kept in `superseded/opus-attempt2/PLAN.md`.

- Code: tree `f35a6e23`, every line by Fable, unchanged since 16:41 UTC. After round 2 only the module comment and the place of the `info` line changed. Rejected with evidence in the round responses: `die` on a failed write, the nested `-r` check, a switch for `rd.luks=0`, and an option for more PVs before marmarek has answered.
- Commit: subject `dracut: use an LVM devices file in the initramfs` (the round-2 critics found the first subject overclaimed). The body was written again after round 4 (`round-4/RESPONSES.md`): who can create the other volume group, both parts of the fix in the imperative, the limitation as mechanism and tested result.
- The open design question goes to marmarek in the reply, with the push: LVM in a no-hostonly image uses only the named LUKS devices, so a root LV on any other PV no longer boots (L1), and a command line without LUKS options gets no devices file. GPT 6.3 Astra wanted the question asked before the push (round 4); the answer and its evidence are in `round-4/RESPONSES.md`.
- Tests: step 3 ran in full, including the unified image itself under UEFI (OVMF, unsigned, Secure Boot off). Not tested: a signed image with Secure Boot on, the GRUB chainloader path, real hardware.
- PR title: the commit subject plus `[sec:mid]`. PR body: what breaks, the security grounds, cause and fix, the limitation and both console notices, one table of three rows, the one untested item, the proof link; one fold per run. A PV added later, `rd.hostonly=0` and a hostonly dom0 without a devices file are in the proof README only (qubes-description-quality D1.2, D6 row 5).
- Reply: the change in three short sentences, then the two limits and one direct question.
