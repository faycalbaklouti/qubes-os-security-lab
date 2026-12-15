# Internal Verifier Brief for Fable 5.2 / Opus 5.5 Writer & Judge (QubesOS/qubes-issues#11407)

This is an internal handoff note from `EXP-U32-ver` (`ai-gateway/gemini/gemini-4-neon`). Per the 14 Dec rule, Gemini writes no submitted prose and no user-facing proof READMEs; have Claude Fable 5.2 (or Claude Opus 5.5 if Fable declines) author/update the final public text and run `qubes-submission-council`.

## Recommended upstream action

Prefer an in-place **`issue-edit` on `QubesOS/qubes-issues#11407`** (currently open with 0 comments, authored by us) rather than a follow-up comment — unless someone comments before `not_before` (`2026-12-14T20:46:00Z`), in which case post a short comment based on `EXP-U32/planned/11407-comment.md`.

Reasons to prefer `issue-edit` on `#11407`:
1. Rule 4 prefers editing our own unquoted 0-comment issue in place over stacking follow-ups.
2. `#11407`'s current body contains two statements that our verification proved inaccurate/incomplete:
   - `"USB disks don't work for this: a default hostonly initramfs has no USB storage driver."` -> True for USB, but **PCI SD card readers** (`sdhci-pci` class `0805`, Realtek `rtsx_pci` class `ff00`) stay in dom0 (`qubes-pciback.sh` hides only `02` and `0c03`). Once any SD card has been used since boot, `mmc_block` remains loaded in `/proc/modules`, so the next `kernel-install` / hostonly `dracut` rebuild packs `mmc_block.ko` even if the SD slot is empty during the update; `--no-hostonly` (signed UKI) images always contain `mmc_block.ko`.
   - `"or someone with brief physical access on an Anti Evil Maid setup (AEM measures the boot files, not other disks)."` -> **Inaccurate; correct this!** `qubes-antievilmaid` (`c085d77`) installs `anti-evil-maid-check-mount-devs.service` (`Before=initrd-root-fs.target sysroot.mount swap.target`, `After=dracut-initqueue.service cryptsetup.target`), which checks that `root` and every `rd.lvm.lv` trace to `dm_target = "crypt"`. An unencrypted `qubes_dom0/root` on a second disk or SD card fails that check (`die "AEM: (bogus?) root device found not encrypted!"`, powering off before `sysroot.mount`), even though `anti-evil-maid-unseal` already showed its valid secret. Default R4.3.2 (no AEM), Heads, and signed UKI / Secure Boot have no such dm-crypt check and ARE affected.

## Verified facts to include in the Fable/Opus update

1. **Security grounds (first lines of `#11407` / comment):**
   - Attacker & controlled input: a compromised AppVM with a `qvm-block`-attached SD card in a built-in PCI SD reader (or a second internal disk/partition), a dual-boot OS, or an evil maid / third party inserting an SD card into the external slot.
   - Boundary crossed: untrusted qube or external SD card / second disk -> dom0 PID 1 under Xen with dom0's unlocked LUKS volume readable.
   - Precondition: default R4.3.2 without `qubes-antievilmaid` (including signed UKI / Heads setups), with `mmc_block.ko` in the initramfs (any hostonly rebuild after an SD card was used since boot — even with an empty slot during the update — or always in `--no-hostonly`/UKI images).
   - Demonstrated live (two independent nested Qubes OS 4.3.2 labs, KSM on at L0, kernel `6.18.64-1.qubes.fc41`, `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`, emulated `sdhci-pci`):
     - Empty-slot hostonly rebuild packed `mmc_block.ko`; rebooting with crafted SD card booted the card's `/sbin/init` as dom0 PID 1 under Xen and read `LABELONE` / `LVM2 001` from unlocked `/dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e`.
     - `--no-hostonly` initramfs always packs `mmc_block.ko` and boots the card's `/sbin/init` without `rd.qubes.lvm_device=`.
     - Fixed live in both modes: `#255` hostonly (`system.devices`) AND `REV-255-UKI` (`7f5491d4`) `--no-hostonly` with `rd.qubes.lvm_device=` both ignored `mmcblk0` and booted dom0's encrypted root.
2. **Proof folder hygiene before `publish_and_push.py`:**
   - `EXP-U32/proof-for-publish/QubesOS__qubes-issues__11407-sd-card/README.md` was written by `anthropic/claude-opus-5-5` (verified from `/srv/lanes/EXP-U32/out.jsonl`).
   - Scrub `/srv/e2e/u32`, `/srv/lanes/EXP-U32`, and `u32` lab names in `EXP-U32/proof-for-publish/QubesOS__qubes-issues__11407-sd-card/scripts/` before publishing, and optionally have Opus/Fable add a short note citing the independent `EXP-U32-ver` empty-slot + `--no-hostonly` `REV-255-UKI` logs in `EXP-U32-ver/raw/`.
3. **Model disclosure line (required by 14 Dec rule):**
   - Finding (`EXP-U32`): `anthropic/claude-opus-5-5` (726 assistant messages; 48 lab-debug fallback messages on `ai-gateway/gemini/gemini-4-neon`; all prose/proof README by Opus 5.5).
   - Verification (`EXP-U32-ver`): `ai-gateway/gemini/gemini-4-neon` (xhigh, 0 refusals) — second model family satisfied.
   - Add the writer/council/reviewer models actually used when the judge posts.
4. **Coordinate with `REV-255-UKI-revision.json`:**
   - `REV-255-UKI-revision.json` has `not_before: "2026-12-14T20:46:00Z"`. Set the same `not_before` here so the `#11407` update and the `#255` UKI revision land together and agree (and `REV-255-UKI`'s reply can mention we also verified `--no-hostonly` + `rd.qubes.lvm_device=` live against a PCI SD card).
