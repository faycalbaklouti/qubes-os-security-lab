# XEN-WAVE-TRIAGE-B2-REV-20261221: summary

**Verdict:** `VERDICT: changes` (all three leads' core triage verdicts, merge, kinds/priorities, Xen security policy calls, routes, and `XL-003` lab evidence hold with zero missed duplicates, but two blockers require action before writer handoff: a same-family provenance gap between `XEN-WAVE-TRIAGE-B2-20261221` and this review, and concrete factual/arithmetic/line-number errors in both `FACTS-*.md` sheets, `TRIAGE.md`, and `TRIAGE.tsv`).

## Counts

| Review outcome | Count | Leads |
|---|---:|---|
| core triage decision sound (with factual edits + second-family re-review needed) | 3 | `X44-0011-02`, `X44-0020-01`, `V-002-01` |
| missed duplicates (blocking) | 0 | none |
| exploit code or claims beyond `XL-003` evidence | 0 | none |

## Required changes

1. **Blocking cross-family provenance failure (orchestrator routing):** Inspecting `/srv/lanes/XEN-WAVE-TRIAGE-B2-20261221/out.jsonl` shows that Claude Opus 5.5 handled only setup, skill loading, and reading inputs (messages 1–12 on `anthropic/claude-opus-5-5`, 15–24 on `ai-gateway-anthropic/claude-opus-5-5`), hit provider/safeguard errors on messages 13–14 and 25–28, and fell back to **`ai-gateway/gemini/gemini-4-neon` (`xhigh`)** for all substantive code verification, upstream/archive/issue checks, priority/routing judgment, and writing `TRIAGE.tsv`, `TRIAGE.md`, `FACTS-X44-0011-02.md`, `FACTS-X44-0020-01.md`, and `SUMMARY.md` (messages 29–49). This review lane (`XEN-WAVE-TRIAGE-B2-REV-20261221`) also ran 100% on **`ai-gateway/gemini/gemini-4-neon` (`xhigh`)**, so cross-family independence does **not** hold for the triage decisions (though the underlying leads do have 100% Claude Opus 5.5 verification in `XV-002B` and Claude Opus 5.5 lab execution in `XL-003`). Route a Claude or GPT second-family triage review after the factual fixes below are applied.
2. **`V-002-01` / `FACTS-X44-0020-01.md` (L48), `TRIAGE.md` (L71), `TRIAGE.tsv` (L4):**
   - Replace `(cr3 & 0xfe0) >= 0xf70` with **`>= 0xf80`** (`0xf70` is not 32-byte aligned; `0xf60 + 19 * 8 = 0xff8` stays inside `top_mfn`, while `0xf80 + 0x98 = 0x1018` is the smallest valid aligned offset crossing into `top_mfn + 1`).
   - Replace `va` upper bound `0x4fffffbffUL` with **`0x4fffffff7UL`** (`start_extent = 0xffffff00` wraps 32-bit `end_extent = 507 + start_extent`; the maximum non-wrapping `start_extent` is `0xfffffe04` with `i` up to `0xfffffffe`, giving `0xffffffff + 4 * 0xfffffffe = 0x4fffffff7`, still slot 19).
3. **`X44-0011-02` / `FACTS-X44-0011-02.md` (L30), `TRIAGE.md` (L18):**
   - Replace wrong `r43` `do_physdev_op()` (`PHYSDEVOP_map_pirq`) range `xen/arch/x86/physdev.c:305-342` with **`291-335`** (`physdev_map_pirq()` at `326`; `337-342` belong to `PHYSDEVOP_unmap_pirq`).
   - Update `TRIAGE.md` L18 (`physdev.c` on `staging` renamed line 112 to `xsm_pirq_mapping(XSM_DM_PRIV, d, true)` and shifted `PHYSDEVOP_map_pirq` to `321-365`) and L47 (`xen_is_pirq_msi()` is at `hw/i386/xen/xen-hvm.c:90`, called by `msi_msix_setup()` at `hw/xen/xen_pt_msi.c:105-153`).
4. **Additional accuracy fixes (`TRIAGE.md`, `TRIAGE.tsv`, `FACTS-*.md`):** Fix `r43` `page.h` `l3_table_offset` line (`211-212`, not `198-199`); qualify `r44`-only line citations in `FACTS-X44-0020-01.md` (`hypercall.c`, `vmx.c`, `svm.c`, `setup.c`) and `FACTS-X44-0011-02.md` (`free_domain_pirqs()`); change `TRIAGE.md` L84 `"19 reserved bits"` to `18` fixed reserved bits plus `[51:maxphysaddr]`; add omitted wave sibling `X44-0116-08` (`XV-013`, `guest_walk.c:225`) to `X44-0020-01` deduplication lists; clarify `XV-002`'s Gemini 4 Carbon fallback for writing `VERIFY.md` in `FACTS-X44-0011-02.md` L88; refine XSA-550 wording in `TRIAGE.md` L23/L104; keep `FACTS-X44-0020-01.md`'s `"Optional follow-up"` internal; and note `boot-run1.xl-dmesg` (0 bytes) and `lab-boot-1.log` lab-hostname scrubbing for proof packaging.

## Sources and hosts checked

- Local `aws2` (`qubes-lab-aws2`, boot ID `e8ad5338-df7d-4ce8-b79d-67546ebeb636`): `/srv/lanes/xenwave/trees/{r44,r43}`, `xsa-history.tsv`, `earlier-reviews.tsv`, lane transcripts (`XEN-WAVE-TRIAGE-B2-20261221`, `XF44-0011`, `XF44-0020`, `XV-002`, `XV-002B`, `XL-003`, and this lane), and a fresh bare clone of `https://xenbits.xen.org/git-http/xen.git` (`staging` `4d908c5ec815`, `stable-4.22` `59e7e3917930`, `RELEASE-4.22.1` `097059df47db`, `RELEASE-4.22.0` `96a1856b5997`, `stable-4.19` `f671f965a517`, `RELEASE-4.19.6` `a7652a8c0c9f`), deleted after verification.
- Lab host `aws` (boot ID `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`): `R/XEN-WAVE-TRIAGE-B2-20261221/`, `R/XL-003/` (including `LAB.md`, XTF/dom0/lab scripts, and all `run1`/`run2`/`run3` raw logs), `R/XF44-0011/`, `R/XF44-0020/`, `R/XV-002/`, `R/XV-002B/`, `R/XV-007/`, `R/XV-011/`, `R/XV-013/`, `R/XV-016/`, `R/XEN-RECHECK-20261221/`, `R/XEN-RECHECK-20261221-rev/`, `R/XEN-WAVE-TRIAGE-B1-REV-20261221/`, `R/GITHUB-SNAPSHOT/INDEX.json`, `R/JUDGE-QUEUE/{items,claimed,done,held}`, `/srv/qubes-lab/tracker` (`f1890b5f5f11`), and `/srv/qubes-lab/repos/{xen,qubes-vmm-xen,qubes-vmm-xen-stubdom-linux,qubes-core-admin}`.
- External read-only checks: `lists.xenproject.org/archives/html/xen-devel/` (`2026-06`..`2026-12` index scan of 12,138 links, web searches, direct reads of `2026-05/msg00889.html`, `msg00980.html`, `2026-12/msg00643.html`, `msg00660.html`), `xenbits.xen.org/xsa/xsa.json` (550 XSAs through XSA-552) + `advisory-360.html` + `advisory-509.html`, `QubesOS/qubes-issues` web searches, and QEMU `v11.1.3` (`hw/xen/xen_pt_msi.c`, `hw/i386/xen/xen-hvm.c`).

## Models used

| Step | Model |
|---|---|
| Reading `XEN-WAVE-TRIAGE-B2-20261221` outputs, finder/verifier lanes, `XL-003` raw logs, `RECHECK`, and lane transcripts | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) |
| Code and line-number verification across `r44`, `r43`, upstream Xen (`staging`, `stable-4.22`, `stable-4.19`, release tags), `dev-qubes`, `qubes-vmm-xen`, `qubes-vmm-xen-stubdom-linux`, and QEMU `v11.1.3` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) |
| Independent duplicate searches (`xen-devel` 2026-06..12 index, `xsa.json`, `git log`, web searches, `GITHUB-SNAPSHOT`, tracker, `JUDGE-QUEUE`, wave-wide `XV-*`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) |
| Kind/priority/Xen-policy/lab/`FACTS-*.md` audit and writing `REVIEW.md`, `SUMMARY.md`, and `STATUS` | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`) |

Verified from `/srv/lanes/XEN-WAVE-TRIAGE-B2-REV-20261221/out.jsonl`: 100% of assistant messages ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`), with zero refusal fallbacks and zero subagents. Cross-family independence does **not** hold against `XEN-WAVE-TRIAGE-B2-20261221`, whose substantive triage work (messages 29–49) also ran on `ai-gateway/gemini/gemini-4-neon` (`xhigh`) after Opus 5.5 refusal fallback.

## Constraints and cleanup

Read-only review; nothing was posted, commented, queued, or mailed, no subagents were spawned, no Matrix posts were sent, and no VMs were started. Scratch upstream clone (`tmp/xen-upstream`, 107 MiB) removed after verification.

## Deliverables in `R/XEN-WAVE-TRIAGE-B2-REV-20261221/` on `aws`

- `REVIEW.md`
- `SUMMARY.md`
- `STATUS`
