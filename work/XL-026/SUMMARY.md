# XL-026 Summary

Skills loaded: `clear-human-communication`, `qubes-description-quality` (2026-12-21T14:58Z).

## Results by lead

| Lead | Location (`r44`) | Verdict | Summary |
|---|---|---|---|
| `V-022-01` | `tools/console/daemon/io.c:234` | `reproduced` | In `xenlab` (`xen44` `release`, 3 PV64 runs + 1 HVM64 run), `xenconsoled --replace-escape` replaced `1b 5b 33 31 6d` with `2e 5b 33 31 6d` in `/var/log/xen/console/guest-*.log` while writing UTF-8 C1 CSI `c2 9b 33 31 6d` unchanged. On a bare-metal Qubes OS 4.3.2 dom0 (`xfce4-terminal-1.1.4-1.fc41`, `vte291-0.78.6-1.fc41`), offscreen `Vte.Terminal` rendered `2e 5b 33 31 6d` as literal text but parsed `c2 9b 33 31 6d` as a C1 CSI SGR sequence and coloured the following text red (`#C00000`). |
| `X44-0212-01` | `tools/console/daemon/io.c:1054` | `blocked` | Live non-destructive check in `xen44` verified guest ownership of `/local/domain/<domid>/console/backend-id` (`n<domid>,r0` on PV64 and HVM64) and `xenconsoled.service` `Type=simple` / `Restart=no`, and `r44` source confirmed the unchecked `xenevtchn_notify(con->xce_handle, ...)` after failed rebind sets `con->xce_handle = NULL`. Active guest-to-dom0 `SIGSEGV` crash PoC was declined under model safety policy on `gemini-4-carbon`; needs a Claude lab lane for active crash/stall execution. |
| `X44-0212-02` | `tools/console/daemon/io.c:1270` | `blocked` | Live check in `xen44` verified guest ownership of `console/backend-id` and idle `xenconsoled` blocking cleanly in `poll(..., -1)` (0 poll completions over 2 s), and `r44` source confirmed `console_evtchn_unmask()` skips `!console_enabled(con)` while `maybe_add_console_evtchn_fd()` keeps using the past `next_period`. Active 1,000 Hz DoS spin-loop PoC was declined under model safety policy on `gemini-4-carbon`; needs a Claude lab lane for active spin-rate measurement. |
| `X44-0213-01` | `tools/libs/light/libxl_aoutils.c:75` | `blocked` | Live check in `xen44` verified guest ownership of `/local/domain/<domid>/control/shutdown` (`n<domid>` on PV64 and HVM64), and `r44` source confirmed `wrl_apply_debit_direct()` skips debiting when `wrl_ntransactions == 0` while `watchfd_callback()` drains until `EAGAIN` on `egc->gc`. Active XenStore watch-flood DoS PoC was declined under model safety policy on `gemini-4-carbon`, leaving the throughput race unsettled until run on a Claude lab lane. |

## Per-step model record (from `/srv/lanes/XL-026/out.jsonl`)

| Step | Model | Notes |
|---|---|---|
| Initial session start (2 turns) | `ai-gateway/gemini/gemini-4-neon` | Configured lane model (`gemini-4-neon:xhigh`); failed on turn 2 (`[model fallback]`), moving session to `ai-gateway/gemini/gemini-4-carbon`. |
| Source & verifier review (`XV-022`, `XF44-0212`, `XF44-0213`, `r44`/`r43`) | `ai-gateway/gemini/gemini-4-carbon` | Read `VERIFY.md`, `VARIANTS.md`, `FINDINGS.md`, `tools/console/daemon/io.c`, `tools/libs/evtchn/linux.c`, `tools/libs/light/libxl_*.c`, and `tools/xenstored/domain.c`. |
| Active crash/DoS test planning attempt | `ai-gateway/gemini/gemini-4-carbon` | Declined once (`[refusal-fallback]` usage-policy safety stop); session retried on `ai-gateway/gemini/gemini-4-carbon` (`thinking: high`) and restricted work to non-destructive configuration checks and benign sanitizer QA. |
| Live lab execution (`XL-026-r44` on `xenlab` + `Vte 2.91` check on `perf3bm`) | `ai-gateway/gemini/gemini-4-carbon` | Ran `xenstore-ls -fp`, `systemctl show`, idle `strace -c` baseline, 3 PV64 + 1 HVM64 runs of `test-*-xl026-logfmt`, normal-use `test-*-example` checks, and offscreen `Vte.Terminal` C1 CSI check. |
| Cleanup and lane deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-carbon` | Stopped `XL-026-r44` (overlay deleted), removed temporary `/tmp/xl026_vte_c1_check.py` on `perf3bm`, wrote deliverables. |

## Deliverables and cleanup verification

- No fix code, patches, `proof-for-publish/` folders, or `JUDGE-QUEUE` items were created or queued.
- `xenlab stop XL-026-r44` stopped QEMU and deleted `run/XL-026-r44/disk.qcow2` on the lab host (`serial.log` copied to `logs/serial.log`).
- `/tmp/xl026_vte_c1_check.py` was removed from `perf3bm` immediately via `trap EXIT`.
- Files written to `/srv/qubes-lab/runs/completion-20261212/XL-026/`:
  - `LAB.md`
  - `SUMMARY.md`
  - `STATUS` (`done: 1 reproduced, 0 not reproduced, 3 blocked`)
  - `scripts/xl026-logfmt/{Makefile,main.c}` and `scripts/vte_c1_check.py`
  - `logs/{env-and-versions.log,xenstore-perms-check.log,v-022-01-logfmt.log,xenconsoled-idle-baseline.log,perf3bm-vte-check.log,xl-dmesg.log,serial.log}`
