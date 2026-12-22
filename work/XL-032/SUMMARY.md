# XL-032 Summary

Skills loaded: `clear-human-communication`, `qubes-description-quality` (2026-12-21T15:30Z).

## Results by lead

| Lead | Location (`r44` / `r43`) | Verdict | Summary |
|---|---|---|---|
| `X44-0243-02` | `tools/libs/light/libxl_qmp.c:1569-1646` / `:1516-1593` | `reproduced` | Reproduced 3/3 times on both exact `r44` tree (`xenlab XL-032-r44`, Xen `4.22.0`) and full nested Qubes OS 4.4.1 Rdevel (`virtxend` + `virsh` + `qubesd` + real HVM stubdom), plus live over cross-domain Xen vchan and dom0 `/usr/bin/vchan-socket-proxy`. Streaming `{"event":"X"}\r\n` starved the 10 s `LIBXL_QMP_CMD_TIMEOUT` / `pci_add_timeout` for the full stream plus socket drainage (`22.3-22.8 s` on 20 s `xenlab` runs; `24.8-25.2 s` direct and `32.6 s` over real vchan on 22 s Qubes R4.4 runs vs `10.0-10.4 s` silent controls), hung unrelated `virsh domstate` and `qubesd` (`qvm-pause`) calls for `20.8-28.6 s` (vs `0.20 s` silent control), blocked Thread 2 on `CTX_LOCK` (`pthread_mutex_lock`) while `gdb` caught Thread 1 inside `libxl__ptr_add` <- `libxl__json_parse` <- `qmp_ev_fd_callback`, and grew `VmRSS` steadily (`+15.4-17.6 MiB` in `test_qmp_starve`; `63.3 -> 118.6 MiB` across runs in `virtxend`). Normal-use controls (real HVM64 XTF + QEMU and untouched Qubes `sys-net` PCI hot-attach) passed before and after. |

## Per-step model record (from session transcript)

Verified from `/root/.omo/agent/sessions/--srv-lanes-XL-032--/2026-12-21T15-25-32-618Z_01a29935-3c4a-706f-b204-0df02b5f8c7c.jsonl`: 100% of assistant turns (56/56 prior to final write) ran on `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`), with zero model fallbacks or refusals.

| Step | Model | Notes |
|---|---|---|
| Lead and source review (`XV-025/VERIFY.md`, `XF44-0243/FINDINGS.md`, `r44` `libxl_qmp.c`, `libxl_event.c`, `libxl_domain.c`, `libxl_pci.c`, `libxl_disk.c`, `xenlab/README.md`) | `ai-gateway/gemini/gemini-4-neon` | Verified exact code paths, line numbers, `LIBXL_QMP_CMD_TIMEOUT` callers, and Qubes R4.4 `virtxend`/`vchan-socket-proxy` setup. |
| Test harness authoring (`scripts/qmp_event_responder.py`, `scripts/test_qmp_starve.c`, `scripts/qubes_r44_test.py`) | `ai-gateway/gemini/gemini-4-neon` | Minimal observation-only test harnesses; no fix code written. |
| Live lab execution (`xenlab XL-032-r44` and nested Qubes OS 4.4.1 CoW overlay `XL-032`) | `ai-gateway/gemini/gemini-4-neon` | Ran normal-use controls, silent 10 s timeout controls, 3x direct QMP runs on both setups, `gdb` backtraces at `t=12 s`, unmodified `xl -vvv list -l`, and cross-domain Xen vchan + dom0 `vchan-socket-proxy` run from guest `work`. |
| Cleanup and lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` | Stopped `XL-032-r44` via `xenlab stop`, stopped Qubes R4.4 QEMU VM `XL-032`, deleted `/srv/e2e/XL-032`, verified backing disk `/srv/e2e/p855/vm/p855.qcow2` untouched, archived all raw logs and scripts to `R/XL-032/`. |

## Cleanup and deliverables verification

- No fix code, patches, `proof-for-publish/` folders, or `JUDGE-QUEUE` items were created or queued.
- `XL-032-r44` was stopped via `xenlab stop` (`xenlab list` shows `stopped`, overlay deleted).
- Nested Qubes OS 4.4.1 VM `XL-032` (`qemu-system-x86_64`, PID `2463167`) was stopped and `/srv/e2e/XL-032` (including `XL-032.qcow2`) was deleted.
- Read-only backing disk `/srv/e2e/p855/vm/p855.qcow2` verified unchanged (`2026-12-17 18:28:47.017404542 +0000`, `20840054784` bytes, mode `644`).
- `logs/cleanup.log` confirms zero running `XL-032` VMs or processes on `aws`.
- Deliverables written to `/srv/qubes-lab/runs/completion-20261212/XL-032/`:
  - `LAB.md`
  - `SUMMARY.md`
  - `STATUS` (`done: 1 reproduced, 0 not reproduced, 0 blocked`)
  - `scripts/{qmp_event_responder.py,test_qmp_starve.c,qubes_r44_test.py}`
  - `logs/cleanup.log`, `logs/r44/*`, `logs/qubes-r44/*`.
