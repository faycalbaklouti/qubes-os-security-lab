# Lane notes EXP-U35-F07-FABLE

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-14T14:53Z
rules read: /srv/lanes/rules/{BRIEF,EXP-RULES,PROOF-RULES,CLARITY-RULES,ISSUE-FIX-RULES,KIT-RULES,REVIEW-RULES}.md, references/repos.md (no virglrenderer entry), council.py
lane host: qubes-lab-aws2; lab host boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 (<lab-host>)
model of this lane: anthropic/claude-fable-5-2 (lane.conf: "anthropic/claude-fable-5-2 max"); writer marker present

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-14T15:13Z (reloaded: the turn moved to the refusal fallback anthropic/claude-opus-5-5 after anthropic/claude-fable-5-2 declined; work from here on is Opus 5.5's)
lane rules re-read: PROOF-RULES, CLARITY-RULES, EXP-RULES, council.py 2026-12-14T15:13Z
upstream pinned: virgl/virglrenderer main 9dd172116e7939ebb570b2b2f32633c968ca35e3 (git ls-remote at 15:03Z, unchanged since the finder and the cross-family review)
build host for proof and CI runs: aws4 (lab-capacity.sh: CAPACITY OK at 15:04Z; aws3 CAPACITY WAIT; aws2 load 17.8/16), podman image registry.freedesktop.org/mesa/mesa/debian/x86_64_build:20260923-rust-cross--20261111-sccache--7415b871--aec7a6ce7bb38902c70641526f6611e27141784a (the image of the project's debian/x86_64_build* CI jobs at .gitlab-ci.yml on 9dd17211)

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-14T15:27Z (reloaded after a context compaction; the transcript shows this session still answers as anthropic/claude-opus-5-5, the refusal fallback, although PI_MODEL says claude-fable-5-2)
guide read: qubes-code-quality has no virglrenderer guide (references/repos.md checked 14:53Z); conventions from the project's own history, README.rst and the sibling backends
council round 1 (plan): RESULT blocking, 11 blocking points (astra 4, gemini-neon 6, fable 1); all answered in /srv/lanes/council/EXP-U35-F07/round-1/RESPONSES.md; choice B (free the popped object)
C3.7 counts: `ALIGN_POT(obj->base.size, getpagesize()) != blob_size`: 2 places on base (msm, asahi), 3 on head; each backend owns its get_blob() check, as on base. Calls of `amdgpu_renderer_free_object(`: 0 on base (only the callback assignment), 1 on head: the only path that drops an object already popped from the blob table.
C3.8 shortstat: round-1 draft 7d4a4a71 "1 file changed, 11 insertions(+)"; after round 1 45b56b26 "1 file changed, 12 insertions(+)" (+1 line: the free, outcome (a) fixed in the owner)
no AMD GPU on any lab host (lspci aws3, aws4, e2e1, aws: Amazon VGA; perf2bm, perf3bm: ASPEED) at 15:28Z: real-hardware run not possible; MR planned as Draft


council round 2 (patch): RESULT blocking (3 valid; astra cut off and counted as failed; spare gemini-4-carbon); 4 blocking points, all the commit message's model-name line or the missing run; answered in round-2/RESPONSES.md
council round 3 (patch): RESULT clean (astra, gemini-4-neon, fable-5-2; 0 blocking); non-blocking wording applied, message-only amend; answers in round-3/RESPONSES.md
final commit 7342aab37bec65ccf37750e2dbb6d2abffebeb04, tree ba2d71cae912d8849ac000b32333c896374c43f8, 11 insertions; style_check commit-msg 0/0, shape 0/0
real guests, from reading (Fable round 3): Mesa amdgpu virtio passes req->r.alloc_size to GEM_NEW and vdrm_bo_create(); the guest kernel rounds with PAGE_ALIGN (virtgpu_vram.c:213); Mesa's vtest path rounds with ALIGN_POT(size, getpagesize()) (vdrm_vpipe.c:207)
proof runs on aws4 (CI image, podman; capacity OK each time): CI jobs 15:58-16:01Z, harness 16:27-16:29Z on trees main, patched (ba2d71ca), reverted, 1.3.0, 1.3.0-patched, draft-no-free; all as expected (RESULTS-r3.md)
duplicate check 16:22Z: upstream main still 9dd17211; no open or merged MR adds the amdgpu GEM blob-size check (66 open MRs scanned); tracker submissions.md has no virglrenderer entry; JUDGE-QUEUE has only the superseded EXP-U35-ver item (held 15:23Z by the orchestrator: no freedesktop account, channel waits for the user)



## Session 2 (resumed 2026-12-14T17:18Z; transcript 01a27583)

skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-14T17:18Z (session 2, read in full before the first repository read)
lane rules re-read: PROOF-RULES, CLARITY-RULES, EXP-RULES, REVIEW-RULES, ISSUE-FIX-RULES, KIT-RULES, council.py, JUDGE-QUEUE/README.md 2026-12-14T17:18Z
model of this session, from its transcript: anthropic/claude-fable-5-2 from 17:04:46Z, then ai-gateway-anthropic/claude-fable-5-2 from 17:12:48Z (the retry engine changed the route, not the model)

## Session 2, Opus span (from 2026-12-14T17:27Z)

skills loaded: qubes-submission-council, qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-14T17:30Z (read in full again: the turn moved to the refusal fallback anthropic/claude-opus-5-5 after ai-gateway-anthropic/claude-fable-5-2 declined at 17:21:21Z, and the earlier context was not carried over)
model of this span: anthropic/claude-opus-5-5 (refusal fallback; Claude, so the lane continues)
Gemini span check: session 1 ran on ai-gateway/gemini/gemini-4-neon from 17:02:07Z to 17:03:59Z (3 turns). Its tool calls were reads only (prompt.md, two council critiques, directory listings, a README diff, a model count); no file on aws2 or on the lab host changed in that span, so no Gemini-written file exists to redo.
upstream moved: virgl/virglrenderer main 9dd17211 -> 8b5ac358b3cb84253f0b853c5dcf22c1633a5af2 (6 vkr/vulkan AHB commits by Yiwei Zhang; outside src/drm, src/virglrenderer.c and src/virgl_resource.*; meson.build +6 lines). The patch must be rebased, so the shipped tree changes: new shape round and proof re-run on that tree.
prose council EXP-U35-F07-MR: round 1 blocking (10 points, answered); round 2 cut off when the lane stopped at 17:04Z (no SUMMARY.md; astra and gemini-4-neon answered, fable 174 bytes, carbon unfinished).

rebase 17:31Z: branch amdgpu-blob-size = 3e917e432994e574d2e19345cb61130eae45f021 (cherry-pick of 7342aab onto 8b5ac358, committer identity set explicitly), tree 798e8e38ebae66c3985c215412445c2cccc4ee20; patch-id 0798699552283bbad62583635a618a772dd6307a for both; message identical; git diff 7342aab 3e917e43 == git diff 9dd17211 8b5ac358. Old branch kept as amdgpu-blob-size-on-9dd1721. Harness-only trees: amdgpu-blob-size-nofree-8b5ac358 = 21d96c62 (same patch-id as 7d4a4a71), amdgpu-blob-size-revert-8b5ac358 = b936971b (tree = main tree 11076d3f).
C3.7 counts on the new base (unchanged): ALIGN_POT(obj->base.size, getpagesize()) != blob_size: 2 places on base (msm, asahi), 3 on head; amdgpu_renderer_free_object( calls: 0 on base, 1 on head (the only path that drops an object already popped from the blob table). C3.8: shortstat 1 file changed, 11 insertions(+) before and after the rebase.
style_check on 3e917e43: --kind commit-msg 0 failures 0 warnings; --kind shape (base 8b5ac358) 0 failures 0 warnings, tree 798e8e38, 11 changed non-test lines.
bundle 17:50Z: work/virglrenderer-amdgpu-blob-size.bundle, requires 8b5ac358, ref refs/heads/amdgpu-blob-size -> 3e917e43; fetched into a fresh blobless clone of upstream: tree 798e8e38, parent = origin/main 8b5ac358.
capacity 17:32Z: aws4 CAPACITY WAIT (private_labs 5/5), aws3 CAPACITY WAIT (6/5), e2e1 CAPACITY WAIT (1/1). Proof inputs staged on aws4 in /srv/e2e/runs/EXP-U35-F07-FABLE-r5 (sha256 checked); gated run (work/aws4-r5/gated-run-all.sh) re-checks every 10 minutes and runs run-all.sh only on CAPACITY OK.
shape council round 5 (tree 798e8e38) started 17:35Z: gpt-6.3-astra empty answer (failed), gemini-4-neon ship (0 blocking), fable-5-2 ship (0 blocking, same family), spare gemini-4-carbon running from 17:49Z.
prose council EXP-U35-F07-MR round 2: SUMMARY.md reconstructed from the critic files (council.py was stopped at 17:04Z) and RESPONSES.md written 17:55Z; RESULT blocking (astra 4). Text revised: mr-body.visible.md, models-line.txt (no parentheses), make_traces.py (complete outputs), assemble_mr_body.py (cc line in the visible text).
duplicate check 17:51Z: upstream main still 8b5ac358; 65 open MRs scanned (diffs): none adds the amdgpu GEM blob-size check (same hits as 16:23Z); MR and issue searches unchanged; tracker docs/submissions.md (5e4143f, 17:48Z) has no virglrenderer entry; JUDGE-QUEUE holds only the superseded EXP-U35-ver item; GitHub search author:faycalbaklouti virglrenderer: 0.
model record check: finder lane EXP-U35: fuzz_drm.c written by gemini-4-carbon (10:25Z), edited by claude-opus-5-5 (11:18Z); finding-07 files written by gemini-4-carbon and gemini-4-neon (12:28-12:37Z); claude-fable-5-2 never touched the blob-size issue. EXP-U35-ver: gemini-4-carbon 28, gemini-4-neon 19 messages. EXP-U35-XFAM: claude-opus-5-5 35.

route change 2026-12-14T18:46Z: anthropic/claude-opus-5-5 -> ai-gateway-anthropic/claude-opus-5-5 (retry engine; same model, still Claude, so the lane continues)
proof run r5 on aws4 18:14-18:18Z: harness exit 0, 8 CI jobs exit 0, fmt 0 lines; compare_runs: 77/77 lines, only 4 ASan fault addresses differ (1.3.0 SEGVs); RESULTS-r5.md written

model change 2026-12-14T18:53Z: the retry engine moved the session from ai-gateway-anthropic/claude-opus-5-5 to anthropic/claude-fable-5-2 and then to ai-gateway-anthropic/claude-fable-5-2 (still Claude; the lane continues). Files written from here on are Claude Fable 5.2's until the next change; skills stay loaded in this context (no compaction).
prose round 3 started 19:13Z (author anthropic/claude-opus-5-5 for the MR text; artifacts mr-title.txt, mr-body.md 179494 bytes; context: patch, round-2 RESPONSES, proof README, RESULTS-r5, XFAM VERDICTS)
style_check before round 3: pr-body 0 failures, 1 warning (S6 on the Models used line: the disclosure rule asks for one line naming every model, which can't fit in 35 words); README --kind issue 0 failures, 1 warning (the same line). The README had 22 warnings before the Fable 5.2 rewrite at 19:00Z.
README facts re-checked at their sources 18:55Z: Arch PKGBUILD 1.3.0-2 enables amdgpu-experimental; Fedora spec sets drm_renderers asahi,msm only on aarch64; Debian 1.3.0-1 rules pass no drm-renderers; QEMU v11.0.0 virtio-gpu-gl.c:171-172 drm_native_context default false (absent in v10.2.0), virtio-gpu-virgl.c:188 map_fixed and :210 map; Mesa amdgpu_virtio_bo.c passes req->r.alloc_size to vdrm_bo_create; Linux virtgpu_vram.c:213 PAGE_ALIGN; 471447c8 first in tag 1.3.0.
touched function read in full 18:52Z (amdgpu_renderer_get_blob, amdgpu_renderer_free_object, drm_context_retrieve_object_from_blob_id, the msm sibling) by Claude Fable 5.2: the patch stays as Claude Opus 5.5 wrote it.

model record from the transcripts (computed 19:41Z): session 1: claude-fable-5-2 14:52-14:59Z (16 messages), claude-opus-5-5 15:00-17:02Z (252), gemini-4-neon 17:02:08-17:03:32Z (3, reads only). Session 2: claude-fable-5-2 17:04-17:21Z (26, reads only), claude-opus-5-5 17:27-18:50Z (112: rebase, shape round 5, proof run r5, prose round 2 record, MR text v2, RESULTS-r5), claude-fable-5-2 from 18:52Z (README rewrite, recipe, MR text revision, prose rounds 3 and 4, queue item, summary).
README recipe: run as written on aws4 at 19:17Z (exit 0; rm -rf of the scratch dir failed: trees extracted under sub-UIDs because the tars recorded the host user; cleaned with podman unshare) and, after adding --owner=0 --group=0 to the tar command, at 19:21Z (exit 0; all files owned by the user; plain rm -rf works). Results as the README states: main rc=3 and rc=4, patched create_blob=-22.
prose round 3 (19:13-19:38Z): RESULT blocking (astra 2 blocking; fable 0; carbon 0 as spare; neon empty). Answers in round-3/RESPONSES.md by Claude Fable 5.2. Text revised: opening names what gets mapped, "renderer" not "backend", cause stated once, table row 3 relabelled, leak sentence scoped to the two cases, the ask pings @pepp, fold labels, proof link in permalink form with the token TRACKER_SHA.
style_check on the revised files (19:41Z): pr-body 0 failures 1 warning; README 0 failures 1 warning; both S6 on the Models used line (one line naming every model can't fit in 35 words).
prose round 4 started 19:41Z with --author anthropic/claude-fable-5-2 and a --question on the TRACKER_SHA token. At 20:38Z no critic had started: the shared critic queue on aws2 has 77 council rounds alive, 34 without a critic started (this round is the second oldest waiter), 16 slots, handed out by 15-second polling with no ordering. The lane waits; it does not touch council.py or other lanes' processes.
lane dir on the lab host synced 19:46Z with work/sync_lane.sh (288 files, sha256 verified; boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725).
