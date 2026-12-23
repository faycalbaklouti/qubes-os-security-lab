# Audit Summary — Q43-D-0009

- **Chunk:** `Q43-D-0009` (`tree: r43`, `class: R43D`)
- **Scope:** `qubes-gui-daemon/gui-daemon/xside.h:1-360` (360 lines)
- **Model run:** `ai-gateway/gemini/gemini-4-neon` (reasoning: `xhigh`)

## Function Counts
- **Total functions:** 1
- **clean:** 1 (`put_shm_image`)
- **lead:** 0
- **unreachable:** 0
- **not-built:** 0

## Leads by Confidence
- **high:** 0
- **medium:** 0
- **low:** 0

## Notes
- Every macro, type, struct definition, and inline function in `xside.h:1-360` was reviewed and cross-checked against all 4 call sites of `put_shm_image` (`xside.c:2526, 2530`; `trayicon.c:83, 252`), SHM mapping (`xside.c:3719-4013`, `shmoverride.c`), `qubes-gui-protocol.h`, `policy.EvalSimple`, `history.tsv`/`ref/tracker/`, and the `r44` diff.
- The `r43` vs `r44` delta in `xside.h` consists solely of additive R4.4 clipboard-image constants and metadata fields; `put_shm_image` and all R4.3 definitions are identical in both trees.
