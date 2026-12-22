# XL-040 summary

Tested both leads from `XV-037` in live KSM-free Xen labs across r44 (Xen 4.22.0, release and debug) and r43 (Xen 4.19.6-9, release and debug) on three CPU models: nested Intel Xeon 6527P (`xenlab` on `aws`), bare-metal Intel Xeon E-2386G (`perf2bm`), and bare-metal AMD Ryzen 7 9700X Zen 5 (`amd1bm`). No fix was written and nothing was queued.

| Lead | Verdict | What the lab showed | Runs |
|---|---|---|---|
| `X44-0275-01` | `reproduced` | Physical `%dr6` is not reset on PV64 or Intel VMX (HVM64/PVH) switch-out. A PV64 receiver with inactive `DR7` taking a `#DB` receives stale `BD\|BT` (`0x0000a000`) on Intel (from PV64, HVM64, and PVH senders, exited or blocked) and on AMD Zen 5 (from PV64 senders on `TF`), and receives all six bits `B0..B3\|BD\|BT` (`0x0000a00f`) on AMD Zen 5 from a PV64 sender when taking `ICEBP`. On AMD SVM (`amd1bm`), PVH -> PV64 did not leak (`0x00000000`). All default-DR6 controls were clean (`0x00000000`). | 3/3 `xen44` release, 1/1 `xen44` debug, 3/3 `xen43` release, 1/1 `xen43` debug, 3/3 `perf2bm`, 3/3 `amd1bm` |
| `V-037-01` | `not-reproduced` | Presetting `DR6.B0` (or `B0\|B2\|B3\|BD\|BT`) with `DR0` set as an execute breakpoint did not trigger `"Hit instruction breakpoint in Xen context"`, `ASSERT_UNREACHABLE()` (on debug builds), or physical `DR7` clearing across data-write (`copy_to_guest`), data-read (`copy_from_guest`), or `MovSS+DR1+SYSCALL` Xen-context `#DB`s on any of the three CPUs. Preset `BD\|BT` survived into Xen's first `#DB` log (`dbg a002` / `dr6 ffffaff2` / `dbg a000`), proving physical `%dr6` held the preset while hardware cleared `B0..B3`. | Same 14 runs + 1 isolated un-ratelimited `amd1bm` `readbp` run |

## Notes for the orchestrator

- `X44-0275-01`: Confirmed across both r44 and r43, on both Intel (PV64/HVM64/PVH -> PV64) and AMD (PV64 -> PV64, including all 4 breakpoint bits on `ICEBP`, while AMD SVM PVH -> PV64 does not leak because SVM keeps guest DR6 in the VMCB). Commands for a fix lane to verify against are in `LAB.md`. Because this lane ran on Gemini, no fix code or user-facing text was written; a Claude writer lane is needed if a fix/report is pursued.
- `V-037-01`: Not reproduced on Intel Xeon 6527P, Intel Xeon E-2386G, or AMD Ryzen 7 9700X across write-bp, read-bp, and MovSS-deferred `#DB` triggers, including `CONFIG_DEBUG=y` builds on both r44 and r43. Also noted from `xen/arch/x86/x86_emulate/util-xen.c:192` that `write_debugreg(7, 0)` in `handle_DB()` only clears physical `%dr7` (not `v->arch.dr7`), so verification probed physical `DR7` directly in addition to checking `xl dmesg`.
- Duplicate check: No match for `X44-0275`, `V-037-01`, `activate_debugregs`, `handle_DB_IDT`, `vmx_save_dr`, or `"instruction breakpoint in Xen"` in `/srv/qubes-lab/tracker/docs/submissions.md` or `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/{items,claimed,done,held}/`.
- No text for posting or tracker publication was prepared, so `style-check` was not run.

## Lab resources

- On `aws` (`xenlab`): `/srv/qubes-lab/xenlab/images/xen44.qcow2` was absent after the new host bring-up (`xen43.qcow2` was built concurrently by another lane), so this lane ran `mkimage.sh xen44` (per `/srv/qubes-lab/xenlab/README.md`) to populate the shared `xen44.qcow2` base image and installed `socat` + `/usr/local/bin/xenlab`. Started and stopped `XL-040-r44` and `XL-040-r43` via `xenlab stop` (overlays deleted; serial logs retained in `/srv/qubes-lab/xenlab/run/XL-040-*`). Removed `/tmp/xl040-stage`, `/tmp/xl040-prep-xenlab.sh`, and `/tmp/xl040-build-xen44.sh`. Verified `xenlab list --running` shows zero `XL-040-*` VMs (`XL-036-r43` untouched).
- On `perf2bm` and `amd1bm`: Ran release-only XTF checks under `/root/e2e/LOCK` with zero package changes. Verified `xl list` shows only `Domain-0`, dom0 vCPU affinity is restored to `all / all`, and `/tmp/xl040-bm` and `/var/log/xen/console/guest-xl040-*` are removed.

## Models

From this lane's transcript (`/srv/lanes/XL-040/out.jsonl`, `message_end` events):

| Step | Model |
|---|---|
| Input reading, r44/r43 source inspection, xen44 base image build, XTF test harness authoring (internal test code only, no fix code), all 14 xenlab and bare-metal runs, cleanup, `LAB.md`, `SUMMARY.md`, `STATUS` | `ai-gateway/gemini/gemini-4-neon` (xhigh, 100% of assistant messages; zero fallbacks) |

No model from another family reviewed these lab results in this lane.
