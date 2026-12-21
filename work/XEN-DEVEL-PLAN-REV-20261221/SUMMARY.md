# XEN-DEVEL-PLAN-REV-20261221: summary

Verdict: **changes**. I reviewed all 82 rows of `XEN-DEVEL-PLAN-20261221/PLAN.tsv` plus `SERIES.md`, `SUMMARY.md`, and `NOTES.md` against `xen-project/xen` (`staging`/`master` `28bd01fa26a3` and `stable-4.17` through `stable-4.22`), Xen's `AGENTS.md` (5.1-5.5), `SUPPORT.md`, `docs/process/sending-patches.pandoc`, `scripts/get_maintainer.pl`, `ACTIONS.md`, the recheck/priority/triage records, and the tracker patches.

Nothing was posted, mailed, pushed, or queued, and no subagents were started.

## Main blocking findings

1. **Violates settled 21 Dec decisions:**
   - The plan structures `xen-devel` work as `[PATCH]`/`[PATCH v2]` series and reopens `Signed-off-by:`, instead of **patchless bug reports** (no diff, no `Signed-off-by:`, no `Tested-by:`, fix described in words with a proof link, matching Stefano Stabellini's 15 Dec `msg01088`).
   - Twelve stub-domain rows (Rows 44-55) are still left `stubdom: pending user`, and **recheck items 1, 2, and 4** are omitted from `PLAN.tsv`, despite the 21 Dec decision routing stub-domain findings (including items 1, 2, and 4) to `xen-devel` in public.
2. **Thread continuity broken:** `SERIES.md` sends resends of earlier public RFCs as `[PATCH v2]` **in a new thread**. Items 1 (`msg00877`), 4 (`msg00879`), 7 (`msg00937`), 21 (`msg00936`), 22 (`msg00926`/`msg01164`), 26 (`msg00883`), and 30 (`msg00784`) must continue their existing threads in-thread (`In-Reply-To:`) rather than spawning duplicate threads (and items 21 and 30 must be unbundled from S1 and S9).
3. **Five route errors found in Check 2 & Check 1:**
   - **Row 69 (`s1-0011` `xc_inflate_buffer`)** is unreachable **dead code** (zero callers across `stable-4.17`..`staging`; gzip kernels use `xc_dom_try_gunzip()`) -> move out of `security@` to `tracker note only`.
   - **Row 67 (`s1-0009` `elf_load_bsdsyms` `xdest_base`)** has **no security effect** (`elf_load_bsdsyms()` is the final call of `elf_load_binary()`, and no caller accesses `xdest_base` afterward) -> move out of `security@` to `xen-devel` (patchless) or `tracker note only`.
   - **Row 70 (`s1-0014` `libelf` wraparound/unaligned loads)** causes **no OOB access** (`elf_access_ok()` validates the wrapped pointer against `image_base`/`dest_base`; unaligned loads do not fault on x86_64/Arm64; Arm32 ELF direct-boot is unsupported) -> move out of `security@` to `xen-devel` (patchless) or `tracker note only`.
   - **Row 66 (`Item 35` `guest_physmap_add_page` M2P race)** fails our **claim bar** for mailing `security@` (userspace `pthreads` model only; our 12 Dec recheck found no harm path and downgraded Advisory 22) -> hold as `tracker note only` until live Xen proof exists.
   - **Row 31 (`s1-0010` `xen/common/lz4/decompress.c`)** is **NOT boot-time-only on 4.17-4.21**: `tools/libs/guest/Makefile.common:46` unconditionally compiles `xg_dom_decompress_lz4.o` for Linux x86 dom0, and line 36 (`#ifndef __MINIOS__`) `#include`s `xen/common/lz4/decompress.c` -> merge its `lz4_uncompress_unknownoutputsize()` bounds bugs into `security@` with **Row 68** (expanded to `4.17`-`4.21`).
   - Also note claim-bar readiness gaps on `X44-0053-01`/`X44-0130-02` (no unprivileged lab run or host stall shown), `s1-0002` (never booted with `vpid=0`), and `s1-0003 part 2` (hardware-layout assumption); and note `XEN-X0020-MAIL-20261221` is already drafting `X44-0020-01`/`V-002-01`.
4. **Fixes commits, affected releases, fix scope, and Cc errors:**
   - Wrong/missing `Fixes:` commits or releases on **13 rows** (Rows 1, 7, 8, 12-13, 18, 45, 46, 47, 48, 50, 52, 55, 63, 64) plus `already fixed` branch gaps on Rows 56, 80, and 82 (`stable-4.21` `cb3ab4570650` omitted for FEMMS).
   - Code scope corrections: Row 8 omits `amd_setup_hpet_msi()` (`iommu_intr.c:703-706`); Row 18 targets `struct domain` instead of `struct console`; Row 17 omits `verbose` `fprintf` `-1` precision at line 343; Row 44 mixes two maintainer areas (`memory.c` and `p2m-pod.c`).
   - `SERIES.md` Cc omissions (`get_maintainer.pl`): Daniel P. Smith dropped from S6 and S11; Jason Andryuk dropped from S13.
5. **Send order and pacing:** Do not lead `xen-devel` Wave 1 with build-only S3 (where we promised Jan in `msg01030` not to resend 2/2 unless asked, and Stefano asked for reports with reproducers). Lead with a 2-report Wave 1 pilot (`Item 26` in-thread `msg00883` + `p1-0016` MTRR save), pause for maintainer feedback, then pace subsequent waves at 2-3 reports per wave staggered across maintainers.

## Revised route counts (85 items = 82 plan rows + omitted items 1, 2, 4)

| Route | Count | Notes |
|---|---:|---|
| `xen-devel` (patchless reports) | 31 | Rows 1-18, 44-50, 52-53, 55, plus omitted Items 1, 2, 4 (or 33 if Rows 67 & 70 move here instead of tracker note; 8 items continue existing threads in-thread) |
| `security@`, not mailed yet | 11 rows -> 8 reports | Rows 57-58 (`XEN-X0020-MAIL-20261221` in progress), 59, 60-61, 62, 63, 64, 65, and 68+31 (4.17-4.21 LZ4) |
| `security@`, already with team | 8 | Rows 71-78 |
| `tracker note only` | 29 | Rows 19-30, 33-43, 51, 54, 66 (hold), 67, 69 (dead code), 70 (keeping 67/70 as tracker notes or optional Wave 4 cleanup) |
| `not upstream` | 1 | Row 32 (p1-0010, our own xenstored patch regression) |
| `already fixed` | 5 | Rows 56, 79, 80, 81, 82 |

## Model record

| Step | Model |
|---|---|
| Reading plan files, triage/recheck/priority inputs, `ACTIONS.md`, tracker advisories/patches; cloning `xen-project/xen`; reading Xen `AGENTS.md`, `SUPPORT.md`, `sending-patches.pandoc`; verifying all 82 rows (+ omitted items 1, 2, 4) against `staging` and `stable-4.17`..`4.22`; `git blame`, `git log -S`, `git tag --contains`, `scripts/get_maintainer.pl`; cross-family transcript check (`XEN-DEVEL-PLAN-20261221` = 204/204 `claude-opus-5-5`); writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`). Assistant messages in this lane's `out.jsonl` before writing: {'gemini/gemini-4-neon': 89}, zero refusal fallbacks, zero subagents. |

## Deliverables in `R/XEN-DEVEL-PLAN-REV-20261221/` on `aws`

`REVIEW.md`, `SUMMARY.md`, `STATUS`.
