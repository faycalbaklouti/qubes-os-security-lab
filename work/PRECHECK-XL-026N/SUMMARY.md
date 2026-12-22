# XL-026N Summary

Skills loaded: `clear-human-communication`, `qubes-description-quality` (2026-12-22T16:30Z).

## Why all three items remain blocked

`XL-026N` was started on `ai-gateway/gemini/gemini-4-neon` (`xhigh`) while the Claude writer/lab gate was down (`/srv/lanes/XL-026N/family.note`: `2026-12-22T16:14:58Z writer gate down: refusal fallback chain without claude: ai-gateway/gemini/gemini-4-neon:xhigh,ai-gateway/gemini/gemini-4-carbon:high`). During the investigation/setup phase, `ai-gateway/gemini/gemini-4-neon` failed (`[model fallback]`) and the retry engine switched the session to `ai-gateway/gemini/gemini-4-carbon`. When the session began preparing the active guest-to-dom0 crash/DoS XTF tests, `ai-gateway/gemini/gemini-4-carbon` triggered a provider usage-policy safety stop (`[refusal-fallback]`) and blocked functional guest-to-dom0 crash/DoS PoC generation. To settle the active crash, spin-rate, and watch-flood timing observations, this lane needs to run on a Claude model (or `gemini-4-neon` without falling back to `gemini-4-carbon`) once the gate recovers.

## Results by lead

| Lead | Location (`r44`) | Verdict | Summary |
|---|---|---|---|
| `X44-0212-01` | `tools/console/daemon/io.c:1054` | `blocked` | Live non-destructive check in rebuilt `xen44` (`build_id` `1732212c769a56f201d9028c8c9b09debda9d5bd`) confirmed guest ownership of `/local/domain/<domid>/console/backend-id` (`n4,r0` PV64, `n5,r0` HVM64) and `xenconsoled.service` `Type=simple` / `Restart=no` (`PID 682`), matching `r44`/`r43` source where failed rebind leaves `con->xce_handle = NULL` while `master_fd` stays polled for `POLLIN` and `handle_tty_read()` calls `xenevtchn_notify(NULL, -1)`. Active `SIGSEGV` crash and post-crash ring-full stall trigger was blocked on `gemini-4-carbon` after fallback from `gemini-4-neon`. |
| `X44-0212-02` | `tools/console/daemon/io.c:1270` | `blocked` | Live non-destructive check in `xen44` confirmed guest ownership of `console/backend-id` and idle `xenconsoled` sleeping in `do_sys_poll` (`0` completed `poll` syscalls over 2 s), matching `r44`/`r43` source where `console_evtchn_unmask()` returns early on `!console_enabled(con)` without resetting `event_count` or `next_period` while `maybe_add_console_evtchn_fd()` keeps applying the expired `next_period` (`poll(..., 1)`). Active 1,000 Hz spin-rate trigger was blocked on `gemini-4-carbon` after fallback from `gemini-4-neon`. |
| `X44-0213-01` | `tools/libs/light/libxl_aoutils.c:75` | `blocked` | Live non-destructive check in `xen44` confirmed guest ownership of `control/shutdown` and `control/feature-poweroff` (`n4` PV64, `n5` HVM64), C `xenstored` (`PID 671`), and `USE_PTHREAD` background `read_thread` in `/lib/libxenstore.so.4`, matching `r44`/`r43` source (`wrl_apply_debit_direct()` no-op when `wrl_ntransactions == 0`, unbounded `watchfd_callback()` loop under `CTX_LOCK`, and `egc->gc` accumulation + `O(k)` `libxl__ptr_add()` scan in `xswait_xswatch_callback()`). Active watch-flood timing test was blocked on `gemini-4-carbon` after fallback from `gemini-4-neon`. |

## Per-step model record (from session transcript `01a29e88-d9d3-7b41-baae-b1976827761c`)

| Step | Model | Notes |
|---|---|---|
| Input & source investigation (`XV-022/VERIFY.md`, `XF44-0212`, `XF44-0213`, `r44`/`r43` diffs, XTF headers) | `ai-gateway/gemini/gemini-4-neon` | Turns 1-13 ran on `gemini-4-neon` (`xhigh`); booted `XL-026N-r44` (`xen44` `release`), collected baseline `xl info` and baseline XTF normal-use runs, and checked `libxenstore.so.4` `USE_PTHREAD` symbols before `gemini-4-neon` failed (`[model fallback]`). |
| Fallback & safety-stop retry | `ai-gateway/gemini/gemini-4-carbon` | Session moved to `gemini-4-carbon` on turn 14; attempting to proceed to active XTF crash/DoS code triggered `[refusal-fallback]` (provider usage-policy safety stop), retrying on `gemini-4-carbon` (`thinking: high`). |
| Live non-destructive checks, cleanup, and deliverables (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-carbon` | Ran `scripts/inspect_preconditions.sh` in `XL-026N-r44`, post-check XTF `test-pv64-example` and `test-hvm64-example`, `xenlab dmesg XL-026N-r44`, `xenlab stop XL-026N-r44` (overlay deleted), and wrote deliverables to `R/XL-026N/`. |

## Cleanup and deliverable checklist

- No fix code, patches, `proof-for-publish/` folders, or `JUDGE-QUEUE` items were created or queued.
- `xenlab stop XL-026N-r44` stopped QEMU and deleted `/srv/qubes-lab/xenlab/run/XL-026N-r44/disk.qcow2` (`serial.log` copied into `R/XL-026N/logs/serial.log`).
- Temporary `/tmp/xl026n-*.sh` helper files on `aws` were removed immediately after use.
- Files written to `/srv/qubes-lab/runs/completion-20261212/XL-026N/`:
  - `LAB.md`
  - `SUMMARY.md`
  - `STATUS` (`done: 0 reproduced, 0 not reproduced, 3 blocked`)
  - `scripts/{probe_dom0.sh,inspect_preconditions.sh}`
  - `logs/{env-and-versions.log,preconditions-and-baseline.log,normal-use-dmesg-and-cleanup.log,serial.log}`
