# XL-034N Summary

## Outcome
- `X44-0254-01` (`tools/xenstored/hashtable.c:89`, `tools/xenstored/core.c:2312`): `reproduced` in 3/3 independent fresh-boot runs (`run1` baseline-first, `run2` collide-first, `run3` baseline-first) on the Qubes-patched `r44` Xen 4.22.0 release image (`xenlab` `xen44` release, stock C `xenstored` with default Qubes quotas, `ksm/run = 0` on both `aws` and dom0, `mem-merge=off`), with passing normal-use controls (`test-pv64-example` `SUCCESS`, dom0 `xenstore-write`/`read`/`rm`/`check` `OK`, untargeted `domB` `data/ctrl` `10000/10000` OK).
- Key observed slowdowns for 960 equal-length (1,854-byte) colliding vs non-colliding leaves created by an unprivileged PV64 guest (`994/1000` nodes, `1.86 MB` / `2.5 MiB` memory, zero quota errors):
  - `check_store()` (`xenstore-control check`, journal timestamps between `"Checking store ..."` and `"Checking store complete."`): **66.36 ms vs 9.60 ms (6.91x)** in run 1, **89.33 ms vs 7.74 ms (11.54x)** in run 2, **69.78 ms vs 9.38 ms (7.44x)** in run 3 (idle store: `0.066–0.080 ms`).
  - Cross-domain `domB` `XS_READ` loop (10,000 interleaved reads of `/local/domain/1/data/probe` targeted by `domA`'s hash vs untargeted `data/ctrl`): **+6.67 µs/read (+31.1%)** in run 1, **+3.08 µs/read (+14.7%)** in run 2 (`collide-first`, where `hashtable_expand()` reversed the bucket chain partway through), and **+5.81 µs/read (+24.8%)** in run 3; colliding-hash `ENOENT` lookup added **+5.24 to +7.30 µs/read (+22.3% to +34.1%)** across all 3 runs.
  - Same-domain long-prefix `XS_READ` loop (2,000 reads, ~1,825-byte shared prefix): **1.89x–2.29x** `xenstored` CPU (**+52–70 µs CPU/read**).
  - Single recursive `XS_RM` of the 980-node tree: **20.37–39.10 ms** vs **8.71–12.42 ms** (**2.03x–4.49x**).
- No fix code or public prose was written in this lane.

## Cleanup verified
- Stopped and deleted overlay disk for `XL-034N-r44` (`xenlab stop XL-034N-r44`), removed `/tmp/xl034n-stage` on `aws`, archived `serial.log` and `info`, and verified `xenlab list --running` shows 0 running `XL-034N` VMs (`running 2/8`, only unrelated `XL-027N-*` VMs remaining).

## Models used (from transcript)
- Session transcript: `/root/.omo/agent/sessions/--srv-lanes-XL-034N--/2026-12-22T16-41-41-499Z_01a29ea1-4f7b-7f2b-95da-13df471deac2.jsonl`.
- All steps in this lane (reading `VERIFY.md`/`FINDINGS.md`/`r44` source, designing and building the `xl034n-writer` and `xl034n-reader` PV64 XTF tests and dom0 runner `run_x44_0254_01.py`, executing the 3 fresh-boot runs and normal-use check, tearing down `XL-034N-r44`, and writing `LAB.md`, `SUMMARY.md`, and `STATUS`): `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; zero refusal fallbacks).
- Compliance note: only internal test harnesses and internal lane notes were written; any downstream upstream fix or public text must be authored by Claude and cross-family reviewed.

## Artifacts in R/XL-034N/
- `LAB.md`, `SUMMARY.md`, `STATUS`
- `scripts/xl034n-writer/{Makefile,main.c}`
- `scripts/xl034n-reader/{Makefile,main.c}`
- `scripts/run_x44_0254_01.py`
- `logs/x44-0254-01-run{1,2,3}.log`
- `logs/x44-0254-01-normal-and-env.log`
- `logs/xenlab-XL-034N-r44-info.txt`
- `logs/xenlab-XL-034N-r44-dmesg.log`
- `logs/xenlab-XL-034N-r44-serial.log`
