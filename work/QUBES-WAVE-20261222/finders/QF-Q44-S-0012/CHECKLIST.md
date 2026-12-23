# Bug-Class Checklist — Chunk Q44-S-0012

Chunk: `Q44-S-0012` (`r44`, identical to `r43` per `r43-delta.tsv`)
Files:
- `qubes-linux-utils/dracut/simple/init.sh:1-147`
- `qubes-linux-utils/dracut/simple/module-setup.sh:1-36`

## a. C memory & integer safety
- Checked: Both files are POSIX/Bash shell scripts (no C code). Arithmetic checked at `init.sh:57-58` (`SWAP_SIZE_512B=$(( SWAP_SIZE_GiB * 1024 * 1024 * 2 ))` = constant `2097152`) and `init.sh:64-66` (`VOLATILE_SIZE_512B` read from kernel `/sys/class/block/xvdc/size`).
- Result: Clean. No C memory operations and no attacker-controlled arithmetic.

## b. Shared memory & double-fetch
- Checked: No vchan, Xen grant ring, X11 SHM, QubesDB, or XenStore reads/writes in `init.sh` or `module-setup.sh`. Kernel sysfs reads (`init.sh:34,60,64,80`) inspect only the guest's own block devices (`xvda*`, `xvdc`) before userspace starts. `init.sh:9-11` re-enables `/sys/devices/system/xen_memory/xen_memory0/scrub_pages` immediately after mounting `/sys`.
- Result: Clean. No shared-memory or cross-domain TOCTOU surface.

## c. Path, filename & filesystem safety
- Checked:
  - `init.sh:16-20`: creates `/dev/mapper` with `0755` on fresh `devtmpfs`.
  - `init.sh:34-40`: `PARTNAME=Root filesystem` lookup is scoped strictly to `/sys/block/xvda/xvda*/uevent`; `ROOT_DEV` is derived from the sysfs path basename (`xvda<N>`) or hardcoded `xvda3`/`xvda`, never from untrusted partition name content or external `sys-usb` block devices (`xvdi+` in `qubes-core-admin/templates/libvirt/xen.xml:160-167`).
  - `init.sh:96-103`: creates `/dev/mapper/dmroot -> ../$ROOT_DEV`, mounts tmpfs `/run` with `mode=0755`, and writes `/run/udev/rules.d/99-qubes-root.rules` before moving `/run` to `$NEWROOT/run` (`init.sh:141-143`).
  - `init.sh:119-134`: mounts `/dev/xvdd` ext3 at `/tmp/modules` inside initramfs tmpfs, sets up overlayfs (`lowerdir=/tmp/modules,upperdir=$NEWROOT/lib/modules,workdir=$NEWROOT/lib/.modules_work`) or bind mount, and unmounts/removes `/tmp/modules`. Although `-o ro` is omitted at `init.sh:119`, dom0 exports `modules.img` read-only via `<readonly />` (`qubes-core-admin/qubes/storage/kernels.py:139`, `xen.xml:150-152`), so Xen blkback enforces read-only at the backend boundary.
  - `$NEWROOT` (`xvda`) is trusted relative to guest PID 1 because `init.sh:147` immediately `exec`s `$NEWROOT/sbin/init` as PID 1 in the same VM; `xvdb` (persistent `private`) is untouched.
- Result: Clean.

## d. Protocol framing & escaping
- Checked: `init.sh:102-103` writes `KERNEL=="%s", SYMLINK+="mapper/dmroot"\n` using `$ROOT_DEV`, which is constrained to kernel block device names `xvda` or `xvda[0-9]+`. No XML, desktop-file, regex, or RPC protocol parsing exists in either file. `init.sh` does not parse `/proc/cmdline`.
- Result: Clean.

## e. Command & option injection (Shell/C/Python)
- Checked:
  - `init.sh:24-27`: `die()` quotes `"$@"`; all callers (`init.sh:46,53,66,92`) pass static strings plus hardcoded `SWAP_SIZE_GiB=1`.
  - `init.sh:34,60,64,65,80,113,147`: unquoted expansions (`$ROOT_DEV`, `$VOLATILE_SIZE_512B`, `$SWAP_SIZE_512B`, `$NEWROOT`, backtick `cat` of sysfs `ro`/`size`) come solely from kernel sysfs integer/device-name attributes or script constants (`/sysroot`, `1`, `xvda*`).
  - `module-setup.sh:17-35`: `$moddir` is set by `dracut` to root-owned `/usr/lib/dracut/modules.d/90qubes-vm-simple` during trusted `qubes-prepare-vm-kernel:68-75` runs; `inst_multiple` uses 17 hardcoded binary names; no `eval` or guest input.
- Result: Clean.

## f. Policy, authorization & state machine
- Checked:
  - `module-setup.sh:3-5`: `check()` unconditionally returns `255`, preventing `dracut` from ever auto-including `90qubes-vm-simple` in dom0's initramfs.
  - `qubes-core-admin/templates/libvirt/devices/block.xml:6` and `qubes/ext/block.py:48-50,494-497`: `xvdd` is reserved for `modules.img` whenever `vm.kernel` is set (CD-ROM auto-assignment to `xvdd` occurs only when `not vm.kernel`).
  - `init.sh:16-147`: runs only inside a guest VM booted with a dom0-provided kernel; no policy, admin API, GuiVM, or cross-qube state transitions.
- Result: Clean.

## g. Network & firewall
- Checked: Neither `init.sh` nor `module-setup.sh` configures network interfaces, routing, DNS, conntrack, or nftables/iptables rules.
- Result: Clean (not applicable).

## h. Error paths & resource exhaustion
- Checked:
  - `init.sh:18-20`: if `/dev/mapper/dmroot` already exists, prints a fatal error message without exiting (unlike `dracut/full-dmroot/qubes_cow_setup.sh:50`), though `/dev` was just mounted as fresh `devtmpfs` at `init.sh:7`.
  - `init.sh:32`: hardcodes `/usr/sbin/gptfix` (unlike `dracut/full-dmroot/qubes_cow_setup.sh:59` which invokes `gptfix` via `PATH`), and `init.sh:47` groups `gptfix` exit code `8` (`EXIT_TRUNCATED` in `gptfixer/gpt.c:58`) with `4|5` raw-disk fallback.
  - `init.sh:72-75,80-81,91-93`: fail closed (`exit 1` / `die`) on `sfdisk` or `dmsetup` failure. `init.sh:110` (`mount /sysroot`) does not check its return code directly, but `exec /sbin/switch_root /sysroot /sbin/init` at `init.sh:147` fails closed (PID 1 exit -> guest kernel panic) if root mount failed.
  - Wait loops (`init.sh:30,33,41,63,75,77,86,94,116`) only affect the booting guest's own boot progress if its own block devices are absent.
- Result: Clean for security (minor non-security reliability/consistency notes only; no cross-boundary DoS or resource exhaustion).

## i. Historical QSB & duplicate check
- Checked:
  - Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `dracut`, `qubes-vm-simple`, `init.sh`, `module-setup`, `dmroot`, `scrub_pages`, `gptfix`, `modules.img`, and `qubes-linux-utils`.
  - Confirmed `r44` already includes the `qubes-utils 4.4.0` fix scoping root lookup to `/sys/block/xvda/xvda*/uevent` (`qubes-linux-utils/debian/changelog:27-28`), preventing attached external devices from matching `PARTNAME=Root filesystem`.
  - Prior tracker advisories touching `qubes-linux-utils` (`ADV:12-LOW`, `ADV:50-LOW`) cover `gptfix` exit/assertion edge cases on malformed disks (`gptfixer/gpt.c`) and `qrexec-lib`, not `dracut/simple`.
  - Confirmed `r43` and `r44` copies of `dracut/simple/init.sh` and `dracut/simple/module-setup.sh` are byte-for-byte identical (`r43-delta.tsv`).
- Result: Clean. No open security leads or incomplete historical fixes found in this chunk.
