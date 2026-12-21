# XL-017 summary

Live lab verification of Xen per-file review lead `X44-0122-04` (`xen/arch/x86/mm/p2m-pod.c:679-682`, from `XV-013/VERIFY.md` and `XF44-0122/FINDINGS.md`). This lane wrote no fix and queued no submission items.

## Outcome

- `X44-0122-04`: **reproduced** on both `r44` (Xen 4.22.0 release and debug, PVH and HVM, via `xenlab` on `aws`, with `xentrace`/`xenalyze` confirmation) and `r43` (KSM-free bare-metal Qubes OS 4.3.2 `perf2bm`, `xen-hypervisor-4.19.6-9.fc41`, 256 MiB to 24 GiB).
- On bare-metal `perf2bm` (Intel Xeon E-2386G @ 3.50 GHz, KSM=0), a single 4 KiB `XENMEM_decrease_reservation` call drained the full PoD cache without preemption (`rdi_out=0x1`, zero continuations), locking out a co-pinned vCPU on pCPU 2 for the entire hypercall duration:
  - Control (4 GiB, no gap): `0.009 ms` (probe max `1.322 ms`)
  - 4 GiB (3 runs): `91.947–92.098 ms` (probe `91.941–92.088 ms`, `1,047,552` pages); `pop_dec` 4 GiB: `91.943 ms`
  - 8 GiB (3 runs): `181.069–181.399 ms` (probe `181.063–181.559 ms`, `2,096,128` pages)
  - 16 GiB (3 runs): `343.206–343.489 ms` (probe `343.198–343.650 ms`, `4,193,280` pages)
  - 24 GiB (1 run): `504.895 ms` (probe `505.053 ms`, `6,290,432` pages — 24x XSA-27's 262,144-page bound)
- On `xen44` release (nested Xen 4.22.0, KSM=0), 4 GiB PVH reproduced 3/3 (`100.330–100.900 ms`, probe `100.456–101.002 ms`) and 4 GiB HVM with QEMU device model reproduced 1/1 (`101.318 ms`, probe `101.576 ms`). On `xen44` debug, `xentrace`/`xenalyze` recorded `decrease_reservation d1 o0 g 80200` followed by `56,475.933 us` uninterrupted execution on pCPU 2 (`d2v0` runnable `56,416.570 us` vs `1000.0 us` slice).
- Gap-opening paths empirically verified: `GNTTABOP_map_grant_ref` (self-grant with 1 pinned keepalive handle) works unconditionally on default PoD HVM/PVH guests with zero extra RAM; `XENMEM_populate_physmap` works when `d->max_pages` is raised to `maxmem` (capped at `242` pages under bare `xl create` defaults); `XENMEM_exchange` fails `-EOPNOTSUPP` (`-95`) via `steal_page()` (`xen/arch/x86/mm.c:4391`); `XENMEM_add_to_physmap(XENMAPSPACE_gmfn)` demand-populates first and does not open a gap.

## Models, Hosts, and Cleanup

Model record from `/srv/lanes/XL-017/out.jsonl` (`message_end` assistant messages: 69+ `ai-gateway/gemini/gemini-4-neon`, 8 `ai-gateway/gemini/gemini-4-carbon`, 2 `ai-gateway-anthropic/claude-opus-5-5` during transient API fallbacks):

| Step | Model(s) |
|---|---|
| Reading XV-013 `VERIFY.md`, XF44-0122 `FINDINGS.md`, `xenlab`/`xenwave` docs, and `r44`/`r43` Xen source | `ai-gateway/gemini/gemini-4-neon` |
| Grant-table/E820/xenstore header review during transient API fallback | `ai-gateway/gemini/gemini-4-carbon`, `ai-gateway-anthropic/claude-opus-5-5` |
| XTF test harness (`xl017-pod-bench`, `xl017-sched-probe`, `run_pod_test.sh`) authoring (internal test harness, no fix code) | `ai-gateway/gemini/gemini-4-neon` |
| Live lab runs (`xen44` release/debug + `xentrace`, bare-metal `perf2bm` `r43`), cleanup, `LAB.md`, `SUMMARY.md`, `STATUS` | `ai-gateway/gemini/gemini-4-neon` |

Hosts:
- `aws2` (`qubes-lab-aws2`, `boot_id`: `e8ad5338-df7d-4ce8-b79d-67546ebeb636`) — source reading and orchestration
- `aws` (`boot_id`: `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`, KSM `0`) — `xenlab` nested VMs `XL-017-r44` (release `e6f81dfc-b678-460a-be1b-100d1d12574d`, debug `ce6c23fe-a290-436e-aab0-e611000593b4`) and `XL-017-trc` (debug `c029b968-90ca-478a-8c49-617db7c00b93`); both stopped and overlays deleted
- `perf2bm` (`dom0`, `boot_id`: `e9a577f1-113b-43c8-89f9-a1968ce39ff8`, KSM `0`, `xen-hypervisor-4.19.6-9.fc41.x86_64`) — bare-metal timing under `/root/e2e/LOCK`; all scratch files and test domains removed, `Domain-0` only, lock released

Files in `R/XL-017/`: `LAB.md`, `SUMMARY.md`, `STATUS`, `logs/` (`perf2bm-r43-part1.log`, `perf2bm-r43-part2.log`, `xen44-release.log`, `xen44-debug.log`, `xen44-debug-trace.log`, `xen44-debug-xentrace.log`, `serial/`), `scripts/` (`xl017-pod-bench/`, `xl017-sched-probe/`, `run_pod_test.sh`).
