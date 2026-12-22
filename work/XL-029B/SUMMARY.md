# XL-029B Summary

Live lab verification of the four `needs-lab` `libxl` leads from `XV-024/VERIFY.md` (`X44-0226-02`, `X44-0226-04`, `X44-0229-01`, `X44-0231-01`) on `r44` (`xen44 release`, Xen `4.22.0`) and `r43` (`xen43 release`, Xen `4.19.6`, plus bare-metal Qubes OS 4.3.2 `perf2bm` `xen-hypervisor-4.19.6-9.fc41` for `X44-0226-02`). No fix code, public prose, judge queue item, push, post, or Matrix message was produced.

## Results

| Lead | Verdict | Primary decisive observation | Coverage |
|---|---|---|---|
| `X44-0226-02` | reproduced | On bare-metal Qubes 4.3.2 (`perf2bm`, stock `XTL_INFO`, CPU 0 matching `evtchn:python3` IRQ), 75 s `EVTCHNOP_send` spin held `evtchn_fd_callback()` past the 60 s `guest_timeout` for `75.000 s` (`t2_block_s=16.397 s`), `75.000 s` (`t2_block_s=72.000 s`, zero breakouts), and `60.877 s` (`t2_block_s=0.749 s`). On `r44` (`xen44`), co-located on the live `evtchn` IRQ CPU (`CPU2`), 3/3 PV64 runs exceeded 60 s (`60.484 s`, `74.131 s`, `60.109 s`) with `gdb` in `xenevtchn_unmask <- libxl__ev_evtchn_wait <- domain_suspend_common_wait_guest_evtchn <- evtchn_fd_callback` at `99.8%` CPU. | `r44` (3x + variations), bare-metal `r43` `perf2bm` (6x) |
| `X44-0226-04` | reproduced | Persistent `libxl_ctx` leaked +1 open `/run/xen/suspend-evtchn-<domid>.lock` FD and +1 dom0 event channel (`xl debug-keys e`) per cycle: 5x suspend/resume leaked 5 FDs and 5 `s=3` ports (`4 -> 9`, total `55 -> 60`), blocking a second process on `fcntl F_SETLK` (`rc=-3`); reused port failed cycle 2 (`rc=-3`). 10x autonomous guest-initiated `SHUTDOWN_soft_reset` cycles leaked 10 FDs and 10 `s=2` ports (total `55 -> 65`) at `9.54-9.64 Hz` (`r44`) and `15.87 Hz` (`r43`). | `r44` (3x Part A + 3x Part B), `r43` (parity) |
| `X44-0229-01` | reproduced | Plain 1:1 guest `XS_WRITE("control/shutdown", "suspend")` stalled `watchfd_callback()` far past the 60 s `xswait` timeout (`r44`: `300.877 s` / `t2_block_s=297.860 s` / `VmRSS +83.7 MiB` on 75 s flood; `70.860 s` and `74.279 s` on 35 s flood; `r43`: `74.097 s`), unmodified `xl shutdown -F` stalled `76.716 s` (`VmRSS 41.5 MiB`), and a PVH driver domain rewriting `backend/vif/<cid>/<devid>/state="1"` for 15 s stalled `libxl_device_nic_add()` past its 10 s timeout 3/3 times (`19.286 s`, `19.417 s`, `19.240 s`, `t2_block_s=17.24-17.41 s`, `VmRSS +9.2-9.5 MiB`). | `r44` (3x sync + pipe + `xl shutdown -F` + 3x driver-domain vif), `r43` (parity) |
| `X44-0231-01` | reproduced | Exact O(N^2) scaling (~4x per 2x input) in `libxl__ptr_add()`: a single 800 KB QMP message (`400,000` elements, within 1 MiB `QMP_MAX_SIZE_RX_BUF`, isolated from `V-024-01`) stalled `22.375 s`, `23.042 s`, `22.246 s` (`r44`) and `23.960 s` (`r43`) past the 10 s QMP timeout (`t2_block_s=21.95-23.66 s`, `VmRSS +20.1 MiB`); 1 MiB of 15-byte QMP events stalled `34.824 s`, `34.983 s`, `32.228 s` (`r44`) and `33.057 s` (`r43`, `t2_block_s=31.93-34.68 s`, `VmRSS +23.3-23.5 MiB`), with `gdb` inside `libxl__ptr_add`. | `r44` (sweep + 3x single-400k + 3x multi-1m), `r43` (sweep + parity) |

## Lab cleanup

- `XL-029B-r44` and `XL-029B-r43` stopped and overlays deleted via `xenlab stop` (`xenlab list --running` shows zero `XL-029B*` VMs).
- `perf2bm` scratch `/tmp/xl029b_bm` removed, test domains destroyed (`xl list` shows only `Domain-0`), and `/root/e2e/LOCK` confirmed `LOCK_FREE`.
- Raw logs (`21` files) and test sources (`21` files including `xtf_xl029b/{Makefile,main.c}`) saved under `/srv/qubes-lab/runs/completion-20261212/XL-029B/{logs,scripts}/`.

## Model record

Checked against this session's transcript (`PI_SESSION_FILE`):

| Step | Model |
|---|---|
| Reading inputs (`XV-024/VERIFY.md`, `VARIANTS.md`, `XF44-{0226,0229,0231}/FINDINGS.md`, `r43`/`r44` source, duplicate check) | `ai-gateway/gemini/gemini-4-neon` |
| Designing and writing lab test harnesses and XTF guest (`scripts/*`, test code only, no fix code) | `ai-gateway/gemini/gemini-4-neon` |
| Executing live lab tests on `XL-029B-r44`, `XL-029B-r43`, and `perf2bm`, and cleaning up all lab resources | `ai-gateway/gemini/gemini-4-neon` |
| Writing internal lane notes (`LAB.md`, `SUMMARY.md`, `STATUS`) | `ai-gateway/gemini/gemini-4-neon` |

All assistant turns in this session ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`); no refusal-fallback model answered any turn.
