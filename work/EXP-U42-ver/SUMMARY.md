# EXP-U42-ver: verification of EXP-U42 (UEFI boot chain on R4.3.2)

Verifier lane, 14 Dec 2026. Internal notes for the orchestrator and judges. Nothing was posted, pushed, mailed or queued. No subagents were started.

## Verdicts

| Finding | Verdict | Evidence tier | Kind:priority | Where it should go | Proof folder |
|---|---|---|---|---|---|
| 01: fresh R4.3.2 UEFI installs boot through anaconda's ESP stub without `--root-dev-only`, so a USB (or SATA) disk carrying the /boot UUID supplies `grub.cfg` | confirmed; kind re-weighed against EXP-U32-01 and kept `bug` | live read of a real bare-metal UEFI R4.3.2 ESP (`raw/perf3bm-esp-stub.log`); live exposure check in a nested R4.3.2 lab (`raw/uuid-exposure.log`); source on current upstream (`raw/source-reads.log`, `raw/upstream-anaconda-efi.txt`); finder's OVMF boot runs reviewed, not re-run | `bug:low` | tracker note only | `EXP-U42/proof-for-publish/QubesOS__qubes-anaconda__efi-stub-root-dev-only/` + `EXP-U42-ver/raw/` |
| 02: `25_unified_xen_linux` puts one `--` in the chainloader line (Xen takes dom0's options), `insmod chainload`, chainload from ext4 fails | confirmed | source on upstream main `72758f9` (`raw/source-reads.log`); package not installed on the lab dom0 or the bare-metal host (`raw/spot-checks.log`); finder's live boots 16A to 16C reviewed | `bug:low` | tracker note only | `EXP-U42/proof-for-publish/QubesOS__qubes-vmm-xen-unified__grub-chainload-cmdline/` |
| 03: `generate-boot-img.sh` cpio pattern misses the packaged `uki-xen-signed-*` name, writes an empty `bootx64.efi` | confirmed | source on upstream main `72758f9`: line 57 pattern `./boot/xen-signed-*.efi` against spec line 70 `/boot/uki-xen-signed-%{version}-%{release}.efi` (`raw/source-reads.log`) | `bug:low` | tracker note only | `EXP-U42/proof-for-publish/QubesOS__qubes-vmm-xen-unified__generate-boot-img/` |
| 04: xen-hypervisor `%post` awk can't parse efibootmgr 18 output, so a custom `xen.efi` directory keeps the old Xen | confirmed | source on qubes-vmm-xen main `9b0525d` lines 749-761 (`raw/source-reads.log`); finder's live 3-arm run reviewed | `bug:low` | tracker note only | `EXP-U42/proof-for-publish/QubesOS__qubes-vmm-xen__xen-efi-custom-dir/` |
| 05: `qubesbuilder.PESign` cuts input at 100,000,000 bytes, so its 100 MiB abort can never fire | confirmed | source on qubes-builderv2 main `12fc331` lines 34-37; GNU head 9.4 run (`raw/head-100MB.log`) | `bug:low` | tracker note only | `EXP-U42/proof-for-publish/QubesOS__qubes-builderv2__pesign-size-guard/` |
| 06: qubes-pecheck `--strict` accepts overlapping and out-of-image section layouts | confirmed (2 of the 7 mutations re-run independently) | harness: my own build of upstream `fce643c` with ASan/UBSan and my own mutator (`raw/pecheck-reverify.log`, `raw/pe_mutate.py`) | `bug:low` | tracker note only | `EXP-U42/proof-for-publish/QubesOS__qubes-pecheck__section-layout-checks/` |

No finding meets the security claim bar, so there are no judge-queue items. Non-security submissions are stopped (14 Dec), so all six findings get tracker notes, written by the Fable or Opus writer lane from the finder's reports.

## Finding 01 against EXP-U32-01 (the orchestrator's question)

The two findings look alike, but the attacker in EXP-U32-01 needs no secret, and the attacker in finding 01 does.

In EXP-U32-01 the initramfs boots any volume group named `qubes_dom0`. That name is the same on every install, so a compromised qube that is handed an SD card can write a matching disk without knowing anything about the machine. In finding 01, GRUB's stub searches for the /boot filesystem by its UUID, which `mkfs` draws at random on each install. A disk without that exact UUID is never chosen.

What a qube can learn, checked live (`raw/uuid-exposure.log`; nested R4.3.2 lab `dom0`, boot_id `bc0c5942-3438-4f30-a797-90a308f0e0b7`, qubes-core-dom0 4.3.53-1, Xen 4.19.6-7; throwaway disposable `e2e-u42ver-uuid` from `default-dvm`, removed afterwards):

| Source | Bytes | Matches of the /boot UUID (dashed / plain) |
|---|---|---|
| In the qube as root: `qubesdb-multiread /` | 591 | 0 / 0 |
| In the qube: every readable xenstore tree | 277 | 0 / 0 |
| In the qube: `/proc/cmdline`, `dmesg`, the journal | 152,782 | 0 / 0 |
| In the qube: `/sys/hypervisor`, DMI, `blkid`, `/dev/disk/by-uuid` | 3,328 | 0 / 0 |
| In the qube: reply of `qubes.GetDate` from dom0 | 15 | 0 / 0 |
| From dom0: the qube's QubesDB, both xenstore trees, `xl list -l`, `qvm-prefs`, `qvm-features` | 13,847 in total | 0 / 0 |
| Control, from dom0: `/boot/grub2/grub.cfg` + `/etc/fstab` | 11,991 | 9 / 0 |

The UUID was matched only in dom0 and never sent into the qube. The lab boots with BIOS. That doesn't change this check, because the /boot UUID and the interfaces above are the same under UEFI.

The device side is easy for a qube, and that part of the EXP-U32 reasoning does carry over:

- In the same run the qube put an arbitrary filesystem UUID (`0e0e0e0e-0000-4000-8000-000000000042`) on a disk attached with `qvm-block`, and dom0's `blkid` read it back after detach.
- sys-usb can write any USB stick, and `qvm-block` can hand a second internal SATA disk to a qube.
- The finder's OVMF runs show that GRUB reads such disks at boot (15A-1, 15A-2, 15B).

What GRUB then loads: the attacker's `grub.cfg`. That means any Xen, kernel and initramfs the attacker chooses, including one that captures the LUKS passphrase. So a qube that knew the UUID would get full control of dom0 at the next boot. The UUID is the only thing that stops it, and no Qubes interface hands it to a qube.

The `--root-dev-only` delta matters only for USB. With `--root-dev-only`, a SATA disk carrying the UUID still wins (finder run 15C-2; Fedora's 0361 rework checks only USB devices, on purpose for RAID). So for the SATA route, installs that do have the Qubes stub are in the same state as fresh R4.3.2 installs. That route is GRUB and Fedora design, not finding 01.

Anti Evil Maid and Secure Boot don't change this:

- AEM can't catch the hijack on these installs, because it doesn't run there at all. The qubes-antievilmaid README on main `c085d77` says "AEM is not compatible with (U)EFI boot. Legacy boot is required." On BIOS installs there is no ESP stub (finder's `bootchain.md`).
- Qubes claims no Secure Boot support. The installed `grubx64.efi` carries only Red Hat Test Certificate signatures and no shim is installed, so there is no Secure Boot configuration to bypass.

Four grounds for the kind:

| Ground | Finding 01 |
|---|---|
| Attacker and what they control | Someone with physical access who already knows the /boot UUID. A qube can supply the disk but can't learn the UUID from any interface checked. |
| Boundary | None on a default install. There's no GRUB password and the ESP and /boot are unencrypted, so a person at the keyboard or with the disk already controls the boot. Only owners who set a GRUB password and lock the firmware lose something: this is the CVE-2023-4001 bypass that qubes-grub2's `--root-dev-only` stub meant to close, reopened for USB. Qubes doesn't document that setup. |
| Precondition | A fresh R4.3.2 UEFI install that has not had a grub2-common transaction since install (the R4.3 repos have nothing newer than 2.06-8), the UUID, and a disk present at boot. |
| What was shown | The stub without `--root-dev-only` on a real bare-metal install (this lane). The hijack in OVMF (finder). No qube-visible exposure of the UUID (this lane). |

Result: `bug:low`, unchanged. If any route is found by which a qube learns dom0's /boot UUID (an interface, a backup format, an update channel), this becomes a qube-to-dom0 break like EXP-U32-01 and should be re-judged as `sec`.

New fact for the tracker note's fix direction: upstream rhinstaller/anaconda main no longer writes its own stub. `EFIGRUB.write_config()` runs grub2's `gen_grub_cfgstub` script (`raw/upstream-anaconda-efi.txt`). Letting the qubes-grub2 stub logic own the stub, as the finder proposed, matches where upstream went. The 0279 backport note in the finder's report still applies.

Real hardware (`raw/perf3bm-esp-stub.log`, bare-metal UEFI R4.3.2, KSM off, read only): `EFI/qubes/grub.cfg` is the 144-byte stub with no `--root-dev-only` (grep count 0), written at 09:40 after `grub2-common-2.06-8` was installed at 09:29 on 10 Dec. That matches the finder's account of anaconda overwriting the `%posttrans` stub.

## Findings 02 to 06: refutation attempts

- 02: The `# WIP: To activate for final integration` line comments out only an EFI-only `exit 0`. Once the package is installed and a `/boot/uki-xen-signed*` file exists, the script runs on any platform. `qubes-vmm-xen-unified` isn't installed on the lab dom0 or on the bare-metal UEFI host. The broken layout drops dom0 to emergency mode (finder's 16B), so a system doesn't quietly boot without `smt=off`. No security impact; `bug:low`.
- 03: The source confirms the pattern mismatch. It only affects a developer tool for a package outside the default install.
- 04: The awk on main matches the finder's quote. The failure is silent (an old Xen keeps running after an update), but only with a custom `xen.efi` directory, which no current installer creates. It's a sibling of the held EXP-U3-ver item in a different repository. `bug:low`.
- 05: `head --bytes=100MB` gives 100,000,000 bytes, below the 104,857,600-byte threshold, so the check can't fire. The input comes from Qubes' own build, so there is no attacker. What real `pesign` does with a truncated image stays untested, as the finder said.
- 06: Stock `fce643c` `--strict` returned rc 0 with no output and no sanitizer report for SizeOfImage 0 (finder's M3) and for `.data` placed on `.text` with its CNT_* bits cleared (M1). `test-winpe` passes. No signing path calls pecheck today (`raw/source-reads.log`, PESign has no pecheck call). `bug:low`.

## Duplicate check

No duplicate of finding 01 by us or anyone else (`raw/duplicate-check.log`):

- `docs/submissions.md` and JUDGE-QUEUE `items`, `claimed`, `held` and `done`: nothing about the ESP stub, `root-dev-only` or CVE-2023-4001.
- Anonymous GitHub search in org:QubesOS: `"CVE-2023-4001"` gives 0 results and `cfgstub` gives 0. `"root-dev-only"` gives 12 fuzzy hits, none about the stub. One of them is the closed QubesOS/qubes-grub2#17 "Fix grub.cfg conversion", whose details I couldn't read because the anonymous API quota ran out. Being closed, it isn't an open item covering this.
- Findings 02 to 06 rely on the finder's checks (`EXP-U42/findings.json`). Nothing new turned up.

## Not done

- I didn't re-run the boot-time hijack (runs 15A to 15C). The verdict relies on the finder's serial logs and on GRUB's documented first-match behaviour.
- No UEFI lab was used for the exposure check (all standing labs boot BIOS, see above).
- The 5 other pecheck mutations, the 16D boot of a fixed `boot.img`, and the 04 live arms were reviewed, not re-run.
- Not checked as UUID sources: qvm-backup archives (they carry dom0's home directory and qube data, not /boot) and the dom0 update channel (UpdateVM gets repository and package data). Both were reasoned through, not tested.

## Models used

| Step | Model |
|---|---|
| Findings, reports and the OVMF runs being verified (EXP-U42) | ai-gateway/gemini/gemini-4-neon for waves 5 to 7 and all report files; anthropic/claude-opus-5-5 for waves 1 to 4b and the offline inventory (from the EXP-U42 SUMMARY) |
| Verification in this lane: source reads, bare-metal ESP read, UUID exposure check, pecheck rebuild and mutations, head check, duplicate check, re-weigh of finding 01, this SUMMARY | anthropic/claude-fable-5-2, as the refusal fallback after anthropic/claude-opus-5-5 declined the turn |
| Earlier attempt in this lane (session 01a275ae) | anthropic/claude-opus-5-5 wrote interim reasoning only, no files and no verdicts. Its notes were re-checked here, not trusted. |

Family note: the verifier is Anthropic. The finder's live evidence for findings 01 to 06 and its reports came from Gemini, so their verification is cross-family. The finder's inventory, which is a source for finding 01, was Opus (also Anthropic). Nothing is queued, so this gates nothing.

## Cleanup

- Lab `dom0`: disposable `e2e-u42ver-uuid`, loop device and `/var/tmp/e2e-u42ver-blk.img` removed (the log's last lines show `non-existent`, 0 loops, 0 files).
- `perf3bm`: read only. Its `/root/e2e/LOCK`, held by another lane, was not touched.
- aws2: scratch in `/srv/lanes/EXP-U42-ver/tmp` only, with no VMs or loop devices.
