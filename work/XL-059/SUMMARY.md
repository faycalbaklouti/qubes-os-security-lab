# XL-059 Summary

## Lead verdict

| Lead | Tree(s) tested | Verdict | Evidence tier | Notes |
|---|---|---|---|---|
| `V-001B-04` (`xen/common/event_2l.c:37,64`) | `r44` (`xen44` release, Xen 4.22.0-1) and `r43` (`xen43` release, Xen 4.19.6-9) | **reproduced** | Live nested Xen (`xenlab`, KSM off) on stock unmodified release hypervisors (3/3 clean boots per tree + PV64->HVM64, PVH64->PVH64, PVH32->PVH32 variations + normal-use controls), plus secondary read-only diagnostic `printk` trace on both trees | Both `evtchn_2l_set_pending()` (word 0) and `evtchn_2l_unmask()` (word 2, with masked-send negative control) mutate host-global `dummy_vcpu_info.evtchn_pending_sel` across domains for unregistered vCPUs `>= 32`, persist after domain destruction, and suppress `vcpu_mark_events_pending()` for subsequent domains' unregistered vCPUs `>= 32` in the same selector word. Registered-`vcpu_info` normal-use controls passed 8/8 runs. |

## Cleanup verification

- `XL-059-r44` stopped and overlay deleted (`xenlab stop XL-059-r44`).
- `XL-059-r43` stopped and overlay deleted (`xenlab stop XL-059-r43`).
- Verified via `xenlab list --running`: 0 VMs from `XL-059` running.
- No fix code was written, no `JUDGE-QUEUE` items were created, and no bare-metal hosts were modified.

## Models used (from this session transcript)

- Lead triage, source inspection (`xen/common/event_2l.c`, `xen/common/domain.c`, `xen/common/event_channel.c`, `xen/arch/x86/domain.c`, `xen/arch/x86/hvm/{irq,vlapic,hvm,domain}.c`), XTF API inspection, and initial test design (assistant turns 1-45): `ai-gateway/gemini/gemini-4-neon` (turns 46-50 errored and triggered provider fallback).
- XTF test harness authoring (`scripts/xtf-tests/{xl059-doma,xl059-domb,xl059-ctrl}`), initial `XL-059-r44` start/compilation, and first `run_dom0_suite.sh` harness pass (assistant turns 51-63, with turn 59 and turn 64 erroring): `ai-gateway/gemini/gemini-4-carbon`.
- `xenstore-chmod` and missing-key harness fix, all verified `xen44` and `xen43` 3/3 stock clean-boot runs, PV64/PVH64/PVH32 variations, read-only diagnostic `printk` trace builds and runs (`scripts/xl059-event2l-ro-trace.patch`), `xenlab` VM cleanup, and deliverable writing (`LAB.md`, `SUMMARY.md`, `STATUS`) (assistant turns 65 onward): `ai-gateway/gemini/gemini-4-neon`.
- No fix code or public prose was written in this lane (internal lab test harness and internal lane notes only).
