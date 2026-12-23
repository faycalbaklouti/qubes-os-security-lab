# Bug-Class Sweep Checklist: Q44-G-0081

Chunk: `Q44-G-0081` (`r44`, class `G`, 228 lines, 10 functions across 3 patch files in `qubes-vmm-xen-stubdom-linux/linux/patches/`).
Files reviewed in full in source order:
1. `qubes-vmm-xen-stubdom-linux/linux/patches/0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch` (lines 1-39)
2. `qubes-vmm-xen-stubdom-linux/linux/patches/0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch` (lines 1-85)
3. `qubes-vmm-xen-stubdom-linux/linux/patches/pci_op-cleanup.patch` (lines 1-104)

Build configuration verified in `qubes-vmm-xen-stubdom-linux/Makefile.stubdom:298-309`, `linux/patches/series:1-3`, and `linux/config/{05-base,10-xen,20-qemu,30-boot-img,40-mem,50-full}` (`merge_config.sh -n /dev/null`, targeting Linux `6.18.62`):
- `CONFIG_HVC_XEN=y`, `CONFIG_HVC_XEN_FRONTEND=y` (`linux/config/10-xen:12-13`): `drivers/tty/hvc/hvc_console.c` is built.
- `CONFIG_XEN_PV=y` (`linux/config/10-xen:5`), `CONFIG_XEN_DOM0` unset: `arch/x86/kernel/cpu/amd.c` is built (`xen_initial_domain()` compiles to `0` per `include/xen/xen.h:57`).
- `CONFIG_XEN_PCIDEV_FRONTEND=y` (`linux/config/20-qemu:23`): `drivers/pci/xen-pcifront.c` and `include/xen/interface/io/pciif.h` are built (`CONFIG_PCI_MSI` is not enabled in `linux/config/*`).
- `CONFIG_XEN_BACKEND` and `CONFIG_XEN_PCIDEV_BACKEND` are unset in all stubdom kernel configs (`drivers/xen/Kconfig:92,208`): `drivers/xen/xen-pciback/pciback_ops.c` is `not-built` in `qubes-vmm-xen-stubdom-linux`.

## a. C memory and integer safety
- Checked:
  - `0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch:26-34` (`hvc_init()`): writes `drv->init_termios.c_iflag = 0` and clears `ISIG | ICANON` on `drv->init_termios.c_lflag` right after `drv->init_termios = tty_std_termios`. No allocations, buffer operations, pointer arithmetic, integer math, or format strings.
  - `0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch:66-82` (`print_s5_reset_status_mmio()`): adds `#include <xen/xen.h>` and boolean early-return guard before `ioremap()`. Prevents a supervisor page fault (`#PF`) during boot on Xen PV domU. No allocations, pointer operations, or integer math added.
  - `pci_op-cleanup.patch:59-67` (`drivers/pci/xen-pcifront.c`, `pci_frontend_enable_msix()`): changes `return err;` to `return err ? -EINVAL : 0;`. Prevents unsigned `uint32_t op.value` or raw `XEN_PCI_ERR_*` codes from returning directly as signed `int` Linux errno values.
  - `pci_op-cleanup.patch:72-80` (`drivers/xen/xen-pciback/pciback_ops.c`, `xen_pcibk_enable_msix()`, `not-built` in stubdom): changes `return result > 0 ? 0 : result;` to `return result >= 0 ? 0 : XEN_PCI_ERR_op_failed;`. Checked upstream caller `xen_pcibk_do_one_op()` (`pciback_ops.c:358-382`): `op->value > SH_INFO_MAX_VEC` is rejected earlier (`pciback_ops.c:207`) and the `msix_entries` copy loop only runs when `op->err == 0`. No OOB or integer issue introduced.
  - `pci_op-cleanup.patch:85-104` (`include/xen/interface/io/pciif.h`): comment-only edits; no change to struct fields, types, alignment, or padding.
- Result: Clean. No memory or integer safety defects found.

## b. Shared memory and double-fetch
- Checked:
  - `0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch:26-34`: modifies only kernel-private `drv->init_termios` once at boot; does not touch shared Xen console ring indices or data.
  - `0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch:72-82`: no shared memory; skips an unpermitted MMIO mapping.
  - `pci_op-cleanup.patch:59-67`, `72-80`, `85-104`: both patched return statements operate on local stack integers (`err`, `result`) after shared-ring copies complete (`do_pci_op()` in `xen-pcifront.c:167`; `*op = pdev->sh_info->op; barrier();` in `pciback_ops.c:337`). In stubdom, `xen-pcifront` talks only to higher-trust dom0 `xen-pciback`, and `xen-pciback` is not built.
- Result: Clean. No shared-memory or double-fetch defects found.

## c. Path, filename and filesystem safety
- Checked:
  - All three patch files (`0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch:22-25`, `0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch:60-63`, `pci_op-cleanup.patch:55-58,68-71,81-84`) and `linux/patches/series:1-3`.
  - None of the patched code opens files, resolves paths, creates temp files, or alters filesystem permissions. All quilt patch target paths are clean relative paths inside the Linux tree with no `..` components.
- Result: Clean. No path or filesystem defects found.

## d. Protocol framing and escaping
- Checked:
  - `0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch:26-34`: disables TTY input translation (`c_iflag = 0`) and canonical/signal processing (`~(ISIG | ICANON)`) so buffered data on `/dev/hvc*` is not dropped or mangled at `open()`. Observed minor non-security detail: `ECHO | IEXTEN` in `c_lflag` and `OPOST | ONLCR` in `c_oflag` remain set until `rootfs/init:178,183` invokes `stty raw -echo -echoctl`; however, `/dev/hvc0`, `/dev/hvc1`, and `/dev/hvc2` connect strictly to higher-trust dom0 (`xenconsoled` / `libxl`), never to the untrusted HVM guest, and Qubes does not use HVM live migration by default.
  - `pci_op-cleanup.patch:59-67`, `72-80`, `85-104`: clarifies and enforces the Xen PCI frontend/backend error-code protocol (`op->err` carries `XEN_PCI_ERR_*`, `op->value` carries errno on failure, `pci_frontend_enable_msix` returns `-EINVAL` on any non-zero error).
  - `0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch:66-82`: no protocol framing or escaping.
- Result: Clean. No cross-boundary protocol or escaping defects found.

## e. Command and option injection (Shell/C/Python)
- Checked:
  - All 10 chunk hunks across the 3 kernel C patches and `scripts/quilt-wrapper` / `Makefile.stubdom:298-303`.
  - No shell commands, `system()`, `popen()`, `exec*`, environment variable reads, or option parsing occur in any patched code.
- Result: Clean. No command or option injection surface.

## f. Policy, authorization and state machine
- Checked:
  - `0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch:76-78`: checks `cpu_feature_enabled(X86_FEATURE_HYPERVISOR) && !xen_initial_domain()`. In stubdomains, `CONFIG_XEN_DOM0` is disabled (`xen_initial_domain()` is `0`) and Xen controls CPUID (`X86_FEATURE_HYPERVISOR`). An HVM guest cannot influence this boot-time `__init` function, which executes and is freed before `/init` or QEMU starts.
  - `pci_op-cleanup.patch:59-67`, `72-80`: does not change PCI access control, device lookup, or state transitions. QEMU in stubdom manages passthrough PCI via sysfs and `/dev/xen/privcmd` rather than binding a stubdom Linux driver calling `pci_frontend_enable_msix()`, and even if called, `xen-pcifront` communicates with higher-trust dom0.
  - `0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch:26-34`: no policy or authorization checks.
- Result: Clean. No policy, authorization, or state-machine defects found.

## g. Network and firewall
- Checked:
  - All 3 patches (228 lines). None touches `xen-netfront`, bridge/tun, IP/IPv6 stack, conntrack, DNS, or firewall rules.
- Result: Clean (not applicable to this chunk).

## h. Error paths and resource exhaustion
- Checked:
  - `0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch:26-34`: no new error path or resource allocation.
  - `0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch:76-78`: returns `0` prior to `ioremap()`, preventing both an MMIO mapping failure and boot panic.
  - `pci_op-cleanup.patch:59-67`: guarantees any non-zero `err` returns `-EINVAL`, ensuring caller `xen_setup_msi_irqs()` (`arch/x86/pci/xen.c:184-205`) frees `v` cleanly on error.
  - `pci_op-cleanup.patch:72-80` (`not-built` in stubdom): runs after `kfree(entries)` (`pciback_ops.c:245`), returning `XEN_PCI_ERR_op_failed` on failure without leaking memory.
- Result: Clean. No error-path leaks or DoS vectors introduced.

## i. Historical QSB and duplicate check
- Checked `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/r43-delta.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, and `qubesidx.py query`/`similar`:
  - `0001-tty-hvc-setup-hvc-consoles-in-RAW-mode-by-default.patch` and `pci_op-cleanup.patch` are byte-identical in `r43` and `r44` (`r43-delta.tsv:155-156`) and were previously recorded clean in `ref/tracker/work/EXP-U16/covered-clean.md:187-188`.
  - `0001-x86-CPU-AMD-fix-booting-on-Xen-PV-domU.patch` is new in `r44` (for Linux `6.18.62`; absent in `r43` Linux `6.6.44`), fixing the AMD Zen PV domU boot panic previously noted in `ref/tracker/work/XEN-CPU-SIDECHAN-EVAL-20261217-ver/SUMMARY.md:35`.
  - Historical `xen-pciback` XSAs (`XSA-43`, `XSA-155`, `XSA-157`, `XSA-332`) in `ref/tracker/work/EXP-U24/evidence/aws2/xsa/` affect dom0 `xen-pciback` (not built in stubdom) and are already fixed in Linux 6.18 (`xen_pcibk_do_one_op` snapshots `*op = pdev->sh_info->op` with `barrier()`). No sibling regressions found in `pci_op-cleanup.patch`.
  - `qubesidx.py` semantic queries and `similar` lookups across all 5 code/header hunks returned no defective cross-repo variants.
- Result: Clean. No unpatched QSB regressions or duplicate leads.
