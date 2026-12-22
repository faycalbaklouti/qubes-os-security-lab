# XL-052 summary

## Outcome

- `X44-0005-04` (`xen/arch/x86/domctl.c:302`, `r44`): **reproduced** on unmodified `xen44 release` (`r44`, Xen `4.22.0`, `build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`, KSM=0).
- **Boot 1 (default single-IO-APIC `xen44 release`, `IOAPIC[0]: GSI 0-23`, no GSI gap):** Reproduced 3/3 runs from an unprivileged PVH guest (`dom=6, 7, 8`) and identically from HVM64 (`dom=9`) and PV64 (`dom=10`) guests, targeting both `own_domid` and `dom=0`. `XEN_DOMCTL_gsi_permission` with `flags=0` returned `-22 (-EINVAL)` for `gsi=0` and `gsi=2` (ACPI MADT `INT_SRC_OVR IRQ 0 -> GSI 2`), `-1 (-EPERM)` for the 22 positive-IRQ GSIs (`1, 3..23`), and `-34 (-ERANGE)` for `gsi >= 24` (`> highest_gsi() = 23`), while logging `0` `Unable to locate IOAPIC for GSI` lines (`0 -> 0`). Invalid `flags=2` also returned `-22 (-EINVAL)` before `xsm_irq_permission()`, whereas a nonexistent `domain=9999` returned `-1 (-EPERM)`.
- **Boot 2 (same unmodified `xen44 release` binary, GRUB-loaded MADT adding `IOAPIC[1]: GSI 32-32` for GSI gap `24..31`, and release-default log levels with no `loglvl=`/`guest_loglvl=`):** Reproduced 3/3 runs in PVH (`dom=5, 6, 7`) plus HVM64 (`dom=8`) and PV64 (`dom=9`). Guests reconstructed the full two-IO-APIC layout (`0, 2 -> -EINVAL`, `1, 3..23 -> -EPERM`, gap `24..31 -> -EINVAL`, `32 -> -EPERM`, `33..35 -> -ERANGE`), and each call into the `24..31` gap emitted one un-rate-limited host `KERN_ERR` line `(XEN) [...] ERROR: Unable to locate IOAPIC for GSI <N>`: `+34` lines per run (`8` sweep + `25` rapid calls on `gsi=24` + `1` targeting `dom=0`), `170` guest-triggered lines across 5 runs in ~3.6 s with `0` messages suppressed, wrapping Xen's 16,384-byte `xl dmesg` ring buffer and overwriting early boot lines.
- **Normal-use checks:** Passed on both boots (`test-hvm64-example`, `test-pv64-example`, PVH `test-pvh-example` all `SUCCESS`; guest control `XEN_DOMCTL_getvcpuinfo` returned `-1 (-EPERM)`; dom0 `XEN_DOMCTL_gsi_permission` on a paused scratch PVH domain returned `0` for routed GSIs `16` and `1` and expected `-EINVAL`/`-ERANGE` on unmapped/out-of-range GSIs and invalid flags).
- **`r43` comparison:** Confirmed from source (`/srv/lanes/xenwave/trees/r43/xen/`) that `r43` (Xen `4.19.6-9`) has no `XEN_DOMCTL_gsi_permission` and checks `xsm_domctl()` before arch sub-ops (`r43/xen/common/domctl.c:568`).
- **Cleanup and constraints:** Throwaway VM `XL-052-r44` was stopped and its overlay deleted (`logs/cleanup.log` confirms no `XL-052` VM remains running). No fix code, public prose, pushes, posts, or Matrix messages were produced.

## Models used (from session transcript)

Every assistant turn in this lane ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`; no refusal fallback occurred):

| Step | Model |
|---|---|
| Reading verifier/finder inputs (`XV-001C/VERIFY.md`, `XF44-0005/FINDINGS.md`, `XV-001C/VARIANTS.md`) and `r44`/`r43` source (`xen/arch/x86/domctl.c`, `xen/common/domctl.c`, `xen/arch/x86/io_apic.c`, `xen/arch/x86/mpparse.c`, `xen/arch/x86/acpi/boot.c`, `xen/drivers/char/console.c`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing minimal XTF `hvm64`/`pv64` test (`scripts/x44-0005-04/`), PVH config (`scripts/test-pvh-x44-0005-04.cfg`), dom0 normal-use helper (`scripts/dom0_normal_check.c`), MADT gap generator (`scripts/make_madt_gap.py`), and suite scripts (`scripts/run_default_suite.sh`, `scripts/setup_madt_gap_grub.sh`, `scripts/run_gap_suite.sh`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Running live `xenlab` verification on `XL-052-r44` (Boot 1 default + Boot 2 gapped MADT with release-default log levels, 3x PVH + HVM64 + PV64 + normal-use checks each) and VM cleanup | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
| Writing internal lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` (`xhigh`) |
