# Judge Round-1 Notes and Responses for EXP-U67-ver-xen-gnttab-cache-flush-overrun

- Written by: lane `JQ-MAIL-XEN-U67-20261217` (configured `anthropic/claude-opus-5-5`, running on `ai-gateway/gemini/gemini-4-neon:xhigh` after a turn-1 Cyber safeguards refusal fallback), 2026-12-17.
- Status: **HOLD for a Claude writer revision and a Claude-only re-judge.** Neither a judge nor a Gemini fallback edits submitted prose. These notes answer every cut and reader point from round 1 so the Claude writer lane can revise once and run the final council check.

## Round-1 summary

- Input: `aws:/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver/planned/mail-xen-gnttab-cache-flush.txt` (sha256 `bc8d25a75450c7132fea280a992fb267f0680aa73f69adbfded62514dc550dcf`, 5,612 bytes), with context `aws:/srv/qubes-lab/tracker/proofs/xenproject__xen__gnttab-cache-flush-page-overrun/README.md`.
- Critic and reader: `openai/gpt-6.3-astra` (outside Claude family; `council.py` verified all critic assistant messages came from `gpt-6.3-astra`).
- Cut pass: 41 s, 10 cuts applied, 0 not found -> `cut-mail-xen-gnttab-cache-flush.txt` (sha256 `54c4f8e982c68f7216c7402e876105a51aa188cce58579b492cacbb49847033f`, 0 failures / 1 warning on `style-check --kind mail`).
- Reader pass: 50 s, ok, 0 open reader points (lead restated). `RESULT: clean (0 open reader points)`.

## Cuts (GPT 6.3 Astra, 10 edits)

1. REPLACE `"An x86 PV guest can crash Xen, and with it every domain on the host."` WITH `"An x86 PV guest can crash Xen and every domain on the host."` -> Accept in writer revision; keeps host-wide impact in fewer words.
2. REPLACE `"The guest kernel needs no device, no I/O permission and no other"` WITH `"The guest kernel needs no device, I/O permission or other"` -> Accept; preserves all three prerequisites.
3. REPLACE `"There is no embargo. My GitHub tracker is already public, including"` WITH `"No embargo. My public GitHub tracker includes"` -> Accept or keep the explicit two-sentence form; both satisfy the 17 Dec route rule (no embargo + public tracker + proof link near the top).
4. REPLACE `"The excerpt below comes from"` WITH `"This excerpt is from"` -> Accept.
5. REPLACE `"The x86 helpers it calls next,"` WITH `"The x86 helpers,"` -> Accept.
6. DELETE `"Some of those pages are out of reach."` -> Accept, and collapse the double space left in `"efi_init_memory() maps.  With"` when wrapping.
7. REPLACE `"the guest flushed all of its 630,016 pages this way and Xen"` WITH `"the guest flushed all 630,016 of its pages and Xen"` -> Accept.
8. REPLACE `"A debug build reaches the page through the map cache, where the next"` WITH `"A debug build uses the map cache, where the next"` -> Accept, and fix the 100-column wrap on line 92 (`so Xen probably holds that page. A debug build...`).
9. REPLACE `"A debug build of the same source crashed on the"` WITH `"The same source built for debug crashed on the"` -> Accept.
10. REPLACE `"Debug builds aren't security supported, so I give the debug run only"` WITH `"Debug builds lack security support, so this run counts only"` -> Accept.

## Reader points (GPT 6.3 Astra)

- **Answers 1-4:** Reader accurately restated the PV guest crash mechanism, affected releases, patchless status, and the backport of `5642a6055c26`. Note in Answer 4 that the reader asks whether existing guests on stable branches rely on the op: the writer may add one short clause citing commit `5642a6055c26` ("no known users on x86; x86 helpers only flushed the local pCPU").
- **Answer 5 (important factual gap to fix):** Reader asked what establishes that Xen 4.18 is affected, since line 68 only lists source commits for `stable-4.19` (`f671f965a517`) and `stable-4.20` (`fd2ecf4e2b7b`). This judge checked upstream `stable-4.18` at commit `8ebd3d91128b` (`xen/arch/x86/include/asm/flushtlb.h:186-198` and `xen/common/grant_table.c:3576-3665`) and verified the exact same code is present there. The Claude writer should add `stable-4.18 8ebd3d91128b` to line 68.
- **Answer 6 (sentences skimmed):**
  - `"My public GitHub tracker includes this finding and the proof page above."` -> **Keep:** required by the 17 Dec Xen route rule.
  - `"This excerpt is from the shipped binary, and "..." marks lines left out."` -> **Keep:** makes clear the trace excerpt has elisions.
  - `"d1v0 is vCPU 0 of the guest."` -> **Delete:** Xen maintainers know `d1v0`.
  - `"The guest never got the last page below the reserved range of the firmware, not even when it asked for memory below 2 GiB, so Xen probably holds that page."` -> **Keep** (or tighten): explains why the SeaBIOS control run did not crash even with a 2 GiB address limit.
  - `"Models used: ..."` and `"Written with AI assistance."` -> **Keep and update:** Gate 3 and `qubes-submission-council` 5c require naming the council reviewer in `Models used:` (add `review by GPT 6.3 Astra`).
- **Answer 7:** Plain-text mail has no `<details>` folds; the linked proof page holds all full logs and reproducers.

## What unblocks this item

1. A Claude writer lane creates a brief `PLAN.md` (options, trade-offs, and maintainers' preference citing Stefano Stabellini `msg01088` and the 17 Dec `security@xenproject.org` route), applies the accepted cuts/fixes above (including `stable-4.18 8ebd3d91128b`, line-92 wrapping, and adding `review by GPT 6.3 Astra` to `Models used:`), and runs council round 2 on the revised mail so the final queued bytes match the council-reviewed artifact verbatim.
2. Re-run `style-check --kind mail --repo xen-project/xen` on the revised bytes (0 FAIL) and update `mail_sha256` in the queue item.
3. Re-judge on a Claude-only judge session (without Gemini refusal fallback) before sending.
