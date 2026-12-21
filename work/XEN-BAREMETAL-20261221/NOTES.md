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

## Step 2: the first one-time Xen boot (11:12 to 11:42)

```
$ /srv/qubes-lab/xenlab/bin/xenlab list | tail -1; pgrep -a qemu-system || echo no-qemu
running 0/8; MemAvailable 185 GB
no-qemu
$ sudo grub-reboot xenbm-release && sudo grub-editenv list
next_entry=xenbm-release
$ date -u +%FT%TZ; (sleep 3; sudo systemctl reboot) &
2026-12-21T11:12:05Z
```

The host booted Xen, but my wait loop on aws2 reported no SSH after 1512 s (11:37:17). sshd was in fact answering: the ssh client refused to connect because all three host keys had changed, and the loop threw that error away.

```
$ ssh intlab true
@    WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!     @
The fingerprint for the ED25519 key sent by the remote host is
SHA256:4rf6WFPxWU5rmKoq/+UsirLY5ejyNX3gdCWxbAMyzgc.
Host key verification failed.
$ ssh-keygen -l -F <intlab> -f /root/.ssh/known_hosts      (aws2, entries written 10:18:04)
<intlab> ED25519 SHA256:ooN+j4qfYInZgblwISI39hdaySEP9psr9h4mE9KoYOA
<intlab> RSA SHA256:A2o5k0eIVlFKZWX7vqt12IRj64mJUN36qzgAQN4ur0U
<intlab> ECDSA SHA256:nsOAPMWCiMReTqUWLrOI1fJeDZzhM1a89f+d4EGapGM
$ ssh-keyscan -t rsa,ecdsa,ed25519 <intlab> | ssh-keygen -lf -
3072 SHA256:03ibax1J5TTpIqugbuI5SHfjxlcci1jsan6DEJpoy9M <intlab> (RSA)
256 SHA256:t2ANlkcVsXW/eqvxc1YL5VVZFmcQuI5X3fR8j4gIxiQ <intlab> (ECDSA)
256 SHA256:4rf6WFPxWU5rmKoq/+UsirLY5ejyNX3gdCWxbAMyzgc <intlab> (ED25519)
```

I didn't accept the new keys into the shared `/root/.ssh/known_hosts` on aws2, which the brief puts outside this lane's scope. I pinned the scanned keys in a lane-local file (`/srv/lanes/XEN-BAREMETAL-20261221/tmp/intlab_known_hosts`, used with `-o UserKnownHostsFile=... -o StrictHostKeyChecking=yes`). Then I checked that this was the real intlab, using data that only intlab has:

```
boot_id b8706a14-97f7-43c4-b238-a32e73571f10
hypervisor xen
up since 2026-12-21 11:25:58
$ journalctl --list-boots | tail -3
 -2 e8995c1937db40f68bb53c166a11d71e Mon 2026-12-21 09:53:50 UTC Mon 2026-12-21 09:57:04 UTC
 -1 6ea1d67364d1486ea85a6f07dbeaf8c5 Mon 2026-12-21 10:13:29 UTC Mon 2026-12-21 11:12:15 UTC
  0 b8706a1497f743c4b238a32e73571f10 Mon 2026-12-21 11:26:08 UTC Mon 2026-12-21 11:42:11 UTC
$ sudo sha256sum /boot/xen-4.22.0.gz
857de622811bce86d4824dabc616f3027cb2c16e714a23d9105af16ea4502032  /boot/xen-4.22.0.gz
$ ls -la --time-style=full-iso /etc/ssh/ssh_host_*_key.pub; for f in ...; do ssh-keygen -lf $f; done
... 2026-12-21 11:30:13.127134119 +0000 /etc/ssh/ssh_host_ecdsa_key.pub
... 2026-12-21 11:30:13.146366817 +0000 /etc/ssh/ssh_host_ed25519_key.pub
... 2026-12-21 11:30:13.105706215 +0000 /etc/ssh/ssh_host_rsa_key.pub
256 SHA256:t2ANlkcVsXW/eqvxc1YL5VVZFmcQuI5X3fR8j4gIxiQ root@<hostname> (ECDSA)
256 SHA256:4rf6WFPxWU5rmKoq/+UsirLY5ejyNX3gdCWxbAMyzgc root@<hostname> (ED25519)
3072 SHA256:03ibax1J5TTpIqugbuI5SHfjxlcci1jsan6DEJpoy9M root@<hostname> (RSA)
```

The previous boot in the journal is my pre-reboot boot, and the hypervisor hash is my build. So the host is intlab, and the new keys are its own.

Timeline of this boot: the old boot's last journal entry is at 11:12:15, and the new kernel started at 11:25:58, so a reboot of this c5.metal takes about 14 minutes until the kernel starts. cloud-init then held SSH back until 11:30:15.

### Why the host keys changed

Under Xen, cloud-init didn't recognise the EC2 platform, sent its metadata requests without an IMDSv2 token, got `401 Unauthorized` for 235 s, and fell back to `DataSourceNone`. Its instance-id then changed from the real one to `iid-datasource-none`, so it took the boot for a new instance and ran its once-per-instance modules, which delete and regenerate the SSH host keys. From `/var/log/cloud-init.log` (IMDS address and instance id masked):

```
2026-12-21 10:13:31,766 - DataSourceEc2.py[DEBUG]: strict_mode: warn, cloud_name=aws cloud_platform=ec2
2026-12-21 10:13:32,385 - url_helper.py[DEBUG]: Read from http://<imds>/latest/api/token (200, 56b) after 1 attempts
2026-12-21 11:26:15,906 - DataSourceEc2.py[DEBUG]: strict_mode: warn, cloud_name=unknown cloud_platform=ec2
2026-12-21 11:26:15,928 - url_helper.py[WARNING]: Calling 'http://<imds>/2009-04-04/meta-data/instance-id' failed [0/240s]: 401 Client Error: Unauthorized
2026-12-21 11:30:11,217 - DataSourceEc2.py[CRITICAL]: Giving up on md from [...] after 235 seconds
2026-12-21 11:30:11,218 - sources[DEBUG]: Detected DataSourceNone
2026-12-21 11:30:11,246 - stages.py[DEBUG]: previous iid found to be <instance-id>
2026-12-21 11:30:11,248 - main.py[DEBUG]: [net] init will now be targeting instance id: iid-datasource-none. new=True
```

The platform check fails because cloud-init takes the machine UUID from `/sys/hypervisor/uuid` before DMI (`cloudinit/sources/DataSourceEc2.py`, line 881), and it fetches the token only when the platform is AWS (line 309). Xen gives dom0 an all-zero UUID, while the DMI UUID starts with `ec2`:

```
$ cat /sys/hypervisor/uuid
00000000-0000-0000-0000-000000000000
$ sudo cut -c1-3 /sys/class/dmi/id/product_uuid
ec2
881:        uuid = util.load_text_file("/sys/hypervisor/uuid").strip()
883:    uuid = uuid or dmi.read_dmi_data("system-uuid") or ""
309:        if self.cloud_name not in IDMSV2_SUPPORTED_CLOUD_PLATFORMS:
310:            return
```

Each later switch between Xen and plain Ubuntu would flip the instance-id again and regenerate the keys again, after another 4-minute wait under Xen. Files under `/etc` that changed after the build (`find /etc -newer logs/build-system.log`): the six SSH host key files, `/etc/hostname` (same content), `/etc/shadow` (no change in any account's lock state or change date), `/etc/netplan/50-cloud-init.yaml` (`dhcp6: false` became `dhcp6: true`) and `/etc/apt/sources.list.d/ubuntu.sources` (the main suites moved from `http://us-east-1.ec2.archive.ubuntu.com/ubuntu/` to `http://archive.ubuntu.com/ubuntu`; the apt list files from the 10:50 `apt-get update` show the old mirror).

Fix, applied at 11:52 under Xen and added to the `system` step of `build-xen.sh` for rebuilds:

```
$ sudo touch /etc/cloud/cloud-init.disabled
$ sudo sed -i 's/^      dhcp6: true$/      dhcp6: false/' /etc/netplan/50-cloud-init.yaml
$ sudo sed -i 's#^URIs: http://archive.ubuntu.com/ubuntu$#URIs: http://us-east-1.ec2.archive.ubuntu.com/ubuntu/#' /etc/apt/sources.list.d/ubuntu.sources
$ sudo grep -n dhcp6 /etc/netplan/50-cloud-init.yaml; grep -n '^URIs' /etc/apt/sources.list.d/ubuntu.sources; sudo netplan generate && echo netplan-generate-ok
8:      dhcp6: false
44:URIs: http://us-east-1.ec2.archive.ubuntu.com/ubuntu/
52:URIs: http://security.ubuntu.com/ubuntu
netplan-generate-ok
```

The kit images disable cloud-init the same way. The keys generated at 11:30:13 stay, since cloud-init deleted the old private keys. The orchestrator has to replace intlab's three entries in aws2's `/root/.ssh/known_hosts` once (see SUMMARY.md). The new fingerprints were also printed to the serial console at 11:30:14 by cloud-init's `keys_to_console`, between `-----BEGIN SSH HOST KEY FINGERPRINTS-----` lines, which gives an independent check through the AWS console output.

## Step 3: state under Xen (first Xen boot, 11:43)

The full report is `logs/check-20261221T114307Z-b8706a14-97f7-43c4-b238-a32e73571f10.log` (from `bin/xen-check.sh`), with `xl-dmesg-<boot_id>.log` and `dmesg-<boot_id>.log` next to it on intlab. Decisive lines:

```
$ cat /sys/hypervisor/type; uname -r
xen
7.0.0-1021-aws
$ sudo xl info | grep -E 'nr_cpus|nr_nodes|threads_per_core|virt_caps|total_memory|xen_version|xen_scheduler|xen_commandline'
nr_cpus                : 48
nr_nodes               : 2
threads_per_core       : 1
virt_caps              : pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1
total_memory           : 196240
xen_version            : 4.22.0
xen_scheduler          : credit2
xen_commandline        : placeholder console=com1 com1=115200,8n1,0xe9c00000,0,8f:00.0 console_timestamps=boot loglvl=all guest_loglvl=all dom0_mem=16384M,max:16384M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
$ sudo xl list
Domain-0                                     0 16384    48     r-----      94.9
$ sudo xl dmesg | grep -m2 -E 'Xen version|BSP microcode'
(XEN) [000001013bcb0514] Xen version 4.22.0 (<email>) (gcc (Ubuntu 14.2.0-4ubuntu2~24.04.2) 14.2.0) debug=n Mon Dec 21 11:07:33 UTC 2026
(XEN) [000001013d00c11e] BSP microcode revision: 0x05003901
```

VMX: Xen lists the features below. It reads IA32_VMX_MISC but prints no line for it, so bit 30 doesn't appear in `xl dmesg`. Under plain Ubuntu the MSR reads `0x7004c1e7` on all 96 threads, so bit 30 is set on this CPU (step 0). Under Xen, dom0 is a PV guest and can't read it:

```
(XEN) [    1.578566] VMX: Supported advanced features:
(XEN) [    1.579572]  - APIC MMIO access virtualisation
(XEN) [    1.580595]  - APIC TPR shadow
(XEN) [    1.581331]  - Extended Page Tables (EPT)
(XEN) [    1.582266]  - Virtual-Processor Identifiers (VPID)
(XEN) [    1.583379]  - Virtual NMI
(XEN) [    1.584045]  - MSR direct-access bitmap
(XEN) [    1.584944]  - Unrestricted Guest
(XEN) [    1.585735]  - APIC Register Virtualization
(XEN) [    1.586707]  - Virtual Interrupt Delivery
(XEN) [    1.587640]  - Posted Interrupt Processing
(XEN) [    1.588593]  - VMCS shadowing
(XEN) [    1.589311]  - VM Functions
(XEN) [    1.589993]  - Virtualisation Exceptions
(XEN) [    1.590909]  - Page Modification Logging
(XEN) [    1.591826]  - TSC Scaling
(XEN) [    1.592489] HVM: ASIDs enabled
$ sudo rdmsr 0x485; sudo rdmsr 0x122
rdmsr: CPU 0 cannot read MSR 0x00000485
rdmsr: CPU 0 cannot read MSR 0x00000122
```

TSX and TAA: the CPU has `TSX_CTRL` and lacks `TAA_NO`, so it is TAA-affected, and Xen keeps TSX on (`TSX+`) with VERW flushing:

```
(XEN) [0000010217784c10]   Hardware features: IBPB IBRS STIBP SSBD L1D_FLUSH MD_CLEAR TSX_CTRL GDS_CTRL
(XEN) [00000102183f95e0]   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- TSX+, Other: IBPB-ctxt VERW BRANCH_HARDEN
```

This follows Xen's rule in `xen/arch/x86/spec_ctrl.c` (lines 2356 to 2384). Xen disables TSX by default on TAA-affected parts only while SMT is on or VERW isn't in use, and here `smt=off`:

```
    cpu_has_bug_taa =
        (cpu_has_rtm || cpu_has_tsx_ctrl) && cpu_has_mds_no && !cpu_has_taa_no;
    if ( opt_tsx == -1 && cpu_has_bug_taa && cpu_has_tsx_ctrl &&
         ((hw_smt_enabled && opt_smt) ||
          !boot_cpu_has(X86_FEATURE_SC_VERW_IDLE)) )
```

What guests get, from `sudo xen-cpuid -v` (CPUID 7.0 EBX and MSR_ARCH_CAPS, shortened): the host and both HVM policies have `rtm`, `hle` is only in the max policies, and the raw MSR_ARCH_CAPS has `tsx-ctrl` without `taa-no`.

```
Raw              [05] CPUID 0x00000007:0.ebx  ... hle ... rtm ...
Raw              [16] MSR_ARCH_CAPS.lo        rdcl-no eibrs skip-l1dfl mds-no tsx-ctrl misc-pkg-ctrl energy-filtering sbdr-ssdp-no psdp-no fb-clear rrsba gds-ctrl rfds-no
Host             [05] CPUID 0x00000007:0.ebx  ... hle ... rtm ...
HVM Hap Default  [05] CPUID 0x00000007:0.ebx  fsgsbase tsc-adjust bmi1 avx2 smep bmi2 erms invpcid rtm ...
HVM Hap Max      [05] CPUID 0x00000007:0.ebx  fsgsbase tsc-adjust bmi1 hle avx2 smep bmi2 erms invpcid rtm mpx ...
```

IOMMU: VT-d is on with interrupt remapping, queued invalidation and shared EPT tables (`Intel VT-d Interrupt Remapping enabled.`, `Intel VT-d Shared EPT tables enabled.`).

Serial console: Xen registered it (`*** Serial input to DOM0 (type 'CTRL-a' three times to switch input)`), dom0 reported the UART to Xen (`PCI add device 0000:8f:00.0`), and Xen printed no error about it. dom0's console is `hvc0` and dom0 has no 8250 port (`/proc/tty/driver/serial` doesn't exist). I can't read the serial port from inside the host, so whether Xen's output reaches the AWS console output is not verified here. The orchestrator's next console read will show it: the `Xen version 4.22.0` banner and the `SSH HOST KEY FINGERPRINTS` block of 11:30:14 should both be there.

Network, SSH, services and KSM:

```
enp125s0         UP             <mac> <BROADCAST,MULTICAST,UP,LOWER_UP>
default via <ip> dev enp125s0 proto dhcp src <ip> metric 100
$ systemctl is-active xenstored xenconsoled xen-init-dom0 xen-qemu-dom0-disk-backend
active
active
active
active
$ cat /sys/kernel/mm/ksm/run
0
$ systemctl --failed --no-legend      (no output)
```

`ena 0000:7d:00.0` probed at 7.2 s, and networkd had a DHCPv4 lease at 15.4 s, so the NIC works under Xen from the start. SSH works with the pinned keys.

## Step 4: XTF example tests under Xen (11:49)

XTF `453490df6f65` was built in `/opt/xtf` by the `xtf` step. xenconsoled runs with `--log=all --log-dir=/var/log/xen/console` (Qubes patch 1004), so the runner's logfile mode works as on the kit.

```
$ cd /opt/xtf && sudo ./xtf-runner --results-mode=logfile test-hvm64-example; echo "exit=$?"
Using logfile '/var/log/xen/console/guest-test-hvm64-example.log'
Executing 'xl create -F tests/example/test-hvm64-example.cfg'
[2026-12-21 11:49:44] --- Xen Test Framework ---
[2026-12-21 11:49:44] Environment: HVM 64bit (Long mode 4 levels)
[2026-12-21 11:49:44] Hello World
[2026-12-21 11:49:44] Test result: SUCCESS

Combined test results:
test-hvm64-example                       SUCCESS
exit=0
$ sudo ./xtf-runner --results-mode=logfile test-pv64-example; echo "exit=$?"
[2026-12-21 11:49:44] Environment: PV 64bit (Long mode 4 levels)
[2026-12-21 11:49:44] Test result: SUCCESS
test-pv64-example                        SUCCESS
exit=0
```

The guest logs are saved as `logs/guest-test-hvm64-example-<boot_id>.log` and `logs/guest-test-pv64-example-<boot_id>.log` on intlab, next to `hypervisor-<boot_id>.log` and `cloud-init-<boot_id>.log`.

## Step 4b: a second one-time Xen boot with a one-boot option (11:53 to 12:10)

This boot checked three things the first one couldn't: the one-boot option mechanism of the Xen entry (`xenbm_next_args`), that the host keys stay with cloud-init disabled, and how soon SSH answers without the cloud-init wait. I used `tsx=0` as the option, because its effect is visible in the Xen log and it is harmless.

```
$ /srv/qubes-lab/xenlab/bin/xenlab list | tail -1; echo "kit qemu: $(ps -eo args | grep -c '[p]rocess=xenlab-')"
running 0/8; MemAvailable 14 GB
kit qemu: 0
$ sudo grub-editenv /boot/grub/grubenv set xenbm_next_args=tsx=0 && sudo grub-reboot xenbm-release && sudo grub-editenv list
next_entry=xenbm-release
xenbm_next_args=tsx=0
$ date -u +%FT%TZ; (sleep 3; sudo systemctl reboot) &
2026-12-21T11:53:52Z
```

The wait loop on aws2 used the pinned keys with `StrictHostKeyChecking=yes` and reported `BOOTED after 860s at 2026-12-21T12:08:16Z: ca01c48c-e690-434f-8921-53353de3e869 xen`. So the host keys stayed the same.

```
$ journalctl --list-boots | tail -2
 -1 b8706a1497f743c4b238a32e73571f10 Mon 2026-12-21 11:26:08 UTC Mon 2026-12-21 11:54:02 UTC
  0 ca01c48ce690434f892153353de3e869 Mon 2026-12-21 12:08:02 UTC Mon 2026-12-21 12:08:58 UTC
$ uptime -s
2026-12-21 12:07:49
$ sudo xl info | grep xen_commandline
xen_commandline        : placeholder console=com1 com1=115200,8n1,0xe9c00000,0,8f:00.0 console_timestamps=boot loglvl=all guest_loglvl=all dom0_mem=16384M,max:16384M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096 tsx=0
$ sudo xl dmesg | grep 'Xen settings'
(XEN) [00000106c916ae24]   Xen settings: BTI-Thunk: JMP, BHB-Seq: SHORT, SPEC_CTRL: IBRS+ STIBP+ SSBD- TSX-, Other: IBPB-ctxt VERW BRANCH_HARDEN
$ sudo grub-editenv list
next_entry=
xenbm_next_args=
$ cloud-init status
status: disabled
$ ls -la --time-style=full-iso /etc/ssh/ssh_host_ed25519_key.pub
-rw-r--r-- 1 root root 101 2026-12-21 11:30:13.146366817 +0000 /etc/ssh/ssh_host_ed25519_key.pub
$ systemctl show ssh.socket ssh.service -p Id -p ActiveEnterTimestamp
Id=ssh.socket
ActiveEnterTimestamp=Mon 2026-12-21 12:08:04 UTC
Id=ssh.service
ActiveEnterTimestamp=Mon 2026-12-21 12:08:12 UTC
$ systemd-analyze | head -1
Startup finished in 11.173s (kernel) + 5.217s (userspace) = 16.391s
```

So the option reached Xen's command line, Xen turned TSX off for that boot (`TSX-`, against `TSX+` in the first boot), and the entry cleared the option, so the next Xen boot gets the plain line again. The reboot took 13 min 47 s from the last entry of the old boot to the kernel start, and sshd listened 15 s later. The CPUID policies still list `rtm` in the host and HVM default policies with `tsx=0`, as in the first boot. Xen's documentation says that with TSX disabled, "transactions unconditionally abort".

The XTF example tests passed again (`test-hvm64-example SUCCESS`, `test-pv64-example SUCCESS`, both exit 0), and no systemd unit failed. The report is `logs/check-20261221T120858Z-ca01c48c-e690-434f-8921-53353de3e869.log`.

Stock copies of both hypervisors for lanes that test a patch, made under this boot:

```
$ mkdir -p stock && sudo cp /boot/xen-4.22.0.gz /boot/xen-4.22.0~debug.gz /boot/xen-4.22.0.config /boot/xen-4.22.0~debug.config stock/ && sha256sum stock/*.gz
857de622811bce86d4824dabc616f3027cb2c16e714a23d9105af16ea4502032  /srv/qubes-lab/xenbm/stock/xen-4.22.0.gz
7ed7f5bb588419e78280a355cdebbd43bd7a3a51b515e7e6b4292c52a8515a53  /srv/qubes-lab/xenbm/stock/xen-4.22.0~debug.gz
```

The logs of both Xen boots, the build logs and an excerpt of the cloud-init log are in `logs/` of this record folder, with IP addresses, the host name, the instance id and MAC addresses masked (the IMDS token appears only as `REDACTED`).

## Step 5: back to plain Ubuntu (12:11 to 12:26)

A normal reboot from the second Xen boot:

```
$ /srv/qubes-lab/xenlab/bin/xenlab list | tail -1; echo "kit qemu: $(ps -eo args | grep -c '[p]rocess=xenlab-')"
running 0/8; MemAvailable 14 GB
kit qemu: 0
$ sudo grub-editenv list
next_entry=
xenbm_next_args=
$ date -u +%FT%TZ; (sleep 3; sudo systemctl reboot) &
2026-12-21T12:11:33Z
```

The wait loop (pinned keys, `StrictHostKeyChecking=yes`) reported `BOOTED after 826s at 2026-12-21T12:25:21Z: e6dbaa81-8842-416d-a864-4c5f98251cb3 no-hypervisor`. So SSH returned with the same host keys.

```
$ ls /sys/hypervisor/type
ls: cannot access '/sys/hypervisor/type': No such file or directory
$ uname -r; cat /proc/cmdline
7.0.0-1021-aws
BOOT_IMAGE=/vmlinuz-7.0.0-1021-aws root=PARTUUID=53101aaa-cdeb-4910-80e9-919fa6e502f6 ro console=tty1 console=ttyS0 nvme_core.io_timeout=4294967295 quiet panic=-1
$ uptime -s; journalctl --list-boots | tail -2
2026-12-21 12:25:01
 -1 ca01c48ce690434f892153353de3e869 Mon 2026-12-21 12:08:02 UTC Mon 2026-12-21 12:11:44 UTC
  0 e6dbaa818842416da8644c5f98251cb3 Mon 2026-12-21 12:25:04 UTC Mon 2026-12-21 12:25:54 UTC
$ sudo grub-editenv list
next_entry=
xenbm_next_args=
$ cloud-init status
status: disabled
$ ls -la --time-style=full-iso /etc/ssh/ssh_host_ed25519_key.pub
-rw-r--r-- 1 root root 101 2026-12-21 11:30:13.146366817 +0000 /etc/ssh/ssh_host_ed25519_key.pub
$ systemctl is-active xenstored xenconsoled
inactive
inactive
$ systemctl --failed --no-legend      (no output)
$ ip -br -4 addr show enp125s0
enp125s0         UP             <ip>/24 metric 100
$ cat /sys/kernel/mm/ksm/run; cat /proc/sys/kernel/printk
0
4	4	1	7
$ sudo dmesg --level=emerg,alert,crit,err | wc -c
211
```

The plain boot is the default `Ubuntu` entry on its initrd-less path, now with `quiet`. The Xen services are skipped by their `ConditionPathExists=/proc/xen/capabilities`. With `quiet` the kernel writes only messages of level `err` and above to the console, which were 211 bytes in this boot (three lines), against about 190 KB before. The reboot took 13 min 17 s from the last entry of the Xen boot to the kernel start, and `ssh.socket` listened 4 s later. The report is `logs/check-20261221T122555Z-e6dbaa81-8842-416d-a864-4c5f98251cb3.log`.

## Step 6: the README for lanes

`/srv/qubes-lab/xenbm/README.md` on intlab, with a copy in this folder. It covers the one-time Xen boot and the wait for SSH, how to check that you are under Xen, XTF HVM and PV runs, the Xen and dom0 command lines with the reason for each option, the one-boot option (`xenbm_next_args`) and permanent changes, the crash procedure with `CONSOLE-REQUEST`, testing a patched hypervisor and putting the stock one back, the host key fingerprints, how the host differs from a Qubes OS machine, and a `LOCK` convention for lanes that share the host. I ran its commands in this lane, with these limits:

- The wait loop ran once with a stale boot_id and exited after 1 s, so its 25-minute branch didn't run.
- The incremental debug rebuild ran as written (`make exit=0`, 5.7 s, GCC 14.2.0). It only relinked `build/debug/xen.gz`, and `/boot/xen-4.22.0~debug.gz` kept its stock hash `7ed7f5bb...`.
- `make-new-test.sh` ran with its answers on stdin for a throwaway test, which built for hvm64 and pv64. I removed it afterwards and restored `docs/all-tests.dox`, and `git status` in `/opt/xtf` is clean.
- I didn't run a real patch with `patch` and `patch -R`, the stock restore, the tool rebuild or the `LOCK` file.

## State at the end

intlab runs plain Ubuntu (boot `e6dbaa81-8842-416d-a864-4c5f98251cb3`). The GRUB default is still entry 0 (`Ubuntu`), and the Xen entries `xenbm-release` and `xenbm-debug` are ready for one-time boots. cloud-init is disabled. No kit VM runs, and there is no `LOCK` file.
