# QSB-DRAFT-05: dom0 libvirtd double-free/fail-open stubdom XML parse, xen-pciback suspend kernel panic, and stubdom proxy integer wrap

- **Date:** 2026-11-29
- **Components:**
  - `QubesOS/qubes-core-libvirt` (commit `7f44946`)
  - `QubesOS/qubes-linux-kernel` (commit `74975ed`)
  - `QubesOS/qubes-vmm-xen-stubdom-linux` (commit `33cfacf`)
- **Severity:** **MEDIUM** (dom0 `libvirtd` heap corruption & silent stubdomain bypass; dom0 kernel panic; stubdom proxy OOB)
- **Audit Report:** [audit/phase2/stubdom-virt.md](../../audit/phase2/stubdom-virt.md)

## Summary

1. **Double-free, use-after-free, and fail-open stubdomain parsing in dom0 `libvirtd` (`qubes-core-libvirt/0003-libxl-Stubdom-emulator-type.patch:77-83`) — MEDIUM (CWE-415 / CWE-416):**
   `tmp` is declared `g_autofree` in `virDomainDefParseXML()`. The Qubes patch manually calls `g_free(tmp)` without resetting `tmp = NULL`, immediately passes freed `tmp` into `virReportError(...)`, compares an unsigned enum `def->emulator_type < 0` (always false under GCC), and does not `return NULL`. Any error return over the next ~650 lines double-frees `tmp` inside dom0 `libvirtd`, and unknown `<emulator type=...>` values silently disable the Linux stubdomain instead of failing closed.
2. **dom0 kernel NULL-pointer dereference in `xen-pciback` suspend callback (`qubes-linux-kernel/xen-pciback-pm-suspend.patch:59-63`) — MEDIUM (CWE-476):**
   The suspend callback dereferences `dev_data->pm_suspend` without checking `if (!dev_data)`. If a boot-hidden PCI device fails late initialization, `pcistub` remains bound with `NULL` driver data; the next system suspend triggers a kernel oops in noirq context, which panics dom0 immediately because `config-qubes:52` sets `CONFIG_PANIC_ON_OOPS=y`.
3. **`vchan-socket-proxy` adds `read()` error `-1` to buffer length (`qubes-vmm-xen-stubdom-linux/helpers/vchan-socket-proxy.c:345-366`) — LOW (CWE-190 / CWE-787):**
   When `read()` returns `-1` with `errno == EAGAIN`, execution continues: `insiz += ret` becomes `-1`, passing `(size_t)-1` (`18446744073709551615`) to `libxenvchan_write()` and targeting `inbuf - 1` on the next read.
4. **Additional confirmed defects:** `qubes-core-libvirt` patch `0009` formats Qubes graphics `domain`/`log_level` attributes outside the `<graphics>` element (losing `domain` on XML round-trip); `xen_pt` save-back mask performs UB `1 << 32`; `vchan-socket-proxy` option/fd parsing lacks `-r` in `getopt_long` and bounds checks before `FD_SET`; `rootfs/init` newline-splits `dm-argv` dropping empty args; `kernel-updater.py` has no HTTP timeout and matches kernel branches by prefix (`6.1` matches `6.12`).

## Real-Life Impact

- **Silent loss of HVM stubdomain isolation & dom0 `libvirtd` crash:** Because Qubes uses Linux stubdomains to isolate QEMU device models from dom0, a misconfigured or corrupted `<emulator type>` attribute failing open instead of rejecting the XML can start an HVM without its expected stubdomain protection, while any parse failure after that line triggers a double-free inside privileged dom0 `libvirtd`.
- **Full host crash on laptop suspend:** Any Qubes host with a flaky or partially initialized PCI device bound to `xen-pciback` suffers an immediate dom0 kernel panic upon sleep/suspend, causing data loss across all running qubes.

## Affected Systems

Qubes OS R4.2 and R4.3 dom0 packages built from `qubes-core-libvirt` (`<= 7f44946`), `qubes-linux-kernel` (`<= 74975ed`), and `qubes-vmm-xen-stubdom-linux` (`<= 33cfacf`).

## Patching & Verification

- Defensive patches and ASan/UBSan + pytest verification harnesses are being produced in Wave-2 (`patches/qubes-core-libvirt.patch`, `patches/qubes-linux-kernel.patch`, `patches/qubes-vmm-xen-stubdom-linux.patch`).
