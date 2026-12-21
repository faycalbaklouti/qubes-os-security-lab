# xenlab: throwaway Xen test VMs on the lab host

`xenlab` boots a VM on the lab host `aws` that runs Xen from the Qubes-patched source trees with a Debian 13 dom0, ready for XTF tests. A start takes about 20 seconds until ssh answers (19 to 36 seconds in the checks). When you are done, `xenlab stop` throws the VM's disk away.

There are two images. `xen44` is Xen 4.22.0 with the qubes-vmm-xen `main` patches (tree r44, for Qubes OS 4.4). `xen43` is Xen 4.19.6 with the `release4.3` patches at rel 9 (tree r43, for Qubes OS 4.3). Each image has a release hypervisor, booted by default, and a debug hypervisor with assertions on, which you pick per start.

## Quick start

```
ssh aws
xenlab start XL-007-a xen44 debug          # prints the ssh port when the VM answers
xenlab xtf XL-007-a test-pv64-example
xenlab copy XL-007-a ./mytest /opt/xtf/tests/mytest
xenlab ssh XL-007-a make -C /opt/xtf -j4    # builds your test next to the upstream ones
xenlab xtf XL-007-a test-hvm64-mytest
xenlab dmesg XL-007-a                       # xl dmesg, then the end of the serial log
xenlab stop XL-007-a                        # stops the VM and deletes its disk
```

Names are shared by every lane on the host, so start yours with your lane id. `xenlab list` shows all of them.

## Commands

| Command | What it does |
|---|---|
| `xenlab start NAME xen44\|xen43 [release\|debug]` | Creates `run/NAME/disk.qcow2` backed by the image, boots it, waits until ssh answers and prints the ssh port on stdout. `release` is the default. |
| `xenlab ssh NAME [CMD...]` | Runs CMD as root in dom0, or opens a shell when there is no CMD. |
| `xenlab copy NAME LOCAL REMOTE` | Copies a file or directory from the lab host into the VM (`scp -r`). |
| `xenlab xtf NAME TEST [ARGS...]` | Runs `/opt/xtf/xtf-runner --results-mode=logfile TEST ARGS` in dom0. The exit code is the runner's. |
| `xenlab dmesg NAME` | Prints `xl dmesg` over ssh, then the last 40 lines of `run/NAME/serial.log`. |
| `xenlab reboot NAME [release\|debug]` | Reboots dom0 and waits until ssh answers from the new boot. Without a build it boots the build chosen at start again; `release` or `debug` boots that build for this one boot only. The disk is kept. |
| `xenlab stop NAME` | Stops QEMU and deletes the VM's disk. The serial logs stay in `run/NAME/`. |
| `xenlab list` | Lists every VM with its image, build, state, port and start time, and the host's free memory. |

`start` refuses a name that is already running, a ninth VM while eight kit VMs run, and any start while `MemAvailable` on the host is under 12 GB. Two environment variables change a start. `XEN_ARGS` appends options to the Xen command line, for example `XEN_ARGS='dom0_max_vcpus=2' xenlab start ...`. It must not contain a quote or a newline. Options for features the Qubes config leaves out have no effect: `hvm_fep` needs a hypervisor rebuilt with `CONFIG_HVM_FEP=y` (see below). `BOOT_TIMEOUT` is how many seconds `start` and `reboot` wait for ssh (600 by default). If ssh doesn't answer in time, `start` prints the end of the serial log and leaves the VM running so you can look at it.

`xtf` uses XTF's logfile mode because the default console mode sometimes loses a race against fast PV tests. In console mode the runner starts `xl console` and unpauses the guest at once, and a short PV test can probably finish and be destroyed before `xenconsole` finds its tty. In the checks, 5 of 84 cold-cache runs of `test-pv64-example` in console mode failed with `xenconsole: Could not read tty from store`, on both images. Logfile mode passed all 84 of its runs. In the two failures traced to the guest log, the guest had printed `SUCCESS`, so only the console attach failed. Logfile mode reads the per-guest log that `xenconsoled` writes to `/var/log/xen/console/`, which Qubes patch 1004 turns on. Pass `--results-mode=console` after the test name if you need the old mode.

`xenlab ssh NAME CMD` passes stdin to CMD, as plain `ssh` does. In a script that you feed through stdin, for example `ssh aws bash -s <<EOF`, give every `xenlab ssh` a `< /dev/null`, or the first one swallows the rest of the script. The other commands leave stdin alone.

`dmesg` still prints the serial log when ssh is gone. Xen boots with `noreboot`, so a hypervisor or dom0 crash leaves the VM halted with the panic at the end of `serial.log`. In the check after a forced dom0 crash, `xenlab dmesg` gave up on ssh after 5 seconds and printed the serial log, which ended in `Hardware Dom0 crashed: 'noreboot' set - not rebooting.` Read it, then `xenlab stop` the VM.

## What the images contain

| | xen44 | xen43 |
|---|---|---|
| Xen source | `RELEASE-4.22.0` (`d45d5687f1`) plus qubes-vmm-xen `main` `9b0525df4bcc` (4.22.0-1), 64 patches | `RELEASE-4.19.6` (`54ee7c511a`) plus qubes-vmm-xen `release4.3` `60777e871b5a` (4.19.6-9), 84 patches |
| Copied from | `/srv/lanes/xenwave/trees/r44` (files digest `8219423adab3...`) | `/srv/lanes/xenwave/trees/r43` (files digest `4c270db6f78b...`) |
| Release hypervisor | `/boot/xen-4.22.0.gz`, built from the Qubes package config `xen/.config` (sha256 `ed824d2386...`) | `/boot/xen-4.19.6.gz`, same config file |
| Debug hypervisor | `/boot/xen-4.22.0~debug.gz` | `/boot/xen-4.19.6~debug.gz` |
| Symbols | `/usr/lib/debug/xen-syms-4.22.0` and `~debug`, with `.map` files | `/usr/lib/debug/xen-syms-4.19.6` and `~debug`, with `.map` files |
| Toolstack | xl and libxl from the same tree | xl and libxl from the same tree |
| HVM device model | qemu-xen `qemu-xen-4.22.0` (`0edeb44c093b`, QEMU 9.1.0) in dom0 | qemu-xen `qemu-xen-4.19.1` (`bdf719c4c535`, QEMU 8.0.5) in dom0 |
| `xl info` | `xen_version 4.22.0`, `xen_scheduler credit2`, `virt_caps pv hvm hap gnttab-v1`, 4 CPUs, 8191 MB | `xen_version 4.19.6`, `xen_scheduler credit2`, `virt_caps pv hvm hap gnttab-v1`, 4 CPUs, 8191 MB |

Both images share the rest:

| | |
|---|---|
| dom0 OS | Debian 13.8 from `debian-13-generic-amd64.qcow2` (cloud.debian.org, trixie/latest, SHA512 checked on 21 Dec 2026), cloud-init disabled |
| dom0 kernel | `6.12.122+deb13-amd64` (`linux-image-amd64 6.12.122-1`), as PV dom0 |
| Compiler | `gcc (Debian 14.2.0-19) 14.2.0`, glibc 2.41-12+deb13u6 |
| Firmware | SeaBIOS 1.16.3-2 (Debian, `/usr/share/seabios/bios-256k.bin`), GRUB 2.12-9+deb13u4 |
| Other packages | systemd 257.13-1~deb13u1, OpenSSH 10.0p1-7+deb13u4, Python 3.13.5-1, build-essential, gdb, strace, socat |
| XTF | upstream `master` `453490df6f65` (2 Oct 2025), built in place in `/opt/xtf` |
| Services | `xenstored` (C), `xenconsoled`, `xen-init-dom0`, `xen-qemu-dom0-disk-backend`; `xl.conf` has `autoballoon="off"`; the apt, man-db, e2scrub and fstrim timers are off |
| Disk | 32 GB, about 4 GB used |

Xen and its tools are installed with `make install-tools` and the copied hypervisors, not as packages, so `dpkg -l` doesn't list them. `xl info`, `xl dmesg` and the files in `/boot` identify them.

The release hypervisor uses the Qubes package config. On the first build `olddefconfig` fills in what the newer Xen asks for, as the package build does. For xen43 the result differs from `/boot/xen-4.19.6.config` of the installed `xen-hypervisor-4.19.6-7.fc41` on the Qubes OS 4.3.2 host perf3bm in one line, `CONFIG_GCC_VERSION=140200` instead of `140301`. No installed Qubes 4.4 config exists to compare xen44 with. The debug hypervisor follows the Qubes spec's own debug recipe: the release config plus `CONFIG_DEBUG=y`, `CONFIG_FRAME_POINTER=y` and `CONFIG_TRACEBUFFER=y`, then `olddefconfig`. Those three lines are its only difference from release, so options like `VERBOSE_DEBUG` and `HVM_FEP` stay off as in the Qubes config. The boot banner says which one runs: `xl dmesg | grep "Xen version"` ends in `debug=n` or `debug=y`.

The tools are configured as in the Qubes spec (`--enable-systemd`, `--disable-pygrub`, `--disable-pvshim`, `--disable-ipxe`, `--disable-rombios`, the system SeaBIOS, the same backend module list), plus `--disable-stubdom --disable-docs --disable-ocamltools --disable-golang --disable-xsmpolicy`. The Qubes package uses the system QEMU, while the kit builds qemu-xen at the tag each tree's `Config.mk` pins.

The default Xen command line is the Qubes default (`ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`) with a serial console, a fixed 2 GB dom0, full logging and `noreboot`:

```
console=com1 com1=115200,8n1 console_timestamps=boot loglvl=all guest_loglvl=all noreboot
dom0_mem=2048M,max:2048M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
```

dom0 boots with `ro console=hvc0 earlyprintk=xen`. Xen owns the VM's first serial port (ttyS0 of the VM), and dom0's console goes through Xen to the same port, so GRUB, Xen and Linux all end up in `run/NAME/serial.log`.

## How the kit differs from a Qubes OS machine

Say which of these matter when you report a result from the kit.

- Xen runs nested. The lab host is itself a KVM guest on AWS, a kit VM is a KVM guest on the lab host, and an HVM test guest is one level further down. Xen sees only the CPU features that KVM exposes. They include VMX with EPT, VPID, unrestricted guest, APIC register virtualization, virtual interrupt delivery, posted interrupts, VMCS shadowing, VM functions, PML and TSC scaling. The microcode revision is `0x01000434`, and the platform timer is HPET.
- There is no IOMMU (`I/O virtualisation disabled`), so nothing about passthrough, interrupt remapping or device assignment can be tested.
- dom0 is Debian with Debian's kernel and the xl toolstack, not Qubes dom0 with libvirt and qubesd. The HVM device model runs in dom0, while Qubes runs it in a stub domain.
- The kit builds with GCC 14.2.0 from Debian, and Qubes builds with GCC 14.3.1 from Fedora.
- dom0 has a fixed 2 GB, and the Xen console is on the serial port.
- Timing numbers carry the noise of nested virtualization and of other lanes on the same host.

## Limits

- At most 8 kit VMs at once, each with 8 GB of RAM and 4 vCPUs (`-cpu host,+invtsc`, q35). A start needs 12 GB of `MemAvailable` on the host, and the VM's RAM is preallocated at start, so the next start's check already counts it.
- The lab host's KSM is off (`/sys/kernel/mm/ksm/run` is 0), and every kit VM runs with `mem-merge=off`, so kit results are KSM-free even if someone turns KSM on later.
- ssh is forwarded only from `127.0.0.1` of the lab host, on ports 22400 to 22499, as root with the key in `keys/xenlab_ed25519`.
- `stop` deletes the VM's disk, so copy results out first (`xenlab ssh NAME cat FILE > FILE` works for single files).
- A VM's disk is an overlay that grows with what the VM writes. Building one custom XTF test added 7 MB. The lab host's root file system had about 50 GB free on 21 Dec, so stop VMs you no longer need.
- dom0 has no bridge for guest networking. Set one up in your VM if a test needs a guest NIC.
- The apt lists are removed from the images. Run `apt-get update` before you install anything.
- XTF tests that need a shadow-paging or 32-bit PV guest don't run, because the Qubes config turns both off (`xl info virt_caps` has no `shadow`, and there is no `xen-3.0-x86_32p` PV capability).

## Testing a patched hypervisor or toolstack

Every image carries its source tree with the build output, so only what you change gets rebuilt. In the check for this README, rebuilding and installing the debug hypervisor after touching one file took 8 seconds, and `xenlab reboot` into it took 27 seconds:

```
xenlab copy NAME fix.patch /root/fix.patch
xenlab ssh NAME 'cd /usr/src/xen-4.22.0 && patch -p1 < /root/fix.patch &&
    make -C xen O=/usr/src/xen-build/debug -j4 &&
    cp /usr/src/xen-build/debug/xen.gz "/boot/xen-4.22.0~debug.gz"'
xenlab reboot NAME debug
```

Don't reboot with `xenlab ssh NAME systemctl reboot` followed by a wait for ssh: right after the reboot command the old boot still answers ssh for a moment, so such a wait can return before the reboot. `xenlab reboot` waits for a new `boot_id`. Use `/usr/src/xen-4.19.6` on xen43, and `xen-build/release` with `/boot/xen-<ver>.gz` for the release build. The Qubes config is kept in `/usr/src/xenlab/qubes-xen.config`, because out-of-tree builds need a source tree without `xen/.config`. `/usr/src/xenlab/` also has the config diffs and the full build log (`provision.log`). For a patched tool, rebuild and install only its directory, for example `make -C /usr/src/xen-4.22.0/tools/xl -j4 install`, then reboot the VM if the tool is a daemon such as `xenstored`.

A reboot keeps the build chosen at start. `xenlab reboot NAME debug` (or `release`) switches for one boot without losing the disk. It runs `grub-reboot xen-debug` (or `xen-release`) in dom0 before the reboot.

## Serial console

`run/NAME/serial.sock` is the VM's first serial port. Connect with

```
socat -,raw,echo=0,escape=0x1d UNIX-CONNECT:/srv/qubes-lab/xenlab/run/NAME/serial.sock
```

Root logs in there without a password. Press Ctrl-A three times to switch input between dom0 and Xen (Xen's debug keys), and Ctrl-] to leave socat. `xl debug-keys` in dom0 does the same without the serial port.

## Files

Everything lives under `/srv/qubes-lab/xenlab/` and belongs to `ubuntu`. `/usr/local/bin/xenlab` links to `bin/xenlab`, and the script runs itself as `ubuntu` when root calls it.

| Path | What it is |
|---|---|
| `bin/xenlab` | The script |
| `images/xen44.qcow2`, `images/xen43.qcow2` | The read-only base images |
| `run/NAME/` | One VM: `disk.qcow2` (its overlay), `cfg.img` and `xenlab.cfg` (the GRUB choice and `XEN_ARGS`), `info`, `port`, `serial.log` (older ones as `serial-<UTC>.log`), `serial.sock`, `qmp.sock`, `qemu.pid` |
| `keys/` | The ssh key for root in the VMs |
| `build/` | `mkimage.sh`, `provision.sh`, `08_xenlab` (the GRUB entries) and the builder logs |
| `src/` | The tree copies `r44` and `r43`, the qemu-xen clones and XTF |

The GRUB choice works like this. `start` writes a tiny FAT disk labelled `XENLABCFG` whose `xenlab.cfg` sets `xenlab_default` (`xen-release` or `xen-debug`) and `xenlab_xen_args`. The image's GRUB config reads it before the menu, and a `grub-reboot` choice still wins for one boot.

## Rebuilding the images

`build/` and `src/` hold everything a rebuild needs. To set them up from nothing (copy `bin/` and `build/` from the lane folder first), run:

```
K=/srv/qubes-lab/xenlab
mkdir -p $K/images $K/src $K/run $K/keys
cd $K/images
curl -sL -O https://cloud.debian.org/images/cloud/trixie/latest/debian-13-generic-amd64.qcow2
curl -sL -O https://cloud.debian.org/images/cloud/trixie/latest/SHA512SUMS
grep ' debian-13-generic-amd64.qcow2$' SHA512SUMS | sha512sum -c -
ssh-keygen -q -t ed25519 -N '' -C xenlab-kit -f $K/keys/xenlab_ed25519
cp -a /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/trees/r44 \
      /srv/qubes-lab/runs/completion-20261212/XEN-WAVE-SETUP-20261219/trees/r43 $K/src/
cd $K/src
git clone -q --depth 1 --branch qemu-xen-4.22.0 https://xenbits.xen.org/git-http/qemu-xen.git qemu-xen-4.22.0
git clone -q --depth 1 --branch qemu-xen-4.19.1 https://xenbits.xen.org/git-http/qemu-xen.git qemu-xen-4.19.1
git clone -q https://xenbits.xen.org/git-http/xtf.git xtf && git -C xtf checkout -q 453490df6f65
```

The public key goes into the images, so a new key needs new images. The builder VMs use 12 vCPUs and 16 GB each, so run `sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 32` before building both. Then, for each image:

```
cd /srv/qubes-lab/xenlab/build
./mkimage.sh xen44 boot        # copies the Debian image, boots it with a cloud-init seed
./mkimage.sh xen44 push        # copies the tree, qemu-xen, XTF and the build files in
./mkimage.sh xen44 provision   # packages, tools, xen, xtf, system; log: /root/provision.log in the VM
./mkimage.sh xen44 reboot      # boots Xen release for a check before finalizing
./mkimage.sh xen44 finalize    # cleans up and writes images/xen44.qcow2
```

On 21 Dec the steps took about 5 minutes per image when run back to back. Provisioning xen44 (packages, tools, both hypervisors and XTF) took under 3 minutes of that. Stop every kit VM that uses an image before you replace it, because running overlays point at the old file.
