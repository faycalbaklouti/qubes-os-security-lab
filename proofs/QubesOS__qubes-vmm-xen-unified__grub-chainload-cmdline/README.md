# The GRUB entry for the unified Xen image doesn't boot dom0

The package `qubes-vmm-xen-unified` ships Xen, the dom0 kernel and an initramfs as one signed EFI image, and its script `25_unified_xen_linux` adds a GRUB entry for that image. On an updated Qubes OS 4.3.2 that entry fails in two ways. Started from `/boot`, Xen stops in its EFI loader. Started from the ESP, Xen boots, but dom0 gets none of its options and ends in the emergency shell.

The package isn't part of a default install and its script carries a `WIP` note. Verdict: `bug:low`, kept in this tracker.

## Result

The image is the same in all three runs: built in dom0 with the shipped `uki-generate`, with an empty `[global]` config as in the package spec, and signed with a test key.

| Run | How GRUB started the image | Result |
|---|---|---|
| 16A | the generated entry, image on `/boot` (ext4) | Xen stops: `Couldn't obtain the File System Protocol Interface` |
| 16B | same argument layout, image on the ESP | Xen boots, dom0's command line is only the word `kernel`, and dom0 drops to the emergency shell |
| 16C | image name, `--`, Xen options, `--`, dom0 options | boots; Xen and dom0 have their options |

In run 16C, dom0's command line also starts with `kernel`, followed by its options.

The generated entry has three faults:

```text
226-	insmod chainload
227-	chainloader /uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi placeholder console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 ${xen_rm_opts} -- placeholder root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles 
```

1. The GRUB module is `chain`, not `chainload`. GRUB prints an error and goes on, because the `grubx64.efi` built by Fedora has `chain` built in.
2. The image sits on `/boot`, which is ext4. Xen 4.19 asks the firmware for the file system of the device it was loaded from before it looks at the config built into the image, and the firmware has none for ext4. Upstream fixed this in [880e40b187aa](https://github.com/xen-project/xen/commit/880e40b187aa7c50cb32b20498aeed622f0062c7). The `stable-4.19` branch doesn't have that commit. An earlier proof in this tracker hit the same stop while testing another change and booted under BIOS instead ([255-uki proof](../QubesOS__qubes-core-admin-linux__255-uki/README.md), section "Why not under UEFI").
3. The line has one `--`. The Xen EFI loader takes the words before the first `--` as its own arguments, and everything after it as the hypervisor command line. Xen then passes to dom0 only what follows a second ` -- `. So the Xen options in front are not applied as options, Xen is handed the options meant for dom0, and dom0 is handed nothing.

The source lines for points 2 and 3 are in sections B3 to B6 of the [source check](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/logs/source-check.log).

### Run 16A: the generated entry

![GRUB reports that chainload.mod was not found, the Xen EFI loader starts, then GRUB says it failed to boot both default and fallback entries](screenshots/16a-uki-grub-ext4.png)

The serial console shows the reason Xen gives (`logs/wave6.log`, section 16A). The whole console is `logs/serial/16a-uki-grub-ext4-com1.log`:

```text
Loading Unified Xen 4.19.6-7 with Linux 6.18.66-2-1.fc41...
error: file `/grub2/x86_64-efi/chainload.mod' not found.
Xen 4.19.6 (c/s ) EFI loader
Couldn't obtain the File System Protocol Interface: ErrCode: 0x8000000000000003
```

### Run 16B: the same layout from the ESP

The serial console stops after the Xen EFI loader lines: `Using builtin config file` and the load addresses of the kernel and the ramdisk. The screen shows the rest: dom0 asks for the disk passphrase, fails to switch root and enters emergency mode. In that shell:

![dom0 emergency shell: cat /proc/cmdline prints the single word kernel, uname -r prints 6.18.66-2.qubes.fc41.x86_64](screenshots/16b-1dash-emergency-cmdline.png)

The Xen log was unreadable in this run. Only the loader code indicates that Xen got the dom0 options.

### Run 16C: two separators

The two command lines from the serial console, as recorded in the run log:

```text
(XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off
[ 1.836154] Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-c81f-48c6-aa77-0b28c6c226c0 rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
```

In the booted dom0, `xl info` and `/proc/cmdline` match these lines (section 16C of the run log).

## What a fix needs

The layout of run 16C: `chainloader <image> placeholder -- <Xen options> -- <dom0 options>`, with `insmod chain`. The image also has to stay on the ESP until Qubes OS ships a Xen with the upstream commit. No patch was written.

## Setup

| Item | Value |
|---|---|
| Script under test | `25_unified_xen_linux` from `qubes-vmm-xen-unified` `main` at `72758f9` (copy in `scripts/`) |
| dom0 | Qubes OS 4.3.2 installed in UEFI mode, updated to Xen 4.19.6-7, kernel 6.18.66-2, `qubes-core-dom0-linux` 4.3.26-1, GRUB 2.06-8 |
| Image | 81,750,249 bytes unsigned; Xen 4.19.6, kernel 6.18.66-2 and dom0's own hostonly initramfs |
| Machine | QEMU 8.2.2 (q35, KVM), OVMF 2024.02 without Secure Boot, S3 disabled |

KSM was on at the KVM host. Nothing here depends on timing or memory. The package isn't installed on the two other Qubes OS 4.3.2 systems that were checked, a second virtual machine and a bare-metal machine (`logs/package-not-installed.log`). Entries and markers that start with `U42` are this audit's test names, and lab host names and directories are replaced in the logs.

## Reproduce

1. Build the image the way the package spec does, with `uki-generate` and an empty `[global]` config. Put it in `/boot` as `uki-xen-signed-<version>.efi`.
2. Install `25_unified_xen_linux` in `/etc/grub.d/`, run `grub2-mkconfig -o /boot/grub2/grub.cfg` and boot the entry "Qubes, with Unified Xen Linux".
3. Copy the image to `\EFI\qubes\` and boot it with the two `40_custom` entries from `scripts/wave6-v3.sh`.

`scripts/wave6-v3.sh` is the whole run and `logs/wave6.log` its output. The same log holds the runs for the [image builder](../QubesOS__qubes-vmm-xen-unified__generate-boot-img/README.md) and for [Secure Boot with test keys](../QubesOS__qubes-vmm-xen-unified__uki-secure-boot-test-keys/README.md). The helper scripts are in the [install folder](../QubesOS__qubes-anaconda__r432-uefi-install-boot-chain/README.md).

## Not tested

- An image built exactly like the package, with `dracut --no-hostonly`. This run used dom0's hostonly initramfs.
- Real hardware. All boots ran under OVMF.
- The Xen log of run 16B.

## Files

| File | Content |
|---|---|
| `logs/wave6.log`, `scripts/wave6-v3.sh` | the whole run and its script |
| `logs/serial/16a-*`, `16b-*`, `16c-*` | serial console of the three boots |
| `screenshots/16a-*.png`, `16b-*.png` | whole-screen captures of runs 16A and 16B (passphrase prompt, emergency mode, the shell) |
| `scripts/25_unified_xen_linux`, `scripts/uki-generate` | the script under test and the image builder from dom0 |
| `scripts/u42-16b-shell.sh` | the keystrokes sent to the emergency shell in run 16B |

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Claude Fable 5.2, source check by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Fable 5.2, Claude Opus 5.5 and Claude Fable 5.1.
