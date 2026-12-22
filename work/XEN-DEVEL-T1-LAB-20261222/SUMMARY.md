# XEN-DEVEL-T1-LAB-20261222 Summary

## Verdict
- **T1 (`tools/xenstored`: `DOMID_ANY` from a socket client crashes `xenstored`)**: **`VERIFIED`** (ordinary dom0-local socket bug; NOT a security vulnerability under Xen `AGENTS.md` §5.1).
- Reproduced **4/4** times across 4 independent fresh boots of unmodified `xenlab` `xen44` `release` (Xen `4.22.0`, Debian 13.8 dom0 `Linux 6.12.122+deb13-amd64`, unstripped C `/usr/sbin/xenstored`, `KSM=0` on both `aws` host and dom0, QEMU `mem-merge=off`):
  - **Runs 1–3 (`xenstore-chmod /t1-domid-any n0 r32757`)**: every boot passed its normal-use control (`xenstore-chmod /t1-ctrl n0 r1` + `xenstore-ls -p /` + `xenstore-read` with `xenstored` PID unchanged), then crashed `xenstored` immediately on `r32757` with client error `Bad file descriptor` (exit `1`), `PID` `676 -> NONE` / `675 -> NONE` / `671 -> NONE`, `systemctl status xenstored` `Tasks: 1 -> 0` (empty cgroup; `Active: active (exited)` persists due to `RemainAfterExit=true`), kernel log `segfault at 14 ... error 4 in xenstored[d3d3,...]`, and subsequent `timeout 5 xenstore-ls /` hanging to exit `124`.
  - **Run 4 (`libxenstore` C client `t1_domid_any_client.c` using `<xen/xen.h>` `DOMID_ANY`)**: `control` (`n0 r1`) and `domid_idle` (`n0 r32767`) both succeeded; `strace` on `domid_any` confirmed `connect(3, {sa_family=AF_UNIX, sun_path="/var/run/xenstored/socket"}, 110) = 0`, `xs_write` succeeded, and `xs_set_permissions(..., [n0, r32757])` returned EOF (`read(3, "", 16) = 0`, `errno=9 (Bad file descriptor)`) while `xenstored[671]` crashed with `segfault at 14 ... error 4 in xenstored[d3d3,...]`.
- **Constant note (`DOMID_ANY` vs `DOMID_IDLE`)**: `xen/include/public/xen.h:616` defines `DOMID_ANY` as `0x7FF5` (`32757`), while line 619 defines `DOMID_IDLE` as `0x7FFF` (`32767`). Live controls in Runs 1, 2, and 4 confirmed `n0 r32767` (`DOMID_IDLE`) does not crash `xenstored`, whereas `n0 r32757` (`DOMID_ANY`) hits `domain_alloc_permrefs+115` (`0xd3d3`: `testb $0x8,0x14(%rdx)`, `conn->domain->features` with `conn->domain == NULL`).

## Cleanup Verified
- Stopped and deleted overlay disk for `XEN-T1-xen44-rel` (`xenlab stop XEN-T1-xen44-rel`).
- `xenlab list --running` confirmed `running 0/8; MemAvailable 111 GB; 770 GB free disk; ksm/run 0` (zero `T1` VMs left).

## Compliance
- No upstream fix patches were written.
- No public prose was written; nothing was pushed, posted, mailed, or queued; no subagents were started; nothing was posted on Matrix.
- Only internal verification harnesses (`scripts/t1_domid_any_client.c`, `scripts/run_t1_in_dom0.sh`) and internal lane notes (`RESULTS.md`, `SUMMARY.md`, `STATUS`) were produced.

## Models Used (from transcript)
- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XEN-DEVEL-T1-LAB-20261222--/2026-12-22T17-22-19-554Z_01a29ec6-8321-7801-88e9-14da2d8d4822.jsonl`.
- All steps in this lane (reading `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md` and `r44` `tools/xenstored/{core.c,domain.c,posix.c}` + `xen/include/public/xen.h`, verifying `aws` lab capacity and booting `XEN-T1-xen44-rel`, running normal-use and `DOMID_IDLE` controls, running 4 fresh-boot `DOMID_ANY` reproductions across CLI and `libxenstore`, disassembling `/usr/sbin/xenstored` at `0xd3d3`, stopping and removing the VM, and writing `RESULTS.md`, `SUMMARY.md`, and `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; 100% of assistant messages on this model, zero refusal fallbacks).

## Artifacts in `R/XEN-DEVEL-T1-LAB-20261222/`
- `RESULTS.md`
- `SUMMARY.md`
- `STATUS` (`done: T1 VERIFIED`)
- `scripts/run_t1_in_dom0.sh`
- `scripts/t1_domid_any_client.c`
- `logs/env-and-versions.log`
- `logs/run1-cli-plain.log`
- `logs/run2-cli-plain.log`
- `logs/run3-cli-plain.log`
- `logs/run4-libxenstore.log`
- `logs/xenstored-symbol-check.log`
- `logs/xenlab-XEN-T1-xen44-rel-info.txt`
- `logs/xenlab-XEN-T1-xen44-rel-boot.txt`
- `logs/xenlab-XEN-T1-xen44-rel-dmesg.log`
- `logs/xenlab-XEN-T1-xen44-rel-serial.log`
- `logs/xenlab-cleanup-list-running.log`
