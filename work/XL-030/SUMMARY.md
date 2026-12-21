# XL-030 Summary

Skills loaded: `clear-human-communication`, `qubes-description-quality` (2026-12-21T15:08Z).

## Results by lead

| Lead | Location (`r44` / `r43`) | Verdict | Summary |
|---|---|---|---|
| `V-024-01` | `tools/libs/light/libxl_qmp.c:1590` / `:1516` | `reproduced` | Reproduced 3/3 on both `xen44 release` (`4.22.0`) and `xen43 release` (`4.19.6-9`) in KSM-free `xenlab` VMs. Streaming 15-byte `{"event":"X"}\r\n` messages for 20 s kept `qmp_ev_callback_readable()` in its `while (1)` `read()` loop past the 10 s `LIBXL_QMP_CMD_TIMEOUT` (`20.48-20.95 s` vs `10.00-10.01 s` silent control), blocked a second thread on the shared `libxl_ctx` (`CTX_LOCK`) for `18.48-18.95 s` (vs `0.000 s` control), grew `VmRSS` by `+15.7-16.2 MiB` for ~780-810 KiB of events, degraded throughput ~10x via `libxl__ptr_add` (`X44-0231-01`), and reproduced identically on unmodified `xl -vvv list -l` and in `qmp_state_connecting` before any QMP greeting. `strace` confirmed 87 (`r44`) and 88 (`r43`) consecutive non-`EAGAIN` `read()` calls over 15.6 s with 0 intervening `poll()` calls. |

## Per-step model record (from session transcript)

Verified from `/root/.omo/agent/sessions/--srv-lanes-XL-030--/2026-12-21T15-04-09-577Z_01a29921-a869-71d1-80bb-d27f635d046c.jsonl`: 100% of assistant turns ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), with zero model fallbacks or refusals.

| Step | Model | Notes |
|---|---|---|
| Lead and source review (`XV-024/VARIANTS.md`, `VERIFY.md`, `r44`/`r43` `libxl_qmp.c`, `libxl_domain.c`, `libxl_json.c`, `libxl_event.c`, `libxl_internal.c`) | `ai-gateway/gemini/gemini-4-neon` | Verified exact code paths, line numbers, Qubes patch delta, and `libyajl` linkage on `r44`, `r43`, and read-only Qubes OS 4.3.2 reference. |
| Test harness authoring (`scripts/mock_qmp_server.py`, `scripts/test_qmp_ctxlock.c`, `scripts/run_v024_01.sh`, `scripts/strace_qmp_loop.sh`, `scripts/probe_env.sh`) | `ai-gateway/gemini/gemini-4-neon` | Test-only code; no fix code written. |
| Live lab execution (`XL-030-r44` and `XL-030-r43` in `xenlab`) | `ai-gateway/gemini/gemini-4-neon` | Ran normal-use HVM64 + real QEMU checks, normal/silent controls, 3x 20 s event-stream runs, `gdb` stack traces at `t=13 s`, unmodified `xl` CLI test, pre-greeting state test, and `strace` syscall verification on both `r44` and `r43`. |
| Cleanup and lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` | Stopped `XL-030-r44` and `XL-030-r43` (overlays deleted), verified zero running `XL-030` VMs or processes, archived all raw logs and scripts to `R/XL-030/`. |

## Cleanup and deliverables verification

- No fix code, patches, `proof-for-publish/` folders, or `JUDGE-QUEUE` items were created or queued.
- Both `XL-030-r44` and `XL-030-r43` were stopped via `xenlab stop`; `xenlab list` shows both `stopped`, both `disk.qcow2` overlays are deleted, and `ps -ef` confirms zero `XL-030` processes remain (`logs/cleanup-and-ref.log`).
- No bare-metal host state or `/root/e2e/LOCK` was modified (read-only `rpm -q` / `ldd` check only).
- Deliverables written to `/srv/qubes-lab/runs/completion-20261212/XL-030/`:
  - `LAB.md`
  - `SUMMARY.md`
  - `STATUS` (`done: 1 reproduced, 0 not reproduced, 0 blocked`)
  - `scripts/{probe_env.sh,mock_qmp_server.py,test_qmp_ctxlock.c,run_v024_01.sh,strace_qmp_loop.sh}`
  - `logs/{r44-env-probe.log,r44-run-full.log,r44-strace-summary.log,r44-xl-dmesg.log,r44-serial.log,r43-run-full.log,r43-strace-summary.log,r43-xl-dmesg.log,r43-serial.log,cleanup-and-ref.log}` and per-case raw logs under `logs/r44/` and `logs/r43/`.
