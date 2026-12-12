# Xen staging: end-to-end tests for nine RFC patches (12 Dec 2026)

Each patch was built into Xen (or the Xen tools) from `xen.git` `staging` at
`fd1959f8f6f5` (still the head of `staging` on 12 Dec 2026), booted, and tested
against the same build without the patch. Every row also has a normal-use check
on the patched build.

| Patch | Stock result | Patched result | Normal use on patched build |
|---|---|---|---|
| `x86/vPIC: clear the poll flag with the vPIC lock held` | Release build: `Xen BUG at arch/x86/hvm/vpic.c:169` from a 2-vCPU HVM guest, 2 of 2 runs, within a minute | 1,000,000 race iterations, no crash | XTF selftest, HVM `xl save`/`xl restore` |
| `x86: don't update secondary system time for a remote vCPU` | Debug build: `FATAL PAGE FAULT` in `update_secondary_system_time()` via `compat_vcpu_op`, 2 of 2 runs; remote writes into the area while its owner re-registers it | 200,000 iterations x 2 modes x 2 builds: no fault, 0 late writes | XTF selftest, dom0 clock |
| `gnttab: cope with -EPERM from check_get_page_from_gfn()` | Debug build: `Assertion 'unreachable' failed at common/grant_table.c:515`; release build returns `GNTST_bad_page` | Debug build returns `GNTST_bad_page` | RAM-to-RAM grant copy, XTF selftest |
| `x86/HVM/MTRR: save all variable range MTRRs, not just the first` | Ranges 1-7 become copies of range 0 after `xl save`/`xl restore` | All 8 ranges preserved (debug and release) | XTF selftest |
| `hypfs: don't share the path buffer between concurrent calls` | 12,215 wrong results in 400,000 concurrent reads | 0 wrong results (debug and release) | `xenhypfs ls/tree/cat/write`, XTF selftest |
| `libxl: reject QMP replies to commands not yet sent` | `xl` aborts (`Assertion '!ev->tx_buf' failed`), or takes a forged reply as the answer | Protocol error, `xl` exits 1 | `xl qemu-monitor-command` and save/restore against real QEMU 9.1.0 |
| `tools/vchan-socket-proxy: don't shrink the input buffer on EAGAIN` | `*** buffer overflow detected ***`, proxy killed by SIGABRT | Proxy keeps forwarding, exits 0 | 1 MiB each way over a real vchan, SHA-256 equal |
| `VT-d: clear_fault_bits() should walk all fault recording registers` | QEMU with 4 fault registers: `FRCD[0..3].F=[0,1,1,0]`, PPF stays set | `FRCD[0..3].F=[0,0,0,0]`, PPF clear | Full dom0 with `iommu=force`, HVM guest, no IOMMU faults |
| `VT-d: check the index before reading the RMRR device scope array` | Userspace ASan of the macro: heap-buffer-overflow READ of size 2 | Clean walk | Same VT-d boot, RMRR registered |

## Environment

- Xen `4.23-unstable` from `staging` `fd1959f8f6f5`, gcc 13.3, `CONFIG_DEBUG=y` and `=n` builds.
- Xen runs inside a KVM guest (QEMU q35, nested VMX) with an Ubuntu 24.04 Linux dom0. KSM was
  on in the outer host and off inside the Xen dom0. These are crash and correctness tests, not timing
  or memory measurements.
- XTF test guests, small userspace helpers and the run scripts are in `test-code/`.
- The VT-d tests use QEMU's `intel-iommu`. For the fault register test QEMU was built with four fault
  recording registers (stock QEMU has one) and sets F bits at reset (`test-code/scripts/patch_qemu_4frcd.py`,
  `fix_and_rerun_vtd.sh`).
- For the vCPU time race, the outer VM's QEMU threads were pinned to two host CPUs so a Xen pCPU can be
  preempted inside the window.

## Where to look

| Folder | Key files |
|---|---|
| `01-vpic-poll-lock-1/` | `vpic6_stock-serial.log`, `vpic8_stock-serial.log` (stock crashes), `vpic7_patch-dom0.log` (patched race run), `patched-dom0.log` (patched regression) |
| `02-vcpu-time-remote-update-1/` | `tuaf_stocky-serial.log`, `tuaf_stocky2-serial.log` (stock crashes), `tuaf_patch{y,n}-dom0.log`, `stock3-*.log` and `patched2-*.log` (remote writes while mapped) |
| `03-gnttab-eperm-1/` | `stock-serial.log`, `gnt_stockn-dom0.log`, `patched-debugy-dom0.log` |
| `xen-hvm-mtrr-save-1/` | `stock-debugy-e2e.log`, `patched-debugy-e2e.log`, `patched-debugn-e2e.log` |
| `xen-hypfs-path-buffer-1/` | `stock-debugn-e2e.log`, `patched-debugn-e2e.log`, `patched-debugy-e2e.log` |
| `xen-libxl-qmp-early-reply-1/` | `e2e-qmp.log` |
| `xen-vchan-socket-proxy-eagain-1/` | `e2e-vchan.log` |
| `xen-vtd-fault-regs-rmrr-1/` | `qemu-stock.log`, `qemu-patched.log`, `qemu-stacked_debugy.log` |
| `xen-vtd-fault-regs-rmrr-2/` | `asan-stock.log`, `asan-patched.log`, `serial-*.log`, `regression-full-dom0/` |

## Notes on scope

- vPIC: an earlier version of the race test never acknowledged IRQ4 correctly (Xen's poll read
  returns the bare IRQ number, not `0x80 | irq`), so IRQ4 stayed in service and the race could not
  happen. Those runs are not included; `test-code/xtf/xke2e-vpic-race` is the old test and
  `xke2e-vpic-race2` the fixed one used for the results above. `01-vpic-poll-lock-1/patched-dom0.log` starts with a run of the old test on the patched build; only its regression part (XTF selftest, HVM save/restore) counts.
- vCPU time: the release build runs did not catch a late write in the guest's own page, and the page
  was not freed in the window. The debug crash shows the write after the unmap; what it hits in a
  release build was not tested.
- hypfs: two early runs used a harness that sent half of the calls with a deliberately bad path
  length; they are not included.
- VT-d: tested only on QEMU's emulated IOMMU, not on real hardware.
- No run used real hardware; all are nested KVM guests.
