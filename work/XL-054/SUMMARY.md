# XL-054 Summary

## Outcome

- **Lead tested:** `X44-0103-01` (`xen/common/event_channel.c:1688` in `r44`, `:1613` in `r43`) — unlocked `evtchn_fifo_destroy(d)` in `evtchn_destroy()` versus `evtchn_reset()` missing a `d->is_dying` check.
- **Verdict:** `LAB X44-0103-01: not-reproduced` under the Qubes OS / `libxl` toolstack (0 reproduced, 1 not reproduced, 0 blocked).
- **Key result:** Live testing on `xen44 debug` (Xen `4.22.0`) and `xen43 debug` (Xen `4.19.6`) confirmed all hypervisor-side preconditions (`XSM_TARGET` allows a target-linked PV64 stub domain to call `EVTCHNOP_reset` on a paused HVM target and returns `0`), while proving across 22 traced teardown trials (11 per tree: explicit `xl -vvv destroy`, pre-paused `xl pause` + `xl -vvv destroy`, and guest-initiated poweroff -> `xl` automatic destroy) that `libxl__domain_destroy()` always synchronously pauses the stub domain (`paused=1, running=0`) 2.64-4.90 ms before pausing the HVM guest and 6.06-10.93 ms before `xc_domain_destroy()` runs on the HVM guest. Read-only inspection on bare-metal Qubes OS 4.3.2 (`perf3bm`) confirmed `libvirt_driver_libxl.so` destroys domains exclusively via `libxl_domain_destroy()` and that `/local/domain/<hvm>/image/device-model-domid` has XenStore permissions `(n0,r<hvm>)`. Per `R/XV-011B/VERIFY.md`, because `libxl` always pauses the stub domain first, the overlap cannot occur with the Qubes toolstack and the hypervisor locking defect becomes a code-note.
- **No fix written.** No GitHub, Matrix, or mail actions taken.
- **Lab cleanup:** Both `xenlab` VMs (`XL-054-r44` and `XL-054-r43`) were stopped and their overlays removed (`xenlab list --running` shows zero `XL-054` VMs; `ps -ef | grep -i XL-054` shows none).

## Deliverables in `/srv/qubes-lab/runs/completion-20261212/XL-054/`

- `LAB.md`: full verdict, host/version/KSM records, commands, verbatim traces, normal-use baseline, and evidence tier.
- `scripts/`:
  - `xl054-target/{Makefile,main.c}`: minimal HVM64 XTF guest initializing 2 vCPU FIFO control blocks and 128 event-array pages (supporting normal-use, hold, and self-poweroff modes).
  - `xl054-stub/{Makefile,main.c}`: minimal PV64 XTF stub-role observer invoking `EVTCHNOP_reset` (single-shot precondition check and continuous loop mode).
  - `dom0/{set_target.c,trace_libxl.c,run_toolstack_obs.sh}`: `xc_domain_set_target` helper, `LD_PRELOAD` tracer for `xc_domain_pause` / `xc_domain_destroy`, and end-to-end observation runner.
- `logs/`:
  - `xen44-debug/`: `xenlab-info.txt`, `00-versions.txt`, `01-normal-baseline.txt`, `02-preconditions.txt`, `03-toolstack-trial{1..5}.txt`, `03-trace-trial{1..5}.txt`, `04-prepaused-trial{1..3}.txt`, `04-prepaused-trace-trial{1..3}.txt`, `05-poweroff-trial{1..3}.txt`, `05-poweroff-trace-trial{1..3}.txt`, `05-xl-fg-trial{1..3}.log`, `06-xl-dmesg-tail.txt`, `xenlab-dmesg.txt`.
  - `xen43-debug/`: identical complete log set for Xen `4.19.6` (`r43`).
  - `perf3bm-toolstack-check.txt`: read-only bare-metal Qubes OS 4.3.2 package versions, `libvirt_driver_libxl.so` symbol imports, and live XenStore `image/device-model-domid` permissions.
  - `env-xen44-debug.txt`: initial resumed environment snapshot on `XL-054-r44`.
- `SUMMARY.md` and `STATUS`.

## Models used (from transcripts)

This lane was configured on `ai-gateway/gemini/gemini-4-neon` (`xhigh`) and ran across three attempts (`attempt-1`, `attempt-2`, and the completed resumed session `2026-12-22T05-24-56-235Z_01a29c35-b92b-73fc-9378-c95aad2a24b2.jsonl`). No fix code or public prose was written.

| Step | Model(s) | Notes |
|---|---|---|
| Prior `attempt-1` (incomplete; ended idle without STATUS) | `ai-gateway/gemini/gemini-4-neon` | 2 tool-use turns, 25 stop turns; left no deliverables |
| Prior `attempt-2` (incomplete; ended after provider errors/content filters) | `ai-gateway/gemini/gemini-4-neon` (15 tool-use turns, 1 error), `ai-gateway/gemini/gemini-4-carbon` (7 tool-use turns, 1 error); error-only fallbacks on `ai-gateway-anthropic/claude-opus-5-5` (14 errors) and `anthropic/claude-opus-5-5` (5 errors) | Booted `XL-054-r44` (`xen44 debug`) and inspected XTF/libxl headers before ending without files in `R/XL-054/` |
| Resumed intake, resume-state check, `FINDINGS.md`/`VERIFY.md` review, and Xen/libxl source inspection | `ai-gateway/gemini/gemini-4-neon` | Checked `aws2`/`aws`, read `XV-011B/VERIFY.md`, `XF44-0103/FINDINGS.md`, `xen/common/event_channel.c`, `xen/common/event_fifo.c`, `xen/common/domain.c`, `libxl_domain.c`, `libxl_pci.c`, and recorded initial `XL-054-r44` versions/KSM |
| Additional `libxl` / Qubes `libvirt` / `libxl_pci.c` / XTF header audit (refusal/error fallback segment) | `ai-gateway/gemini/gemini-4-carbon` (8 tool-use turns, 1 error); `ai-gateway-anthropic/claude-opus-5-5` (1 error-only fallback turn) | Audited `xc_domain_destroy` callers, Qubes `libxl` patch list, `perf3bm` `libvirt_driver_libxl.so` imports, `libxl_pci.c` XenStore permissions, and XTF `xenbus.c` before session returned to `gemini-4-neon` |
| Test code authoring, builds, live lab execution on `XL-054-r44` and `XL-054-r43`, verification of all 22 trials, VM cleanup, and deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` | Wrote XTF observation tests (`xl054-target`, `xl054-stub`) and dom0 helpers (`set_target.c`, `trace_libxl.c`, `run_toolstack_obs.sh`), ran full suite on `xen44 debug` and `xen43 debug`, verified `perf3bm` read-only, stopped both VMs, and wrote all deliverables |
