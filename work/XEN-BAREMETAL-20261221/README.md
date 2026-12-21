# xenbm: Xen 4.22 on the bare metal of intlab

This host can boot Xen 4.22.0 with the Qubes patches directly on its hardware, with its own Ubuntu 24.04 as dom0. The patches are those of the qubes-vmm-xen main branch, as in the kit's xen44 image. It is an AWS c5.metal: an Intel Xeon Platinum 8275CL (Cascade Lake) with 96 threads and 188 GB of RAM. Use it for tests that need the real CPU, such as VMX capabilities that KVM hides from a nested Xen, or the real TSX and TAA behaviour. Everything else belongs on the kit VMs (`/srv/qubes-lab/xenlab/README.md`), which start faster and can't take a host down.

Plain Ubuntu is the default boot. You pick Xen for one boot at a time, so a crash or a reset always comes back in plain Ubuntu.

## Quick start

From aws2:

```
ssh intlab
/srv/qubes-lab/xenlab/bin/xenlab list          # no kit VM may run when you reboot
cat /proc/sys/kernel/random/boot_id            # note it, to recognise the next boot
sudo grub-reboot xenbm-release && sudo reboot  # Xen for the next boot only
```

About 15 minutes later:

```
ssh intlab cat /sys/hypervisor/type            # xen
ssh intlab 'cd /opt/xtf && sudo ./xtf-runner --results-mode=logfile test-hvm64-example'
ssh intlab sudo reboot                         # back to plain Ubuntu
```

## One lane at a time

intlab has one hypervisor for everybody, and each reboot takes about a quarter of an hour. Before you boot Xen, reboot, or run a test that could crash Xen, write your lane id and the UTC time into `/srv/qubes-lab/xenbm/LOCK`. If the file exists and names another lane, wait. Remove it when the host is back in plain Ubuntu. Stop only kit VMs that you started. They can't run under Xen anyway, because dom0 has no KVM.

## Booting Xen for one boot

There are two GRUB entries, after the plain Ubuntu ones:

| GRUB id | Hypervisor |
|---|---|
| `xenbm-release` | `/boot/xen-4.22.0.gz`, built from the Qubes package config, as the kit's xen44 release build |
| `xenbm-debug` | `/boot/xen-4.22.0~debug.gz`, the same config plus `CONFIG_DEBUG`, `CONFIG_FRAME_POINTER` and `CONFIG_TRACEBUFFER` |

Both boot the newest installed Ubuntu kernel as a PV dom0 with its own initrd. `sudo grub-reboot <id> && sudo reboot` picks one for the next boot only. Never make a Xen entry the default boot, for example through `GRUB_DEFAULT`, because then a crash would boot Xen again.

A reboot of this machine takes about 14 minutes until the kernel starts, and sshd answers about 15 seconds after that. Right after the reboot command the old boot may still answer ssh for a moment, so wait for a new boot_id and give up after 25 minutes. Run the wait from a monitor, for example:

```
old=$(ssh intlab cat /proc/sys/kernel/random/boot_id)
ssh intlab 'sudo grub-reboot xenbm-release && sudo systemctl reboot'
t0=$SECONDS
until new=$(ssh -o ConnectTimeout=10 intlab cat /proc/sys/kernel/random/boot_id) && [ "$new" != "$old" ]; do
	[ $((SECONDS - t0)) -lt 1500 ] || { echo "no SSH after 25 minutes"; break; }
	sleep 20
done
```

Don't send ssh's errors to `/dev/null` in such a loop. A changed host key looks like a dead host otherwise (see "Access and host keys").

## Checking that you are under Xen

`/sys/hypervisor/type` reads `xen` under Xen and doesn't exist under plain Ubuntu. For the details:

```
sudo xl info | grep -E '^(xen_version|virt_caps|xen_commandline)'
/srv/qubes-lab/xenbm/bin/xen-check.sh
```

`xen-check.sh` works in both kinds of boot and saves its report as `logs/check-<UTC time>-<boot_id>.log`. The report has the boot and kernel, `xl info`, the VMX, mitigation, TSX and IOMMU lines of the Xen log, the CPUID policies, the Xen services, the network and KSM. The script also saves the whole Xen log and the dom0 kernel log of the boot in `logs/`.

What the first boot reported on 21 Dec 2026:

| | |
|---|---|
| `xen_version` | `4.22.0`, release build (`debug=n`), scheduler `credit2` |
| `virt_caps` | `pv hvm hvm_directio pv_directio hap iommu_hap_pt_share vmtrace gnttab-v1` |
| CPUs | 48 (`smt=off` parks the second thread of each of the 48 cores), 2 NUMA nodes, microcode `0x05003901` |
| dom0 | 16384 MB, 48 vCPUs |
| VMX | EPT, VPID, unrestricted guest, APIC register virtualization, virtual interrupt delivery, posted interrupts, VMCS shadowing, VM functions, virtualisation exceptions, PML, TSC scaling |
| IA32_VMX_MISC | `0x7004c1e7` read under plain Ubuntu, so bit 30 is set. Xen doesn't print this MSR, and dom0 can't read VMX MSRs under Xen (`rdmsr: CPU 0 cannot read MSR 0x00000485`) |
| TSX and TAA | MSR_ARCH_CAPS has `TSX_CTRL` but no `TAA_NO`, so the part is TAA-affected. Xen keeps TSX on (`TSX+` in the `Xen settings:` line) and flushes with VERW, because `smt=off`. HVM guests get `rtm` by default, `hle` only in the max policy |
| IOMMU | VT-d with interrupt remapping, queued invalidation and shared EPT tables |
| KSM | off (`/sys/kernel/mm/ksm/run` is 0) |

dom0 can't read MSRs under Xen. To read IA32_VMX_MISC or MSR_TSX_CTRL, boot plain Ubuntu and run `sudo modprobe msr; sudo rdmsr -a 0x485` (0x122 for MSR_TSX_CTRL).

## Running XTF tests

XTF (`453490df6f65`, the kit's checkout) is built in `/opt/xtf`:

```
cd /opt/xtf
sudo ./xtf-runner --results-mode=logfile test-hvm64-example
sudo ./xtf-runner --results-mode=logfile test-pv64-example
```

Both end like this:

```
Combined test results:
test-hvm64-example                       SUCCESS
```

The runner's exit code is its result. Logfile mode reads the guest log that xenconsoled writes to `/var/log/xen/console/guest-<test>.log`. The kit README explains why console mode can lose fast PV tests.

For your own test, `./make-new-test.sh <name>` makes a skeleton in `/opt/xtf/tests/<name>/`. It asks for a category, the environments and extra xl.cfg lines. Without a terminal, give the answers on stdin, as in `printf '\nhvm64 pv64\n\n' | ./make-new-test.sh <name>`. The script also adds a line to `docs/all-tests.dox`, so undo that with `git -C /opt/xtf checkout -- docs/all-tests.dox` when you remove your test. Build it with `make -C /opt/xtf -j"$(nproc)"`. Run it like the examples, as `test-hvm64-<name>` or `test-pv64-<name>`. HVM tests use qemu-xen 9.1.0 in dom0 as their device model. As on the kit, the Qubes config leaves out shadow paging and 32-bit PV guests, so tests that need them don't run.

## The Xen command line

```
console=com1 com1=115200,8n1,0xe9c00000,0,8f:00.0 console_timestamps=boot loglvl=all guest_loglvl=all
dom0_mem=16384M,max:16384M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096
```

| Options | Why |
|---|---|
| `console=com1 com1=115200,8n1,0xe9c00000,0,8f:00.0` | The serial console of a c5.metal is not a legacy COM1 at port 0x3f8. ACPI SPCR and Linux put it on Amazon's PCI UART at 8f:00.0, with byte-wide registers at MMIO address 0xe9c00000. Xen drives it by polling (IRQ 0) and keeps dom0 from writing its config space. |
| `console_timestamps=boot loglvl=all guest_loglvl=all` | Full logging with timestamps, as on the kit. |
| `dom0_mem=16384M,max:16384M` | A fixed 16 GB for dom0. The Ubuntu kernel has no balloon driver, so `xl.conf` has `autoballoon="off"`. |
| `ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096` | The Qubes defaults. |

Unlike the kit, Xen runs without `noreboot`, so a crash resets the host (see below). dom0 boots with `ro console=hvc0 earlyprintk=xen nvme_core.io_timeout=4294967295 8250.nr_uarts=0 panic=-1`. `8250.nr_uarts=0` keeps dom0's serial driver off the UART that Xen drives. `panic=-1` makes a dom0 panic hand over to Xen at once, which then resets the host as described below.

To add Xen options for one boot only, put them in the GRUB environment before the reboot:

```
sudo grub-editenv /boot/grub/grubenv set 'xenbm_next_args=tsx=0'
sudo grub-reboot xenbm-release && sudo reboot
```

The Xen entry appends `xenbm_next_args` to the command line and clears it during that boot, so the boot after it uses the plain line again. `sudo xl info | grep xen_commandline` shows what the running Xen got. In the check on 21 Dec, `tsx=0` given this way appeared at the end of `xen_commandline`. Xen reported `TSX-` instead of `TSX+` for that boot, and the option was empty again afterwards.

To change the line for every Xen boot, edit `XEN_ARGS` for Xen or `LINUX_ARGS` for dom0 in the recipe's GRUB script, then install it:

```
sudo install -m 0755 /srv/qubes-lab/xenbm/grub/42_xenbm /etc/grub.d/42_xenbm && sudo update-grub
```

## When Xen or dom0 crashes

Xen resets the machine 5 seconds after a hypervisor panic or a dom0 crash. Its last message is then `Reboot in five seconds...` or `rebooting machine in 5 seconds.`. The one-time GRUB choice is used up by then, so the host comes back in plain Ubuntu, about a quarter of an hour later.

The crash log exists only on the serial console, and lanes can't read it. `xl dmesg` died with the crashed boot. xenconsoled's copy of the Xen log, `/var/log/xen/console/hypervisor.log`, may hold the messages up to shortly before the crash, but not the panic itself. Copy it before the next Xen boot overwrites it.

So, if your test crashed Xen:

1. Note the UTC time of the crash.
2. Write STATUS `blocked: CONSOLE-REQUEST <UTC time of the crash>` and stop.
3. The orchestrator saves the console log into your lane's `logs/` and resumes you.

If ssh doesn't answer from a new boot within 25 minutes of any reboot, write STATUS `blocked: no SSH after the Xen boot at <UTC time>` and stop. The orchestrator reads the console and resets the host.

The console output that the AWS API returns is a window of the latest output. A crash dump stays at its end, but a lot of guest output just before the crash pushes earlier lines out. Plain Ubuntu boots with `quiet` (set in `/etc/default/grub.d/90-xenbm.cfg`), so its kernel writes only error messages to the console after the reset. On 21 Dec that was 211 bytes, against about 190 KB without `quiet`. The symbols for a call trace are in `/usr/lib/debug/`, one `xen-syms` file and one map per build.

## Testing a patched hypervisor

The source tree for patches is `src/xen-4.22.0`, a copy of r44 from the kit. The build directories keep their output, so make rebuilds only what you change. Stock copies of both hypervisors are in `stock/`. Build with GCC 14 from the toolchain directory of the recipe:

```
cd /srv/qubes-lab/xenbm
export PATH=/srv/qubes-lab/xenbm/toolchain/bin:$PATH
patch -d src/xen-4.22.0 -p1 < /path/to/fix.patch
make -C src/xen-4.22.0/xen O=/srv/qubes-lab/xenbm/build/debug -j"$(nproc)"
sudo install -m 0644 build/debug/xen.gz '/boot/xen-4.22.0~debug.gz'
sudo grub-reboot xenbm-debug && sudo reboot
```

Use `build/release` and `/boot/xen-4.22.0.gz` for the release build. When you are done, reverse your patch (`patch -R -d src/xen-4.22.0 -p1 < /path/to/fix.patch`) and put the stock hypervisor back with `sudo install -m 0644 stock/xen-4.22.0~debug.gz /boot/`. A patched tool rebuilds the same way in its own directory, for example `make -C src/xen-4.22.0/tools/xl -j"$(nproc)" && sudo make -C src/xen-4.22.0/tools/xl install`.

## Access and host keys

`ssh intlab` from aws2 logs in as `ubuntu`, who has passwordless sudo. The SSH host keys changed once, at 11:30 UTC on 21 Dec 2026. During the first Xen boot, cloud-init didn't recognise the EC2 platform under Xen, took the boot for a new instance and generated new keys. cloud-init is now disabled on intlab (`/etc/cloud/cloud-init.disabled`), so the keys stay:

```
256  SHA256:4rf6WFPxWU5rmKoq/+UsirLY5ejyNX3gdCWxbAMyzgc (ED25519)
256  SHA256:t2ANlkcVsXW/eqvxc1YL5VVZFmcQuI5X3fR8j4gIxiQ (ECDSA)
3072 SHA256:03ibax1J5TTpIqugbuI5SHfjxlcci1jsan6DEJpoy9M (RSA)
```

If ssh reports a changed host key again, don't accept the new key. Write STATUS `blocked: intlab host key changed at <UTC time>` and stop.

## How it differs from a Qubes OS machine

Say which of these matter when you report a result from intlab.

- dom0 is Ubuntu 24.04 with Linux 7.0.0-1021-aws as a PV dom0 and the xl toolstack, not Qubes dom0 with libvirt and qubesd. The HVM device model runs in dom0, while Qubes runs it in a stub domain.
- Xen and its tools are built with GCC 14.2.0 from Ubuntu. Qubes builds with GCC 14.3.1 from Fedora. The hypervisor configs are identical to those of the kit's xen44 image.
- dom0 has a fixed 16 GB and no balloon driver, and the Xen console is on the serial port.
- The hardware is real: no nested virtualization, a real VT-d IOMMU, the CPU's own microcode (`0x05003901`), and KSM is off. dom0 owns the NVMe disk, the ENA network card and the UART.
- dom0 has no bridge for guest networking. Set one up if a test needs a guest NIC.
- unattended-upgrades still runs on intlab. If it installs a newer linux-aws kernel, the Xen entries boot that kernel after the next `update-grub`. `xen-check.sh` shows the running kernel.

## Files

Everything lives under `/srv/qubes-lab/xenbm/` and belongs to `ubuntu`.

| Path | What it is |
|---|---|
| `bin/build-xen.sh` | The recipe: steps `prepare tools xen xtf system`, each skipped once its marker is in `state/` |
| `bin/xen-check.sh` | The state report described above |
| `grub/42_xenbm`, `grub/90-xenbm.cfg` | The GRUB entries and the `quiet` setting for plain Ubuntu, installed as `/etc/grub.d/42_xenbm` and `/etc/default/grub.d/90-xenbm.cfg` |
| `src/xen-4.22.0`, `src/qemu-xen-4.22.0` | The recipe's copies of the kit's r44 tree and of qemu-xen at the tag `Config.mk` pins |
| `build/release`, `build/debug`, `config/` | Hypervisor build output, the Qubes config and the config diffs |
| `stock/` | The stock hypervisors, to put back after testing a patch |
| `toolchain/bin` | GCC 14 symlinks that the recipe puts first in `PATH` |
| `logs/` | Build logs, check reports and the logs of each boot |
| `/opt/xtf` | XTF with its tests built |

A dpkg statoverride (mode 0644) switches off Ubuntu's own Xen script `/etc/grub.d/20_linux_xen`, which would add more entries for every Xen in `/boot`.
