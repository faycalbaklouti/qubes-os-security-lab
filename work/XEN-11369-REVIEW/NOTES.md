# Lane notes, XEN-11369-REVIEW (16 Dec 2026)

Session model: Claude Fable 5.1 (`anthropic/claude-fable-5-1`; `.fable.state` up at 16:3x UTC). No model refusal and no safeguard flag happened in this lane; the review names attacks and references only and gives no mechanics.

## What was done, in order

1. Read the issue (body, comments 7690500383, 7728989667, 7770789362), the earlier lane records (EXP-U57, EXP-U57-11369-FABLE-A2), the tracker proof and audit pages, the Xen 4.19 command-line doc and `spec_ctrl.c`, Xen `SUPPORT.md`, the Qubes packaging, XSA-254 to XSA-552 (31 advisory texts saved under tmp/xsa/), QSB-041 to QSB-123 (16 texts under tmp/qsb/), the Qubes data-leaks page, and the papers' published figures (searches saved in the session log).
2. Probed the hosts three times (last at 16:45 UTC): perf3bm, perf2bm and the lab host time out. Live checks are pending (REVIEW.md part 3 lists the commands).
3. Wrote REVIEW.md (four per-area tables, the measures table, the options table, the trend, pending checks, sources).
4. Wrote FACTS-comment.md and ran prose_writer.py with `--kind reply` (the tool has no `comment` kind; the brief said comment). Writer model: claude-fable-5-1 (MODEL.txt).
5. Before the council round, corrected three facts in the writer's text, by the same model: the 2012 attack used the L1 cache, not the LLC; Hertzbleed targets code whose power draw depends on secrets (the paper's point is that classic constant-time code still leaks), not "code that isn't constant-time"; QSB-107 came three days after XSA-469, so "within a day" became "within three days". The same two corrections went into FACTS-comment.md, REVIEW.md and the tracker page.
6. Council round 1 (kind reply, cut-only): GPT 6.3 Astra, 13 cuts, reader clean. RESPONSES.md records each cut (12 taken, 1 rejected), the reader's points and what changed after the round (one sentence added for the AMD question, the microcode-support precondition restored, one sentence dropped, two sentence splits for the style-check). The ssh copy of the round to the lab host failed (host down); the local record is under /srv/lanes/council/XEN-11369-REVIEW-comment/round-1.
7. style-check on the comment (`--kind comment --repo QubesOS/qubes-issues`): 0 failures, 0 warnings. On the tracker page (`--kind issue`): 0 failures, 6 warnings, all citation parentheticals or enumerations of advisories (lines 52, 62, 68, 85, 118); kept, because the parentheses hold the references the page exists to give.
8. Wrote the tracker page (user-facing, Claude model) and docs.patch against tracker main 1229df2587836343fd383a3546045f5b52830c8e; `git apply` on an empty repo reproduces the file byte for byte. The page is not linked from any index page (the docs/audits pages have none); the earlier audit pages are linked from the proof READMEs, which this lane didn't edit.
9. Render check: render_md.py `--check` 0 errors, 0 warnings (links, anchors, tables, no wide table); screenshots at desktop and phone widths, light and dark, under out/render/ (desktop-light.png looked at: title, lead, the two tables and the options table render cleanly; phone tables scroll sideways as on GitHub).
10. Wrote the queue item out/queue-items/XEN-11369-REVIEW-comment.json with the council record, per-step models and the dependency on docs.patch landing before the comment is posted.

## Resume, 17:12 UTC onwards (orchestrator's resume note)

11. perf3bm answered directly from this host at 17:12 UTC. Ran the read-only checks of WORK step 3 (boot_id, KSM, xl info, xl dmesg, the vulnerability files in dom0 and in the PVH qube e2e-rcaw-mgmt, CPU flags, package versions). Folded them into REVIEW.md part 3 (verbatim) and a "Live check on a bare-metal Qubes host" section of the tracker page (table, the Xen summary block, short sentences). The host runs xen-hypervisor-4.19.6-7; release4.3 is at 4.19.6-9; recorded as such. comment.md doesn't mention live checks, so it stays as councilled.
12. Session model: still claude-fable-5-1 (PI_MODEL); the harness moved the route from anthropic/ to ai-gateway-anthropic/ during this resume (same model, Claude family), so the page edits are by a Claude model.
13. Prose council round 1 on the page (item XEN-11369-REVIEW, kind prose, author anthropic/claude-fable-5-1, context REVIEW.md): GPT 6.3 Astra, 20 cuts, reader 0 open points, RESULT: clean (council-prose-round-1.log; record on aws under COUNCIL/XEN-11369-REVIEW/round-1). Took the cut text, then answered the reader's three questions in the page (scope of "every attack" narrowed to attacks with an XSA; constant-time row corrected for clock and power; AMD cost stated as unmeasured) and dropped the sentences the reader would skim; RESPONSES.md section "Page" lists each cut's fate.
14. Final page style-check: 0 failures, 6 warnings (citation parentheticals and two enumerations at lines 24, 52, 62, 68, 85). Tracker main moved to 62b14d0 during the lane; docs.patch was rebuilt against it (applies, byte-identical result), render_md.py --check 0 errors 0 warnings, screenshots refreshed under out/render/ and looked at (options table, live-check table and trace block render; the trace block scrolls sideways). Models line on the page names Fable 5.1 and GPT 6.3 Astra.
15. Synced out/ (without render/tiles) to aws:/srv/qubes-lab/runs/completion-20261212/XEN-11369-REVIEW/ (sha256 of comment.md, docs.patch and the page match). The queue item, rewritten with aws paths, is at aws:.../XEN-11369-REVIEW/XEN-11369-REVIEW-comment.json and NOT in JUDGE-QUEUE/items, as the orchestrator asked (docs.patch first, then the comment). comment.md is byte-identical to its councilled version (sha256 33350fe4...).

## Not done (resume)

- Nothing posted, pushed or mailed; no Matrix; no subagent.

## Changes to this runner host

- To run render_md.py here, installed into root's user site with pip (`--user --break-system-packages`): markdown-it-py 4.4.0, mdit-py-plugins, playwright; then `playwright install --with-deps chromium` (apt installed fonts and libraries). Nothing else on the host changed. The tool's own home is the lab host, which was down.

## Claims to keep an eye on

- "Linux removed lazy FPU mode in 2016 (kernel 4.9)" is from memory, marked so in REVIEW.md; it is not in the comment or the tracker page beyond "Linux dropped lazy mode in 2016".
- The E-core cluster L2 has no published attack in the one search run; a second search could find one. The page says "one search found none".
- Core scheduling cost figures are Gross's 2019 `make -j4` triplets from the v6 cover letter; the page summarises them as "about the same alone, mixed with another guest".
- The AMD Hertzbleed bulletin is cited as AMD-SB-1038 from memory of the bulletin number; the CVE (CVE-2022-23823) is from the paper and vendor pages read.

