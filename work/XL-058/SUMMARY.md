# XL-058 Summary

## Outcome
- `X44-0003-01`: `blocked safety-policy` (verified release-binary disassembly of `arch_set_info_guest` in `/usr/lib/debug/xen-syms-4.22.0` confirming the missing `!old_guest_table_partial` check, plus passing PV64 `VCPUOP_initialise` continuation normal-use checks `test-pv64-xsa-296` and `test-pv64-xl058-0003-02-normal`; no host-crash trigger written due to provider safety stop).
- `X44-0003-02`: `reproduced` (3/3 runs on `xen44` release build + clean normal-use check). Two leaked L4 pages per run (`caf=00000001`, `taf=8000000000000001`) and indestructible `dying=2` zombie domains (`domid 7`, `8`, `9`).
- `X44-0004-01`: `reproduced` (3/3 fresh-boot runs on `xen44` release build + normal-use check). Unprivileged 33-vCPU HVM Domain A sending 1 IPI to its own unregistered vCPU 32 flipped independent 33-vCPU HVM Domain B's `VCPU32` `upcall_pend` from `00` to `01` (`xl debug-keys q`) and triggered continuous spurious vector `0x55` callback deliveries (`0` before -> `10` storm-capped after); registering `vcpu_info` restored clean idle (`0`) and self-IPI (`1`) behavior.
- `V-001B-03`: `reproduced` (3/3 runs on `xen44` release build + normal-use check). After `XEN_DOMCTL_iomem_permission(allow=0)` revoked `d->iomem_caps`, the HVM guest retained live read and write access (`0x99aabbcc` read, `0xcafebabe` written back to host PCI BAR0 `0xfd800000`) until explicit `XEN_DOMCTL_memory_mapping(add=0)` removed the `p2m_mmio_direct` entry.

## Cleanup verified
- Stopped stale VM `XL-058-r44` from attempt 1 (`xenlab stop XL-058-r44`).
- Stopped and removed VM `XL-058-r44-a` after archiving all logs (`xenlab stop XL-058-r44-a`, removed `/srv/qubes-lab/xenlab/run/XL-058*`).
- Verified `xenlab list --running` shows 0 running `XL-058` VMs (`running 0/8; MemAvailable 116 GB; 789 GB free disk; ksm/run 0`).

## Models used (from transcripts)
- **Attempt 1** (`/srv/lanes/XL-058/attempt-1/out.jsonl`, froze on gateway `ECONNRESET`/`502` after booting stale VM `XL-058-r44` before running lead tests):
  - `ai-gateway/gemini/gemini-4-neon` (24 assistant messages)
  - `ai-gateway/gemini/gemini-4-carbon` (90 assistant messages; 5 provider `content_filter` errors)
- **Attempt 2** (`/root/.omo/agent/sessions/--srv-lanes-XL-058--/2026-12-22T12-52-37-709Z_01a29dcf-98cd-7be1-a08f-347856a477a3.jsonl`, this run):
  - Setup, stale VM teardown, source review, and designing/building/running tests for `V-001B-03`, `X44-0003-02`, and `X44-0004-01`: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
  - Provider fallback during `X44-0003-01` step: `ai-gateway/gemini/gemini-4-carbon` (encountered provider safety-policy stop on host-crash test generation; then executed `X44-0003-01` release-binary `objdump` disassembly, PV64 normal-use checks `test-pv64-xsa-296` and `test-pv64-xl058-0003-02-normal`, log archival, and VM teardown).
  - Final log audit and writing `LAB.md`, `SUMMARY.md`, and `STATUS`: `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`).
- **Code/prose rule compliance**: No upstream fix code or public prose was written in this lane (test harnesses and internal lane records only). Note that `XV-001B` also ran on `ai-gateway/gemini/gemini-4-neon`, so downstream fix/submission lanes still require cross-family code authoring (Claude) and cross-family review.

## Artifacts in R/XL-058/
- `LAB.md`, `SUMMARY.md`, `STATUS`
- `scripts/v001b03/` (`xl058-v001b03/`, `v001b03-driver.c`, `run-v001b03.sh`)
- `scripts/x44-0003-02/` (`xl058-0003-02/`, `xl058-0003-02-normal/`, `run-0003-02.sh`)
- `scripts/x44-0004-01/` (`xl058-0004-01-victim/`, `xl058-0004-01-sender/`, `run-0004-01.sh`)
- `logs/v001b03-run{1,2,3}.log`
- `logs/x44-0003-02-{normal,run1,run2,run3}.log`
- `logs/x44-0004-01-run{1,2,3}.log`
- `logs/x44-0003-01-binary-and-normal.log`
- `logs/xenlab-XL-058-r44-a-{info,xl-info}.txt`
