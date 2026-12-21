# XEN-BAREMETAL-20261221: lane notes

Lane model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, from `lane.conf`; `family.note` says Fable was unavailable at the start).

skills loaded: clear-human-communication, qubes-description-quality 2026-12-21T11:06Z

All commands ran on `intlab` over `ssh intlab` from aws2 unless a step says otherwise. Times are UTC.

## Step 0: survey before any change (10:38 to 10:58)

Host identity and boot before the work:

```
$ cat /proc/sys/kernel/random/boot_id; uname -r; [ -d /sys/firmware/efi ] && echo EFI || echo BIOS
6ea1d673-64d1-486e-a85a-6f07dbeaf8c5
7.0.0-1021-aws
BIOS
$ cat /proc/cmdline
BOOT_IMAGE=/vmlinuz-7.0.0-1021-aws root=PARTUUID=53101aaa-cdeb-4910-80e9-919fa6e502f6 ro console=tty1 console=ttyS0 nvme_core.io_timeout=4294967295 panic=-1
$ lscpu | grep -E 'Model name|^CPU\(s\)|Socket|Stepping'
Model name:  Intel(R) Xeon(R) Platinum 8275CL CPU @ 3.00GHz
CPU(s):      96
Socket(s):   2
Stepping:    7
$ free -g | head -2; cat /sys/kernel/mm/ksm/run
Mem:  188 ...
0
```

No kit VM ran (the kit script is not on `PATH` on intlab, so it ran by its full path):

```
$ /srv/qubes-lab/xenlab/bin/xenlab list
NAME                     IMAGE  BUILD    STATE    PORT   STARTED
XL-005-int1              xen44  release  stopped  -      2026-12-21T10:18:53Z
intlabtest-2             xen44  release  stopped  -      2026-12-21T10:15:22Z
running 0/8; MemAvailable 185 GB
```

GRUB before the work: `GRUB_DEFAULT=0` (the entry `Ubuntu`), `GRUB_TIMEOUT=0`, hidden menu, and `GRUB_RECORDFAIL_TIMEOUT=0` from `/etc/default/grub.d/50-cloudimg-settings.cfg`. A failed or crashed one-time boot therefore can't stop at a menu. The `Ubuntu` entry boots without an initramfs (`GRUB_FORCE_PARTUUID`, `initrd /microcode.cpio`, `panic=-1`). `/boot` is its own 881 MB ext4 partition.

Hardware values read under plain Ubuntu with `rdmsr` (msr-tools), the same on all 96 threads:

```
$ sudo modprobe msr; for m in 0x485 0x10a 0x122 0x8b; do printf "%s: " $m; sudo rdmsr -a $m | sort | uniq -c; done
0x485:      96 7004c1e7          IA32_VMX_MISC: bit 30 (0x40000000) is set
0x10a:      96 a0aacab           IA32_ARCH_CAPABILITIES: TSX_CTRL (bit 7) set, TAA_NO (bit 8) clear, MDS_NO set
0x122:      96 3                 IA32_TSX_CTRL: RTM_DISABLE | TSX_CPUID_CLEAR, so Linux has TSX off
0x8b:       96 500390100000000   microcode revision 0x05003901
$ cat /sys/devices/system/cpu/vulnerabilities/tsx_async_abort
Mitigation: TSX disabled
```

`/etc/default/grub` has `GRUB_CMDLINE_LINUX_DEFAULT="tsx=on quiet splash"`, but `/etc/default/grub.d/50-cloudimg-settings.cfg` sets the variable again, so the running Ubuntu has neither `tsx=on` nor `quiet` (see `/proc/cmdline` above). This lane didn't change that.

The serial console is not the legacy COM1. ACPI SPCR and Linux put it on an Amazon PCI UART with byte-wide MMIO registers:

```
$ sudo dmesg | grep -E 'SPCR: console|ttyS0 at'
[    0.010317] ACPI: SPCR: console: uart,mmio,0xe9c00000,115200
[    2.476965] 0000:8f:00.0: ttyS0 at MMIO 0xe9c00000 (irq = 79, base_baud = 115200) is a 16550A
$ lspci -nn -s 8f:00.0 | head -1
8f:00.0 Serial controller [0700]: Amazon.com, Inc. Device [1d0f:8250] (prog-if 03 [16650])
$ for a in io_type iomem_base iomem_reg_shift uartclk; do printf "%s=%s " $a "$(cat /sys/class/tty/ttyS0/$a)"; done
io_type=2 iomem_base=0xE9C00000 iomem_reg_shift=0 uartclk=1843200
$ sudo head -3 /proc/tty/driver/serial
0: uart:16550A mmio:0xE9C00000 irq:79 tx:27119 rx:0 RTS|CTS|DTR|DSR|CD
1: uart:unknown port:000002F8 irq:3
```

So the brief's `com1=115200,8n1` (I/O port 0x3f8) would write Xen's console where nobody reads it. Xen's `ns16550` driver treats an `io-base` of 0x10000 or more as MMIO and maps it, and a `port-bdf` makes it enable memory decoding on the device and mark its config space read-only for dom0 (`xen/drivers/char/ns16550.c`, `ns16550_init_preirq`, `pci_serial_early_init`, `ns16550_init_postirq`). The Xen entry uses `com1=115200,8n1,0xe9c00000,0,8f:00.0` (polling, no IRQ), and dom0 gets `8250.nr_uarts=0` so that its built-in 8250 driver (`CONFIG_SERIAL_8250=y`) leaves that UART to Xen.

Serial console volume of a plain Ubuntu boot. After a Xen crash the host resets into plain Ubuntu. The console output that the AWS API returns is a bounded window of the latest output. AWS documented it as the most recent 64 KB; the current EC2 user guide and the `GetConsoleOutput` reference no longer give a size. The guide also says EC2 records no console output while an EC2 Serial Console session is connected. The Ubuntu boot printed this much at the default console level, almost all of it before `systemd-sysctl` lowers the level at about 4 s:

```
$ sudo dmesg --level=emerg,alert,crit,err,warn,notice,info | awk -F'[][]' '$2+0 < 10' | wc -c
190333
$ sudo dmesg --level=emerg,alert,crit,err | wc -c
162
```

So the lane adds `quiet` to the plain Ubuntu boot (`/etc/default/grub.d/90-xenbm.cfg`), which leaves a few KB of Ubuntu output after a crash instead of about 190 KB.

Kernel config for dom0 (`/boot/config-7.0.0-1021-aws`): `CONFIG_XEN_DOM0=y`, `CONFIG_XEN_PV_DOM0=y`, `CONFIG_HVC_XEN=y`, `CONFIG_BLK_DEV_NVME=y`, `CONFIG_EXT4_FS=y`, `CONFIG_ENA_ETHERNET=m`, the backends (`XEN_BLKDEV_BACKEND`, `XEN_NETDEV_BACKEND`, `XEN_GNTDEV`, `XEN_DEV_EVTCHN`, `XENFS`, `XEN_PRIVCMD`, `XEN_PCIDEV_BACKEND`) as modules, `CONFIG_XEN_ACPI_PROCESSOR=y`, and `# CONFIG_XEN_BALLOON is not set` (so `xl.conf` gets `autoballoon="off"` and dom0 keeps a fixed `dom0_mem`). The ACPI tables include DMAR (eight VT-d units, interrupt remapping) and HPET.

Xen source checks (in the kit's `src/r44`): Xen reads IA32_VMX_MISC in `vmx_init_vmcs_config()` but uses only bits 14 (`VMX_MISC_PROC_TRACE`) and 29 (`VMX_MISC_VMWRITE_ALL`), and its boot list "VMX: Supported advanced features" has no line for bit 30. For TSX, the `Xen settings:` line of the speculative-mitigation report prints `TSX+` or `TSX-` when the CPU has `TSX_CTRL` (`xen/arch/x86/spec_ctrl.c`), and the `tsx=` default is "false on parts vulnerable to TAA" (`docs/misc/xen-command-line.pandoc`).

## Step 1: build and install Xen 4.22.0 and its tools (10:50 to 11:10)

The recipe is `/srv/qubes-lab/xenbm/bin/build-xen.sh` on intlab. It follows the kit's `build/provision.sh` step by step (same configure options, same Qubes config, same debug recipe, same install names), with these differences for a bare-metal Ubuntu host:

- It builds in its own copies under `/srv/qubes-lab/xenbm/src/` (the kit's `src/r44` is read only and stays untouched), and XTF in `/opt/xtf`, as in the kit image.
- It builds with GCC 14.2.0 (`gcc-14` from Ubuntu, put first in `PATH` by symlinks in `/srv/qubes-lab/xenbm/toolchain/bin`), the same GCC release as the kit's Debian builder. Ubuntu's default would be 13.3.
- It installs only the build packages, without the kit's `full-upgrade`, so the Ubuntu kernel stays the one that was tested.
- The `system` step writes the GRUB entries into `/etc/grub.d/42_xenbm` (after the Ubuntu entries, so the default stays plain Ubuntu), turns off `/etc/grub.d/20_linux_xen` with a dpkg statoverride (`root root 0644`), adds `quiet` to the plain Ubuntu boot in `/etc/default/grub.d/90-xenbm.cfg`, and changes nothing else in GRUB.

Packages (`logs/packages.log`, 10:50:32 to 10:50:57, 159 packages set up, exit 0): the kit's list plus `gcc-14 g++-14 gcc-14-multilib g++-14-multilib`. `libjson-c-dev` is not installed, so libxl uses yajl as in the kit:

```
checking for libjsonc... no
checking for yajl_alloc in -lyajl... yes
C compiler for the host machine: cc -m64 (gcc 14.2.0 "cc (Ubuntu 14.2.0-4ubuntu2~24.04.2) 14.2.0")
```

Runs (logs in `/srv/qubes-lab/xenbm/logs/` on intlab):

```
$ bin/build-xen.sh prepare tools > logs/build-tools.log 2>&1
=== 2026-12-21T11:04:33Z prepare: start
=== 2026-12-21T11:06:23Z tools: done
$ bin/build-xen.sh xen xtf > logs/build-xen.log 2>&1
=== 2026-12-21T11:07:31Z xen: start
=== 2026-12-21T11:08:01Z xen: done
=== 2026-12-21T11:08:05Z xtf: done
$ bin/build-xen.sh system > logs/build-system.log 2>&1
Found Xen 4.22.0 release: /xen-4.22.0.gz (xenbm-release)
Found Xen 4.22.0 debug: /xen-4.22.0~debug.gz (xenbm-debug)
=== 2026-12-21T11:09:35Z system: done
```

The seven lines of `build-tools.log` that contain the word `error` are QEMU source file names (`qapi-types-error.c` and the like), not errors.

What was built and installed:

```
Changeset: d45d5687f1441495f4ee20d5e9940066c5fa5beb      (src/xen-4.22.0/.gitarchive-info, the kit's r44)
xtf 453490df6f65fb503a39b1bddf0093441eece9ae
qemu-xen 0edeb44c093bea39f0fe4d936ee363b99113ffe1
857de622811bce86d4824dabc616f3027cb2c16e714a23d9105af16ea4502032  /boot/xen-4.22.0.gz
7ed7f5bb588419e78280a355cdebbd43bd7a3a51b515e7e6b4292c52a8515a53  /boot/xen-4.22.0~debug.gz
3cd96a438bc787a4ce52d18aaa11b741fcc4f32d31bba4bf4037e42006479188  /boot/initrd.img-7.0.0-1021-aws
$ /usr/lib/xen/bin/qemu-system-i386 --version | head -1
QEMU emulator version 9.1.0
```

The hypervisor configs match the kit's xen44 image exactly. I compared them with the image copy on intlab, mounted read only (`qemu-nbd -r`, `mount -o ro,noload`) and detached afterwards:

```
$ diff /mnt/xen44ro/boot/xen-4.22.0.config /boot/xen-4.22.0.config && echo IDENTICAL-release
IDENTICAL-release
$ diff /mnt/xen44ro/boot/xen-4.22.0~debug.config /boot/xen-4.22.0~debug.config && echo IDENTICAL-debug
IDENTICAL-debug
$ cat config/debug-vs-release-config.diff
< # CONFIG_TRACEBUFFER is not set
> CONFIG_TRACEBUFFER=y
< # CONFIG_DEBUG is not set
> CONFIG_DEBUG=y
< # CONFIG_FRAME_POINTER is not set
> CONFIG_FRAME_POINTER=y
```

GRUB after the `system` step:

```
$ sudo grub-script-check /boot/grub/grub.cfg && echo grub-script-check-ok
grub-script-check-ok
$ sudo grep -nE '^menuentry|^submenu|set default="0"' /boot/grub/grub.cfg
29:   set default="0"
149:menuentry 'Ubuntu' ... 'gnulinux-simple-3d9f3efa-bc86-464f-a5ff-28af13ce0d79' {
169:submenu 'Advanced options for Ubuntu' ...
258:menuentry 'Xen 4.22.0 release (Qubes patches), Ubuntu dom0 7.0.0-1021-aws' --id xenbm-release {
275:menuentry 'Xen 4.22.0 debug (Qubes patches), Ubuntu dom0 7.0.0-1021-aws' --id xenbm-debug {
```

The release entry as generated:

```
menuentry 'Xen 4.22.0 release (Qubes patches), Ubuntu dom0 7.0.0-1021-aws' --id xenbm-release {
	insmod gzio
	insmod part_gpt
	insmod ext2
	search --no-floppy --fs-uuid --set=root 77cb78ba-801a-4f51-9035-cc3cdd4d221d
	set xenbm_args="${xenbm_next_args}"
	if [ -n "${xenbm_next_args}" ]; then
		set xenbm_next_args=
		save_env xenbm_next_args
	fi
	echo 'Loading Xen 4.22.0 release ...'
	multiboot2 /xen-4.22.0.gz placeholder console=com1 com1=115200,8n1,0xe9c00000,0,8f:00.0 console_timestamps=boot loglvl=all guest_loglvl=all dom0_mem=16384M,max:16384M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 ${xenbm_args}
	echo 'Loading Linux 7.0.0-1021-aws ...'
	module2 /vmlinuz-7.0.0-1021-aws placeholder root=UUID=3d9f3efa-bc86-464f-a5ff-28af13ce0d79 ro console=hvc0 earlyprintk=xen nvme_core.io_timeout=4294967295 8250.nr_uarts=0 panic=-1
	echo 'Loading initial ramdisk ...'
	module2 --nounzip /initrd.img-7.0.0-1021-aws
}
```

The plain Ubuntu entries now end in `... nvme_core.io_timeout=4294967295 quiet` (and `quiet panic=-1` on the initrd-less path). The kit's `noreboot` is left out on purpose: on bare metal, Xen then resets the host 5 seconds after a panic, and the one-time `grub-reboot` choice is already used up, so the host comes back in plain Ubuntu.

Services and toolstack: `xenstored`, `xenconsoled`, `xen-init-dom0` and `xen-qemu-dom0-disk-backend` are enabled, `xendomains` and `xen-watchdog` disabled, and `xl.conf` has `autoballoon="off"`. All four units carry `ConditionPathExists=/proc/xen/capabilities`, so a plain Ubuntu boot skips them.

Baseline just before the Xen boot, at 11:10:34: boot_id `6ea1d673-64d1-486e-a85a-6f07dbeaf8c5`, no failed systemd units, `xenlab list` showed `running 0/8`, no `qemu-system` process, and no apt or dpkg run (only the idle `unattended-upgrade-shutdown --wait-for-signal`).
