# EXP-U42 finding 02: `25_unified_xen_linux` (qubes-vmm-xen-unified 72758f9) builds a GRUB entry whose command lines Xen splits wrongly

Internal lane report (ai-gateway/gemini/gemini-4-neon, refusal fallback). Public text and any patch go through the Fable/Opus writer lane.

Verdict: CONFIRMED live (nested KVM, OVMF, real R4.3.2 UKI). Kind/priority proposal: `bug:low` (the package is not installed by default and the script says "WIP: To activate for final integration"). Route: tracker note. No duplicate found (`repo:QubesOS/qubes-issues 25_unified_xen_linux` only finds qubes-issues#8206 "Sign boot images", the tracking issue for this work).

## The generated entry

`grub2-mkconfig` in the updated R4.3.2 dom0 (Xen 4.19.6-7, kernel 6.18.66-2) with the stock script installed and `/boot/uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi` present produced (wave 6, `poc/wave6.log`):

```
menuentry 'Qubes, with Unified Xen Linux' ... 'uki-xen-gnulinux-simple-/dev/mapper/qubes_dom0-root' {
	insmod part_gpt
	insmod ext2
	search --no-floppy --fs-uuid --set=root 05d5e15e-8fac-445b-9830-5307c9c2d963
	echo	'Loading Unified Xen 4.19.6-7 with Linux 6.18.66-2-1.fc41...'
	...
	insmod chainload
	chainloader /uki-xen-signed-4.19.6r7+6.18.66r2-1.fc41.efi placeholder  console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 ${xen_rm_opts} -- placeholder root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=luks-1a5c0c66-... rd.lvm.lv=qubes_dom0/root rd.lvm.lv=qubes_dom0/swap plymouth.ignore-serial-consoles
}
```

Three problems, each seen live:

1. `insmod chainload`: there is no such module (it is `chain`). GRUB prints `error: file '/grub2/x86_64-efi/chainload.mod' not found.` and carries on, because Fedora's `grubx64.efi` has `chain` built in.
2. The UKI is chainloaded from `/boot`, which is ext4. Xen 4.19.6's EFI loader calls `get_parent_handle()` before it reads the built-in config and stops: `Couldn't obtain the File System Protocol Interface: ErrCode: 0x8000000000000003` (run 16A). Already known: fixed upstream in xen-project/xen@880e40b187aa, not backported to stable-4.19 (noted by REV-255-UKI).
3. Only one `--`. Xen's EFI loader (`get_argv()` in `xen/common/efi/boot.c` 4.19) treats the words before the first `--` as loader arguments: `placeholder` is the image name and every later word without a leading `-` becomes the config section name (the last one wins). The text after the first `--` becomes Xen's own command line, and Xen hands dom0 only what follows a second ` -- `. With one `--`, Xen gets dom0's options and dom0 gets none.

## Live comparison on the ESP (FAT, so item 2 does not interfere)

The same snakeoil-signed UKI (empty `[global]` built-in config, exactly like `vmm-xen-unified.spec.in`) was copied to `\EFI\qubes\` and started from two `40_custom` entries that differ only in the chainloader arguments.

| Run | chainloader arguments | Serial (COM1) | dom0 |
|---|---|---|---|
| 16B | stock layout: `placeholder <Xen options> -- placeholder <dom0 options>` | `Loading U42 UKI ESP 1-dash...`, `Xen 4.19.6 (c/s ) EFI loader`, `Using builtin config file`, then nothing (Xen has no `console=com1`) | VGA console asks for the LUKS passphrase; after it, `Failed to start initrd-switch-root.service` and emergency mode. In that shell `cat /proc/cmdline` prints `kernel` and `uname -r` prints `6.18.66-2.qubes.fc41.x86_64` (screenshot `poc/16b-1dash-emergency-cmdline.png`; also `16b-1dash-60s.png`, `16b-1dash-150s.png`) |
| 16C | `placeholder -- <Xen options> -- <dom0 options>` | `(XEN) Command line: console=vga,com1 com1=115200,8n1 dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 no-real-mode edd=off`; `Kernel command line: kernel root=/dev/mapper/qubes_dom0-root ro console=hvc0 console=tty0 rd.luks.uuid=... rd.lvm.lv=... plymouth.ignore-serial-consoles` | boots normally; `xl info` `xen_commandline` and `/proc/cmdline` match the serial lines |

So with the stock layout the signed image boots Xen without `smt=off`, `dom0_mem`, `ucode=scan` or the grant-table limits, and dom0 without `root=`, `rd.luks.uuid` or its console.

## Fix direction (for the writer lane)

`chainloader <uki> placeholder -- ${xen_args} ${xen_rm_opts} -- root=... ${args}` (the 16C layout), `insmod chain`, and keep the UKI on the ESP until Xen with 880e40b187aa is shipped. The cosmetic version string (`Linux 6.18.66-2-1.fc41`) comes from the same script's file-name parsing.
