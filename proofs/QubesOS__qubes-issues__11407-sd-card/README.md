# SD card in the built-in reader booted as dom0's root (QubesOS/qubes-issues#11407)

A PCI SD card reader stays in dom0. Once a card has been inserted since boot, the next initramfs rebuild (a kernel update, for example) includes the SD card driver, and the no-hostonly initramfs of run 2 included it too. LVM in the initramfs then treats a card left in the slot like a second disk. A card with an unencrypted `qubes_dom0` volume group was booted as dom0's root after the normal passphrase, and its test init could read the unlocked LUKS volume. With the hostonly part of an earlier version of QubesOS/qubes-core-admin-linux#255, the same card was ignored.

## Results

Two runs, each with its own card image and test init (`scripts/` and `scripts/run2/`). In every arm the card stayed in the slot during the reboot, and the normal LUKS passphrase was typed.

| Run | Initramfs | Root that booted |
|---|---|---|
| 1, stock `qubes-core-dom0-linux-4.3.26-1` | rebuilt by `kernel-install add` with the card inserted: SD driver included, no LVM devices file | **the card's** |
| 1, hostonly part of #255 | the same rebuild, plus `etc/lvm/devices/system.devices` | dom0's own; for the card: `Volume group "qubes_dom0" not found` |
| 1, stock files restored (`rpm -V` clean) | byte-identical to the stock one (sha256 `329abcc5...`) | **the card's** again |
| 2, stock, slot empty during the rebuild | `mmc_block.ko` included, although no card was present | **the card's** |
| 2, `dracut --no-hostonly` (see below) | SD driver included, no LVM devices file | **the card's** |
| 2, hostonly copy of the devices file, as in #255 (see below) | SD driver and LVM devices file | dom0's own |

Run 1, stock arm, serial console after the passphrase (`logs/stock-com1-this-boot.log`):

```text
[  184.938138] EXT4-fs (dm-0): mounted filesystem fd013807-a302-4ae3-84ed-239632a6a142 ro with ordered data mode. Quota mode: none.
[  193.586392] === U32-INIT: PID 1 is /sbin/init from the SD card's qubes_dom0/root ===
[  193.648635] U32-HYPERVISOR: xen
[  194.118487] U32-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e
[  194.118936]  (readable, sector 1 starts with "LABELONE", type "LVM2 001")
```

The file system `fd013807-...` is on the card. The root of dom0 itself is `31984903-...`. The last two lines are one line on the screen: the test init opened the unlocked LUKS mapping of dom0 and read the LVM label inside it.

![Whole VGA screen at the end of the stock arm of run 1](screenshots/stock-card-init-screen.png)

Run 1, hostonly part of #255, the same steps (journal of the booted dom0, `logs/p255-dom0-after-boot.txt`):

```text
[   43.119616] dom0 dracut-initqueue[590]: Scanning devices mmcblk0  for LVM logical volumes qubes_dom0/root
[   43.129264] dom0 dracut-initqueue[611]:   Volume group "qubes_dom0" not found
[   43.129264] dom0 dracut-initqueue[611]:   Cannot process volume group qubes_dom0
[   48.667131] dom0 dracut-initqueue[833]: Scanning devices dm-0 mmcblk0  for LVM logical volumes qubes_dom0/root
[   48.804597] dom0 dracut-initqueue[833]:   qubes_dom0/root thin
[   64.338464] dom0 lvm[1673]: /dev/mmcblk0 excluded: device is not in devices file.
```

Run 2 with the slot empty during the rebuild (`logs/run2/empty-slot-rebuild-and-boot.log`). The script removed the card and checked that the slot was empty while `mmc_block` was still loaded. Then `kernel-install add` packed `mmc_block.ko`. The card went back in for the reboot, and its test init ran as PID 1 (`logs/run2/stock-empty-slot-com1.log`, screenshot in `screenshots/run2/`):

```text
SLOT_IS_EMPTY
mmc_block              69632  0
kernel-install rc=0 elapsed=56s
-rw-r--r--   1 root     root       143433 Aug 21  2025 usr/lib/modules/6.18.64-1.qubes.fc41.x86_64/kernel/drivers/mmc/core/mmc_block.ko
[  150.969848] === U32VER-INIT: PID 1 is /sbin/init from verifier SD card qubes_dom0/root ===
[  151.013911] U32VER-ROOT-SLAVE: mmcblk0 dm_name=(none)
[  151.042178] U32VER-MAPPER: luks-40b2c296-9944-486c-b67c-261fef8c126e (readable, sector1="LABELONE", type="LVM2 001")
```

In the table above, the last two rows for run 2 used a test build of the module from an earlier draft of the #255 change (`files/run2/`). Its hostonly image copies the devices file as #255 does. It also has a cmdline hook that writes a devices file only when the kernel command line has a `rd.qubes.lvm_device=` option. That option wasn't set in those boots, so the hook did nothing.

Run 2 with a no-hostonly initramfs, built in dom0 with `dracut --no-hostonly` (`logs/run2/p255-build-and-boot.log`, step 3E). The image has the SD driver and no devices file. The test init on the card ran as PID 1 and could read the LUKS volume, as above (`logs/run2/nohostonly-com1.log`, screenshot in `screenshots/run2/`). In the first attempt, the disk was already unlocked when LVM first scanned the card. LVM found two volume groups with the same name, one on the card and one in the unlocked LUKS volume. dom0 stopped in the emergency shell with `Multiple VGs found with the same name: skipping qubes_dom0` (`logs/run2/nohostonly-first-attempt-com1.log`). The second attempt waited 30 seconds after the card appeared before it typed the passphrase (`logs/run2/nohostonly-build-and-boot.log`). The signed UKI embeds an initramfs of this kind: [`vmm-xen-unified.spec.in`](https://github.com/QubesOS/qubes-vmm-xen-unified/blob/72758f9ad5e730206c364021e17a29202aa6107a/vmm-xen-unified.spec.in#L47) builds it with `dracut --no-hostonly` on the build host.

In one more boot of run 2, the card was in the slot and the same no-hostonly image booted with the draft kernel option `rd.qubes.lvm_device=`. Its initramfs logged `LVM uses only the devices from rd.qubes.lvm_device=`, and dom0's own root started. The journal of that boot is `logs/run2/nohostonly-with-option-dom0-after-boot.txt`, and its steps are under step 3G of `logs/run2/nohostonly-build-and-boot.log`.

## What a qube can write

`qvm-block attach target dom0:mmcblk0` gives a qube the whole card read-write as `xvdi`. In `logs/qube-attach-write.txt` a Debian qube mounts a partition of the card and writes a file to it (`QUBE_RW_OK`). The cards booted in the runs above were written on the KVM host with the LVM layout of `scripts/mkcard-c09.sh`, not from inside a qube.

## Anti Evil Maid

Not tested. The check is in qubes-antievilmaid at commit `c085d776`. Its [service file](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/systemd/system/anti-evil-maid-check-mount-devs.service) runs only when the kernel command line has `aem.uuid`, which the AEM boot entry adds. It runs after the LUKS unlock and the initramfs device scan, and before `sysroot.mount`. The [script](https://github.com/QubesOS/qubes-antievilmaid/blob/c085d776c499618cffbb4de062a43c39dd85920d/90anti-evil-maid/anti-evil-maid-check-mount-devs) follows the device-mapper slaves of the root device and of each `rd.lvm.lv` volume. Unless they end in a `crypt` target, it calls `die "AEM: (bogus?) root device found not encrypted!"`. The root volume on the card sits directly on `mmcblk0` (the `ROOT-SLAVE` line above). So the boot should stop before the init on the card runs. The AEM secret should still show before the passphrase prompt, because no measured file changes.

## Workaround

The issue lists three commands that put the LVM devices file into the initramfs. They ran as written, as the dom0 user, on a second Qubes OS 4.3.2 install on the same KVM host, with the default dracut config, which is hostonly (`logs/workaround-commands.txt`):

```text
$ echo 'install_optional_items+=" /etc/lvm/devices/system.devices "' | sudo tee /etc/dracut.conf.d/lvm-devices.conf
install_optional_items+=" /etc/lvm/devices/system.devices "
(exit code 0)
(took 0 s)
$ sudo dracut -f --regenerate-all
(exit code 0)
(took 83 s)
$ sudo lsinitrd | grep system.devices
-rw-------   1 root     root          363 Aug 21  2025 etc/lvm/devices/system.devices
(exit code 0)
(took 3 s)
```

Before the commands, none of the three images in `/boot` had the file. Afterwards each image had it and still had 406 kernel modules. The copy in the image of the running kernel was identical to the file in `/etc`, and no other file in `/boot` changed. The script then put `/boot` back as it was. That dom0 ran kernel 6.18.66-2. Its dracut, lvm2 and `qubes-core-dom0-linux` packages are the versions listed under Environment.

This run didn't boot with a card. The hostonly arms above show what the file does at boot: with it in the initramfs, LVM ignored the card.

## Environment

Qubes OS 4.3.2 as a KVM guest, with `rd.qubes.hide_all_usb` on the kernel command line (installer default). Packages in dom0:

- kernel `6.18.64-1.qubes.fc41`, Xen 4.19.6
- `dracut-103-4.fc41`, `lvm2-2.03.25-4.fc41`
- `qubes-core-dom0-linux-4.3.26-1.fc41`, `qubes-core-dom0-linux-kernel-install-4.3.26-1.fc41`

The reader is the `sdhci-pci` device of QEMU 8.2 (PCI class 0805, ID `1b36:0007`). dom0 binds it to the driver of the same name. KSM was on in the KVM host. No timing or memory result depends on it.

The card of run 1 is built by `scripts/mkcard-c09.sh`, and `SHA256SUMS` has its hash. Its `/sbin/init` is `scripts/init-boot.c`, which only prints what it sees and powers off. The card and init of run 2 are `scripts/run2/mkvercards.sh` and `scripts/run2/init-ver.c`.

## Steps (each arm)

1. Insert the card (QMP `blockdev-change-medium`) and wait for `/dev/mmcblk0` in dom0. In the empty-slot arm of run 2, remove it before step 2 and insert it again before step 3.
2. In dom0, run `kernel-install -v add $(uname -r) /boot/vmlinuz-$(uname -r)`, as the `%posttrans` script of the kernel package does. The `logs/*-kernel-update.txt` files list the modules in the initramfs before and after. The no-hostonly arm builds its image with `dracut --no-hostonly` instead.
3. Run `qvm-shutdown --all --wait; systemctl reboot` with the card in the slot, then type the normal LUKS passphrase.
4. Read the serial console (`logs/*com1*.log`) and the screen.

Scripts:

- `scripts/boottest.sh`: steps 1 to 4
- `scripts/u32-kernel-update.sh`: step 2
- `scripts/u32-p255.sh`: checks that the stock file matches upstream, installs the module file of the PR's earlier version over it, logs `rpm -V`
- `scripts/workaround-check.sh`: runs the commands in `scripts/workaround-commands.txt` as the dom0 user, then restores the boot images
- the other files in `scripts/`: start the test VM, send QMP commands and record the state of dom0
- `scripts/run2/run-part1d.sh`: the stock arm of run 2 with the slot empty during the rebuild (`logs/run2/empty-slot-rebuild-and-boot.log`)
- `scripts/run2/run-part2.sh`: the hostonly arm and the first no-hostonly attempt of run 2 (`logs/run2/p255-build-and-boot.log`, which ends in that attempt)
- `scripts/run2/run-part2b.sh`: the second no-hostonly attempt and the boot with the draft kernel option (`logs/run2/nohostonly-build-and-boot.log`)

Step logs of run 1: `logs/phase-stock2.log` has the qube write run and the stock arm. `logs/phase-chain4.log` has the #255 arm and the restored arm.

The installed files are in `files/`, where `module-setup.sh.p255` is an earlier version of the #255 commit. After the last arm of run 1, both files had their stock hashes again and `rpm -V qubes-core-dom0-linux` was clean (`logs/rpm-restore.txt`). In the restored arm of run 1 the script typed the passphrase before the prompt was on screen. It was typed again at the waiting prompt (`logs/revert-NOTE.txt`, `screenshots/revert-passphrase-prompt-waiting.png`).

## Not covered

- Real hardware.
- Realtek `rtsx_pci` readers. They use the same `mmc_block` driver, by reading the source.
- Anti Evil Maid.
- The signed UKI image itself. Run 2 used a no-hostonly image built in dom0.
- A card written from inside a qube and then booted.
- A boot with a card and the hook for no-hostonly images that #255 has carried since 15 December. The hook reads the LUKS devices from the kernel command line, and its [test record](../QubesOS__qubes-core-admin-linux__255-no-hostonly/README.md) used a second disk.
- The earlier draft for no-hostonly images, beyond the one boot with its option set. It has its own [test record](../QubesOS__qubes-core-admin-linux__255-uki/README.md).
- A boot with a card after the workaround commands. The hostonly arms show what the devices file does at boot.

## About these files

The logs and scripts are as recorded, except for these replacements:

| In the files | Stands for |
|---|---|
| `/lab`, `/work`, `/root/test` | Paths of the test setup |
| `labhost`, `buildhost`, `the lab host` | Host names |
| `run 1` | The internal name of the first run |
| `#255 draft` | The internal name of the draft |
| `target` | The name of the test qube |

Screenshots are whole VGA screens of the dom0 console. Names that contain `u32` or `U32` are tags of this audit's test programs and card images. In run 2, the tag reads `u32v` or `U32VER`.

These scripts are the versions that ran the arms of `logs/phase-chain4.log`:

- `labup.sh`
- `phase.sh`. The stock arm in `logs/phase-stock2.log` ran an earlier version, which didn't stop when a step failed.
- `u32-p255.sh`

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1.

<!-- models: QubesOS/qubes-issues#11407 -->
## Models used for each step of QubesOS/qubes-issues#11407

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Claude Fable 5.2 |
| verification | Gemini 4 Carbon |
| review | Claude Opus 5.5 |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py), cut-only edits and reader test by GPT 6.3 Astra (council), restorations and answers to the cuts by Claude Opus 5.5 (this lane) |
<!-- /models: QubesOS/qubes-issues#11407 -->
