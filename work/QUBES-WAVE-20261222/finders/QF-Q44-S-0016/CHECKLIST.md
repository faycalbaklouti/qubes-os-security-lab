# Bug-Class Sweep Checklist: Q44-S-0016

Chunk: `qubes-vmm-xen-stubdom-linux/rootfs/gen:1-149` (tree `r44`, identical to `r43`, 2 functions: `<script-main>` and `inst`, class `S`).

Context verified: `rootfs/gen` is executed exclusively at package build time by `Makefile.stubdom:325-326` (`env -u MAKELEVEL -u MAKEFLAGS -u MFLAGS ./$<`) during `rpm_spec/xen-hvm-stubdom-linux.spec.in:109-111` (`all` and `full` targets). Only the generated cpio.gz archives (`qemu-stubdom-linux-rootfs`, `qemu-stubdom-linux-full-rootfs`) are packaged to `/usr/libexec/xen/boot/` (mode `0444`); `rootfs/gen` itself is never installed into dom0, stubdomains, or VMs. Both build-time script safety and the runtime security posture of the generated stubdomain rootfs were audited.

## a. C memory & integer safety
- Checked: `qubes-vmm-xen-stubdom-linux/rootfs/gen:1-149`.
- Result: Not applicable (pure Bash build script, no C code or integer/memory arithmetic).

## b. Shared memory & double-fetch
- Checked: `qubes-vmm-xen-stubdom-linux/rootfs/gen:1-149`.
- Result: Clean. No vchan, Xen grant rings, X11 SHM, QubesDB, or XenStore reads occur in `rootfs/gen`. The script runs offline during package build; runtime XenStore/vchan consumers (`xenstore-read`, `vchan-socket-proxy`, `add-fd`, `qrexec-agent`) are only copied into the initramfs at lines 81-90.

## c. Path, filename & filesystem safety
- Checked:
  - Staging directory creation and cleanup: `rootfs/gen:4,6,8,10,24,117-128`. Uses `umask 022`, stages inside `"$(pwd)/build/rootfs/dir"` (not `/tmp`), guards `rm -rf` with `${rootfs_dir:?}` (`rootfs/gen:119,123,128`), and uses NUL-delimited `find -print0 | xargs -0r` (`rootfs/gen:118,122,143,146-148`).
  - Reproducible ownership and permissions: `rootfs/gen:140,143-149`. `cpio --null -R 0:0 -H newc -o` forces `root:root` ownership on every initramfs entry; `chmod a+x "$rootfs_dir"/etc/qubes-rpc/qubes.USBAttach` sets executable bits on an intended root-owned RPC handler (with `umask 022` -> `0755`); at runtime `rootfs/init:11` remounts `/` read-only (`mount -o remount,ro /`) and `rootfs/init:8,10` mounts `/tmp` and `/dev/shm` as `tmpfs -o size=1m,nodev,noexec`.
  - Symlinks created in rootfs: BusyBox applets (`rootfs/gen:28-59`), `xenstore-*` (`rootfs/gen:95-97`), `lib64 -> lib` (`rootfs/gen:131`), and `var -> tmp` (`rootfs/gen:134`, full build only). Verified no path collision under `/tmp` between `/var/run/qubes/*` and `/tmp/{qmp,qemu.qmp,pa.sock,boot,qrexec-rpc-stderr.*}`; the stubdomain kernel disables `CONFIG_MULTIUSER` (`linux/config/05-base:14`) so there is no unprivileged local user boundary on `/tmp`.
  - Minor non-security build-environment hygiene observation: if a developer's build environment set `LD_LIBRARY_PATH` with an empty colon-delimited entry (e.g. `:/foo`), `for d in $LD_LIBRARY_PATH` at `rootfs/gen:121` would iterate `d=""` and `rm -rf "${rootfs_dir:?}/$d"` (`rootfs/gen:123`) would wipe the staging directory `$rootfs_dir` (never host `/` due to `${rootfs_dir:?}`). In RPM/mock builds `LD_LIBRARY_PATH` is unset beforehand and set to three non-empty `$PWD/build/...` paths at `rootfs/gen:66`. No untrusted qube can reach this.
- Result: Clean under the Qubes OS threat model.

## d. Protocol framing & escaping
- Checked:
  - Generated `/etc/passwd` (`rootfs/gen:91`): static string `root:x:0:0:root:/root:/bin/sh`, needed for `qrexec-agent`'s `getpwnam()` lookup (`qubes-core-qrexec/agent/qrexec-agent.c:200`).
  - Generated `/etc/mdev.conf` (`rootfs/gen:92`): static line `bus/usb/00[1-9]/00[2-9] 0:0 660 *sh /bin/qusb.sh`. Kernel uevent fields (`DEVNAME`, `MAJOR`, `MINOR`, `ACTION`) are kernel-generated integers/paths, not attacker-controlled USB descriptor strings.
  - Non-security functional limitation noted at `rootfs/gen:92`: the regex `bus/usb/00[1-9]/00[2-9]` intentionally skips root hubs (`001`) but also misses USB device numbers `>= 10` (`010`..`127`) after repeated attach/detach cycles on the same running HVM; failing to match skips `qusb.sh` (device fails to attach to QEMU — fail-closed functional defect, not a cross-boundary security breach).
- Result: Clean under the Qubes OS threat model.

## e. Command & option injection (Shell/C/Python)
- Checked:
  - `inst()` (`rootfs/gen:19-22`): double-quotes `"$DRACUT_INSTALL"`, `"$rootfs_dir"`, and `"$@"`; all 21 call sites (`rootfs/gen:27,68,69,71,76,77,81,83,84,87-90,102,107-109,112,137-139`) pass fixed build-tree or system library paths, none starting with `-` and none derived from untrusted input.
  - All other command invocations (`rootfs/gen:6,10,14,24,58,62-75,78-79,91-92,96,100-105,111,117-149`): checked quoting and expansions. `for d in $LD_LIBRARY_PATH` (`rootfs/gen:120-125`) splits on `IFS=:` without `set -f` (build-chroot env only; `LD_LIBRARY_PATH` holds `$PWD/build/...` in clean builds). `bash -n` and `shellcheck` both exit `0` with no errors or warnings.
  - `Makefile.stubdom:326` invokes `./rootfs/gen` with `env -u MAKELEVEL -u MAKEFLAGS -u MFLAGS`.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked:
  - Installed qrexec services (`rootfs/gen:111-115,133-141`):
    - `rootfs/qubes.SetAudioVM` -> `/etc/qubes-rpc/qubes.SetAudioVM` (`rootfs/gen:112`). In minimal builds, `qrexec-agent` is absent so it is inert; in full builds, it is invoked only by dom0 (`qubes-core-admin/qubes/ext/audio.py:110`, `stubdom=True`).
    - `rootfs/qubes.VMShell` (`rootfs/gen:115`) is commented out (`#inst ...`) and NOT installed in production images.
    - `usbproxy/qubes-rpc/qubes.USBAttach` -> `/etc/qubes-rpc/qubes.USBAttach` (`rootfs/gen:139-140`, full build only), invoked only by dom0 (`qubes-app-linux-usb-proxy/qubesusbproxy/core3ext.py:714-719`, `stubdom=True`). Per `qubes-core-qrexec/doc/execution.rst:125-128`, VM-initiated qrexec requests cannot target `-dm` stubdomains. `qubes.USBDetach` is intentionally not installed in the stubdom because `core3ext.py:752-756` executes `qubes.USBDetach` on the USB backend (`sys-usb`).
  - BusyBox applets (`rootfs/gen:28-59`): minimal set, no network listeners except `udhcpd` (bound to `br0` in `rootfs/init:82`). Note: `su` is symlinked at `rootfs/gen:48` while `CONFIG_SU` is disabled in `busybox/busybox.config:473`, which is harmless because `qrexec-agent` dispatches `QUBESRPC` via `exec_qubes_rpc2()` without `/bin/su` and stubdom kernel disables `CONFIG_MULTIUSER`.
  - RPM spec (`rpm_spec/xen-hvm-stubdom-linux.spec.in:109-111`) runs `make clean` between `all` and `full` builds, preventing full-build qrexec/PulseAudio/USB binaries from leaking into the minimal `qemu-stubdom-linux-rootfs`.
- Result: Clean.

## g. Network & firewall
- Checked: `rootfs/gen:28-59,107-108` (`brctl`, `ip`, `udhcpd`, `/etc/qemu-ifup`, `/etc/qemu-ifdown`).
- Result: Clean. `rootfs/gen` creates no firewall rules, routes, sockets, or network configuration; it only installs the binaries and copies `rootfs/qemu-ifup` and `rootfs/qemu-ifdown` (audited separately in class `G` chunks).

## h. Error paths & resource exhaustion
- Checked: `rootfs/gen:3,14-17,20-21,118,122,143-149`.
- Result: Clean. `set -e` aborts the build on error (including missing `DRACUT_INSTALL` or failing `dracut-install`). The `|| true` guards on `find` in lines 118 and 122 only handle absent optional library directories (e.g. `usr/local/lib64`). No runtime resource exhaustion vector is introduced by `rootfs/gen`.

## i. Historical QSB & duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-vmm-xen-stubdom-linux`, `rootfs/gen`, `stubdom-linux-rootfs`, `mdev.conf`, `qusb.sh`, `qubes.SetAudioVM`, `qubes.USBAttach`, and `qubes.VMShell`.
- Findings:
  - No historical QSB or advisory targets `qubes-vmm-xen-stubdom-linux/rootfs/gen`.
  - `AUDIT:exp-u31-2026-12-14` (`ref/tracker/docs/audits/exp-u31-2026-12-14.md`) previously reviewed stubdom userspace including the rootfs setup (`mdev.conf` rule `bus/usb/00[1-9]/00[2-9]`, `qubes.SetAudioVM`, `qubes.USBAttach`, `qrexec-agent` only in full flavor) and reported no security issues in `rootfs/gen`.
  - `QubesOS/qubes-vmm-xen-stubdom-linux#78` concerns `rootfs/init` (bridging hotplugged vifs), unrelated to `rootfs/gen`.
  - `r43` and `r44` copies of `qubes-vmm-xen-stubdom-linux/rootfs/gen` are byte-for-byte identical (`r43-delta.tsv`: `+0/-0`).
- Result: Clean, no missed QSB regressions or sibling defects in this chunk.
