# EXP-U62-01: `qui/updater` on `main` crashes on a 64 KiB output line from `qubes-vm-update` (`[bug:low]`, tracker-only)

## Summary

The Qubes Update GUI on `qubes-desktop-linux-manager` `main` (`364dc8a94d3d`) crashes its update task when any updated qube emits a single output line of at least 65,536 minus prefix bytes (for example, 65,536 bytes). The window stays stuck on "Update in progress..." with **Next** disabled even after the child `qubes-vm-update` finishes.

`ProgressPage.do_update_selected()` (`qui/updater/progress_page.py:224-239`) launches `qubes-vm-update` via `asyncio.create_subprocess_exec(..., stdout=asyncio.subprocess.PIPE, stderr=asyncio.subprocess.PIPE)` with Python's default 64 KiB (`65536`-byte) `StreamReader` limit, and `read_stdouts()` (`:293`) calls `await proc.stdout.readline()`. Meanwhile, `QubeConnection.MAX_LINE_BYTES` on `qubes-core-admin-linux` `main` (`f2120f69f8fa`, commit `5072bfb`) is `64 * 1024` (`65536`) bytes, and `FormatedLine` prepends `<qube>:out: ` (7 to 38 bytes) plus `\n` before writing to stdout (up to 65,574 bytes). On `release4.3` (`qubes-core-dom0-linux-4.3.26`), `qube_connection.py` has no line cap at all.

When a line exceeds 65,536 bytes on the pipe, `StreamReader.readline()` raises `ValueError: Separator is found, but chunk is longer than limit` (wrapping `asyncio.LimitOverrunError`). Neither `read_stdouts()`, `do_update_selected()`, `update_selected()`, nor `perform_update()` catches `ValueError`, so `self.update_task` dies before setting "Update finished", enabling **Next**, or running `after_update_callback()`.

## Threat-model classification

- **Kind and priority:** `[bug:low]` (non-security reliability regression on `main`, tracker-only under the 14 Dec non-security stop rule).
- **Why not security:** Denial of service / UI freeze only. No confidentiality, integrity, or isolation boundary is crossed, and a compromised StandaloneVM or TemplateVM selected for update can already stall a batch by sleeping inside its agent.
- **Affected branches:** `QubesOS/qubes-desktop-linux-manager` `main` (`364dc8a94d3d`, introduced by `5bcf944` "updater: migration to asyncio"). `release4.3` (`abed786495fb`, shipped `4.3.26`) uses synchronous `subprocess.Popen` + `proc.stdout.readline()` and is not affected.

## Duplicate check

Checked `/srv/qubes-lab/tracker/docs/submissions.md`, `advisories/`, `proofs/`, `JUDGE-QUEUE/`, `GITHUB-SNAPSHOT/`, and QubesOS GitHub search (`org:QubesOS LimitOverrunError OR read_stdouts OR MAX_LINE_BYTES`). `EXP-U5-02` / `qubes-core-admin#1022` is a separate `LimitOverrunError` in `qubesadmin.events.EventsDispatcher`. No existing issue or PR covers `qui/updater/progress_page.py` `readline()`.

## Live bare-metal verification (three arms)

- **Environment:** Bare-metal Qubes OS 4.3.2 `perf2bm`, `boot_id=2b9452b8-8c8e-474c-81a2-e988c10e27da`, KSM off (`0`), Xen `4.19.6`, dom0 kernel `6.18.64-1.qubes.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41` (`rpm -V` clean), `qubes-desktop-linux-manager-4.3.26-1.fc41` (`rpm -V` clean). `main` checkouts (`qubes-desktop-linux-manager` `364dc8a94d3d`, `qubes-core-admin-linux` `f2120f69f8fa`, `qubes-core-admin-client` `1fa992e94c71`) ran via `PYTHONPATH` and wrapper `PATH` without modifying installed RPMs.
- **Setup:** Throwaway StandaloneVM `e2e-exp-u62-sa` (sending one 65,536-byte ASCII line on stdout, then `100.0` on stderr) and throwaway TemplateVM `e2e-exp-u62-tmpl` (sending two short benign lines and `100.0`), updated together via `qubes-update-gui --targets e2e-exp-u62-sa,e2e-exp-u62-tmpl --force-update` on real Xorg display `:0`.

| Arm | Code | Live `:0` GUI window | `ProgressPage.do_update_selected()` result |
|---|---|---|---|
| Arm 1: stock `main` | `dlm 364dc8a` + `cal f2120f69` | Stuck on "Update in progress..." at `75%`, **Next** disabled (`poc/05-gui-main-longline-64k-before.png`) | `ValueError: Separator is found, but chunk is longer than limit` at `progress_page.py:295` |
| Arm 2: diagnostic prototype | `_readline_limited` + `cal f2120f69` | Reaches "Update finished" at `100%`, **Next** enabled (`poc/06-gui-main-longline-64k-proto-fixed.png`) | `retcode=0`, both rows `Updated successfully`, `tmpl` details clean |
| Arm 2b: regression with stock 4.3.26 `qubes-vm-update` + 100 KB line | `_readline_limited` + stock `4.3.26` | N/A (direct asyncio run) | `retcode=0`, both rows `Updated successfully`, `tmpl` details clean |
| Arm 3: reverted `main` | `dlm 364dc8a` + `cal f2120f69` | Stuck on "Update in progress..." at `75%`, **Next** disabled (`poc/08-gui-main-longline-64k-reverted.png`) | `ValueError: Separator is found, but chunk is longer than limit` at `progress_page.py:295` |

## Evidence files

- `poc/3arm-do-update-selected.log`
- `poc/05-gui-main-longline-64k-before.png`
- `poc/06-gui-main-longline-64k-proto-fixed.png`
- `poc/08-gui-main-longline-64k-reverted.png`
- `patch/PATCH-SPEC.md` (specification for Claude Fable 5.2 writer; no submitted patch written in this Gemini lane)
