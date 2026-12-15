# EXP-U35-F07-FABLE: virglrenderer amdgpu GEM blob size, patch and merge request

The fix, its proof and the merge request text are ready for a judge. In the amdgpu native context, `amdgpu_renderer_get_blob()` never compared the guest's `blob_size` with the size of the GEM buffer. A guest could make the host renderer process unmap memory past the buffer (a blob larger than its buffer, through map and unmap) or map the buffer over memory past the blob's slot (a buffer larger than its blob, through `map_fixed`). The patch adds the check that msm and asahi already use and also frees the object, because the lookup has already removed it from the blob table. Posting waits for the user: we have no gitlab.freedesktop.org account, and the orchestrator's hold of 14 Dec on the superseded item says nothing goes upstream until the user decides how this goes out.

Title: `Draft: drm/amdgpu: Validate blob size of GEM buffers [sec:mid]`

Queue item: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/EXP-U35-F07-FABLE.json` (channel: GitLab merge request, opened as Draft; it supersedes the held item EXP-U35-ver-virglrenderer-amdgpu-blob-size). Proof folder to publish: `proof-for-publish/virgl__virglrenderer__amdgpu-gem-blob-size/`, which goes to the tracker as `proofs/virgl__virglrenderer__amdgpu-gem-blob-size/`. The judge then replaces the token TRACKER_SHA in `mr-body.md` with that tracker commit.

## Files (lab host, /srv/qubes-lab/runs/completion-20261212/EXP-U35-F07-FABLE/)

| File | What it is |
|---|---|
| `PLAN.md` | options, owner, choice (B: the msm/asahi check plus the free), with the maintainers' evidence; the prose-round record at the end |
| `0001-drm-amdgpu-Validate-blob-size-of-GEM-buffers.patch`, `commit-msg.txt` | the commit as `git format-patch` output, and its message |
| `virglrenderer-amdgpu-blob-size.bundle` | requires main 00f0626ffb5f93f7b5afbb082f2cae5ac98f6c18; `refs/heads/amdgpu-blob-size` = ff1e0496d8c4d99d081c75479b01227925a0dec2, tree 16a0432ce6a57363b9a2a393eabfedb1cbe25702 |
| `SHAPE-TREE.md` | the tree the shape round passed |
| `mr-title.txt`, `mr-body.md` | the merge request title and body as they would be posted; `mr-body.visible.md`, `testing.md` (the Testing and verification spoiler) and `models-line.txt` are its parts |
| `RESULTS-r9.md`, `proof/run-r9/` | the final proof run on ff1e0496, with the raw logs |
| `proof/recipe-r9/` | the proof README's "Running it yourself" commands, run as written on the final folder |
| `proof/compare-r7-r9.txt`, `proof/dupscan-final.out` | the comparison with Claude Fable 5.2's run r7, and the last upstream duplicate scan |
| `proof-for-publish/virgl__virglrenderer__amdgpu-gem-blob-size/` | the publish-ready proof folder: README, patch, harness, scrubbed logs, traces.md |
| `tools/` | the scripts that built the folder, the body and this lane dir; `tools/run-r9/` holds the run scripts |
| `final-checks.txt` | the last style checks, the byte comparison with the last council round's inputs, the tree and the upstream head |
| `NOTES.md` | lane notes, with every `skills loaded:` line |
| `superseded/` | the files of 14 Dec that were in this dir before |

Council records: `/srv/qubes-lab/runs/completion-20261212/COUNCIL/EXP-U35-F07/round-1` to `round-10` (plan, patch and shape) and `COUNCIL/EXP-U35-F07-MR/round-1` to `round-16` (merge request text), refreshed from `/srv/lanes/council/` on aws2 so that every round has its SUMMARY.md and RESPONSES.md.

## The patch

One commit on main 00f0626ffb5f, the upstream head at the shape round and the proof run, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, `1 file changed, 11 insertions(+)` in `src/drm/amdgpu/amdgpu_renderer.c`, one hunk in `amdgpu_renderer_get_blob()`. Trailers: `Fixes: 471447c8b35d ("drm/amdgpu: implement resource_map")`, then `Assisted-by: Claude:claude-opus-5-5` and `Assisted-by: Claude:claude-fable-5-2` in the form upstream uses (ec7b7cd9). No `Signed-off-by`: we can't certify the DCO under a pseudonym, and the MR text says so and asks a maintainer to take the patch over if the project needs one. No `Co-authored-by`. `style-check --kind commit-msg`: 0 failures, 0 warnings. `--kind shape` against 00f0626f: 0 failures, 0 warnings, tree 16a0432c, 11 changed lines.

Upstream main moved to b8fcefb9 by 21:10 UTC on 15 Dec: two commits by Marge Bot outside `src/drm` (41dbae68 leaves the fd of a failed blob import to the caller, b8fcefb9 changes vtest). `git merge-tree --write-tree origin/main ff1e0496` reports no conflict, and a rejected blob returns before any fd exists, so neither commit touches the path the fix or the proof uses. The commit stays on 00f0626f: a rebase would make a tree the shape round never saw, and Marge rebases a branch onto main when it merges.

## Proof (run r9, 15 Dec 14:07-14:11 UTC, commit ff1e0496)

Built in the project's CI image (Debian clang 19.1.7) with ASan and UBSan, calling the library the way a VMM does, with a mock in place of libdrm and libdrm_amdgpu (`harness/fuzz_drm.c` defines their functions; neither library is linked). It ran on aws2 at nice 19 because aws4 and aws3 answered CAPACITY WAIT. KSM was on there, which these tests can't notice (no timing or memory is measured).

| Case | main, reverted | 1.3.0 | patched, 1.3.0-patched |
|---|---|---|---|
| 4 KiB buffer, 64 KiB blob: map, unmap | rc=3: out_size=65536, the next mapping removed | rc=1: the same, then ASan SEGV | create_blob=-22 |
| 64 KiB buffer, 4 KiB blob: map at a fixed address | rc=4: canary overwritten | rc=4 | create_blob=-22, canary intact |
| unaligned 4097, 2^64-16, shareable 64 KiB, 4 KiB on a 4 GiB+4 KiB buffer | accepted (unaligned: rc=3) | accepted (unaligned: SEGV) | create_blob=-22 |
| exact, page-rounded (256 B in 4 KiB), fixed-address exact, shareable exact, large exact | rc=0 | rc=0 | rc=0 |
| the 157-byte fuzzer input | rc=0 | rc=1, ASan SEGV | rc=0 |

LeakSanitizer (two rejected blobs and one control per tree): no leak with the patch, on main and on 1.3.0. The harness-only tree without the free leaks the 40-byte object from `amdgpu_object_create()` for each rejected blob. CI-image jobs on main and on main with the patch all exit 0: `debian/x86_64_build_amdgpu`, `mesa check meson` (9 passed, 0 failed), an amdgpu `-Dwerror=true` build with `meson test` (9 passed, 0 failed), and an amdgpu `-Dwerror=true` build with vrend and the tests off. The meson-log warning lines are the same on both trees. `clang-format-diff-19` with `src/drm/.clang-format` asks for no change. Compared with r7 (Claude Fable 5.2's run on the same tree), 4 of 77 result lines differ, all of them ASan fault addresses of the 1.3.0 crashes. The README recipe ran as written on the final folder (Ubuntu 24.04.5, Podman 4.9.3, 14:27 UTC): RECIPE-EXIT 0, main rc=3 and rc=4, patched create_blob=-22. The harness and patch files haven't changed since.

Not tested: no lab host has an AMD GPU, so nothing ran on a real render node or with a QEMU guest. The MR is a Draft and asks @pepp for a run with a Mesa guest on an AMD GPU. A host whose page size is larger than the guest's wasn't tested either (the check rounds to the host page, as on msm and asahi). The QEMU paths come from reading QEMU v11.0.0.

## Council

Plan, patch and shape (item EXP-U35-F07, author Claude Opus 5.5 except round 7, Claude Fable 5.2):

| Round | Kind | Result |
|---|---|---|
| 1 | plan | blocking (11), answered |
| 2 | patch | blocking (4), answered |
| 3 | patch | clean |
| 4, 5, 6 | shape on the trees for 9dd17211, 8b5ac358 and 00f0626f | clean each time |
| 7 | plan (Fable 5.2's plan) | blocking (6), answered |
| 8 | plan | blocking (5), answered |
| 9 | patch (2c538391) | clean (GPT 6.3 Astra, Gemini 4 Neon) |
| 10 | shape on the shipping tree 16a0432c (ff1e0496) | clean: GPT 6.3 Astra and Gemini 4 Neon say ship, Gemini 4 Carbon timed out; tree in round-10/TREE.txt |

Merge request text (item EXP-U35-F07-MR):

| Round | Result |
|---|---|
| 1-3 | blocking (10, 4, 2), answered |
| 4 | incomplete (1 valid critique) |
| 5, 6 | clean |
| 7 | incomplete (one of the two critiques from the author's own model) |
| 8 | incomplete (only Gemini 4 Neon answered, 3 blocking), all applied: the text was written again from the final diff for this round |
| 9 | blocking (3): the fold 2 strace comment, QEMU's build and run versions; fixed |
| 10 | blocking (2): QEMU's EGL display and the exact build range; fixed. Also the arbiter round after four rounds: all three critics kept the layout |
| 11 | incomplete (only Gemini 4 Neon answered: 0 blocking, 4 non-blocking points, all applied) |
| 12 | clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, 0 blocking); three of its non-blocking points fixed inaccurate comments and command lines in the folds |
| 13 | clean (GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, 0 blocking); Astra's one non-blocking point fixed a path in the fold 1 comment |
| 14 | clean (3 valid critiques, 0 blocking points), on the text from before the 15 Dec rule that puts testing into a bold spoiler |
| 15 | blocking (3 valid critiques, 2 blocking points): the new layout, with testing in the spoiler. Both points were one factual error in the spoiler (the mock described as sitting at the ioctl boundary; `fuzz_drm.c` defines the libdrm and libdrm_amdgpu functions and neither library is linked); fixed, with three more sentences reworded and one moved |
| 16 | clean (3 valid critiques, 0 blocking points): openai/gpt-6.3-astra ready; ai-gateway/gemini/gemini-4-neon ready; ai-gateway/gemini/gemini-4-carbon ready |

The prose council passed the skill's four rounds: rounds 4, 7, 8 and 11 were incomplete, and round 8 judged the rewritten text. The blocking points of rounds 9 and 10 were factual errors shown by evidence, so they were fixed, not arbitrated. Rounds 13 and 14 confirmed fold fixes after the clean round 12. Round 15 judged the layout that the 15 Dec rule asks for (marmarek's steer and the user's rule: testing goes into a bold Testing and verification spoiler above the plain trace folds). Its blocking point was a factual error introduced in that round and shown by the harness source, so it was fixed rather than arbitrated, and round 16 confirmed the fix. The posted title and body are byte-identical to round 16's inputs. Every round has its RESPONSES.md.

Style checks on the final texts (`final-checks.txt`, 21:51 UTC): `--kind pr-body --repo virgl/virglrenderer` with the title, 0 failures, 1 warning: S6 on the `Models used:` line, which the disclosure rule keeps as one line naming every model. The `testing-visible` warning that the round-14 text drew from the checker of 17:25 UTC is gone. The proof README with `--kind issue`: 0 failures and the same warning. `tested-paragraph.md`: 0 failures, 0 warnings.

## Model record

Taken from the transcripts' per-message model (attempt-1 to attempt-11 and this session's out.jsonl on aws2), the finder and verifier lanes' transcripts, and the critics' session logs.

| Step | Model |
|---|---|
| Finding (lane EXP-U35) | Gemini 4 Carbon (fuzz target, 14 Dec 10:25 UTC) and Gemini 4 Neon (finding-07 files, 12:28-12:37 UTC), with fuzz-target edits by Claude Opus 5.5 (11:18 UTC) |
| Verification (EXP-U35-ver) | Gemini 4 Carbon (28 messages) and Gemini 4 Neon (19) |
| Independent review (EXP-U35-XFAM) | Claude Opus 5.5 (35 messages): F07 confirmed `[sec:mid]` |
| Patch code | Claude Opus 5.5 (14 Dec 15:38 UTC, as the refusal fallback after Claude Fable 5.2 declined), derived again from the source, unchanged, by Claude Fable 5.2 (15 Dec, session 6) |
| Commit message | body and trailers by Claude Fable 5.2 (15 Dec, session 6); Claude Opus 5.5 removed the two `Assisted-by:` trailers that named Gemini models (session 7, plan round 8) and rewrote one sentence (session 9, patch round 9) |
| Harness | `fuzz_drm.c` (the GPU mock and fuzzer target) by Gemini 4 Carbon (EXP-U35, 14 Dec 10:25 UTC), edited by Claude Opus 5.5 (11:18 UTC); `verify_virgl.c` (the cases) by Gemini 4 Carbon (EXP-U35-ver, 14:03 UTC), edited by Claude Opus 5.5 (this lane, 15:41 UTC); `run-all.sh`, `run-harness.sh`, `run-ci.sh` by Claude Opus 5.5 (14 Dec, session 1), byte-identical in every run since |
| Tests and proof runs | Claude Opus 5.5 (runs r3, r5, r6, r9 and the 15 Dec recipe runs), Claude Fable 5.2 (run r7 and the 14 Dec recipe runs) |
| MR text | written again from the final diff by Claude Opus 5.5 (15 Dec, sessions 9 and 10), after Claude Fable 5.2's revision of 14 Dec 19:00-22:16 UTC; laid out again with the Testing and verification spoiler by Claude Opus 5.5 (session 12, 21:25 UTC) |
| Proof README | Claude Fable 5.2 (14 Dec 19:00 UTC rewrite), facts and hashes updated by Claude Opus 5.5 (sessions 9 and 10) |
| Council critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 (patch rounds 1-5, MR rounds 1 and 3) and Claude Opus 5.5 (plan round 7, MR rounds 4 and 5, and the Anthropic slot when it answered as Opus) |

The `Models used:` line in the MR body: `Models used: finding by Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5, verification by Gemini 4 Carbon and Gemini 4 Neon, independent review by Claude Opus 5.5, patch by Claude Opus 5.5 and Claude Fable 5.2, tests by Claude Opus 5.5 and Claude Fable 5.2 using a harness by Gemini 4 Carbon and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5 and Claude Fable 5.2.`

Sessions of this lane (per-message model, answered messages):

| Session | Span (UTC) | Model, messages |
|---|---|---|
| 1 | 14 Dec 14:52-14:59 | claude-fable-5-2, 15 |
| 1 | 14 Dec 15:00-16:48 | claude-opus-5-5, 240 (refusal fallback) |
| 1 | 14 Dec 17:02:08-17:03:32 | gemini-4-neon, 3: reads only |
| 2 | 14 Dec 17:04-17:19 | claude-fable-5-2, 23 |
| 2 | 14 Dec 17:27-18:46 | claude-opus-5-5, 67 |
| 2 | 14 Dec 18:52-22:17 | claude-fable-5-2, 56 |
| 3 | 15 Dec 03:05-03:06 | claude-fable-5-2, 4 |
| 3 | 15 Dec 03:08:36-03:55 | claude-opus-5-5, 84: the span the orchestrator asked to redo |
| 4, 5 | 15 Dec 07:21-07:34 | claude-fable-5-2, 10, reads only, then provider errors |
| 6 | 15 Dec 09:34-10:00 | claude-fable-5-2, 54 |
| 7 | 15 Dec 10:19-11:01 | claude-opus-5-5, 97 (writer gate) |
| 8 | 15 Dec 11:10-13:04 | none: every turn failed with a provider error |
| 9 | 15 Dec 13:39-14:27 | claude-opus-5-5, 56 (writer gate) |
| 10 | 15 Dec 14:36-17:11 | claude-opus-5-5 only (writer gate), 132 messages; then provider errors until it ended at 17:16, before STATUS |
| 11 | 15 Dec 18:48-18:51 | none: 20 turns, all provider errors (Bedrock 503), no tool call |
| 12 | 15 Dec 21:07-22:00 | claude-opus-5-5 only (writer gate), 79 messages up to 21:57 and a few more for the sync and STATUS: state check, upstream and duplicate checks, the MR text layout, prose rounds 15 and 16, queue item, this summary, cleanup, STATUS |

## What was redone after model changes

- Gemini span, 14 Dec 17:02:08-17:03:32 UTC (3 messages of Gemini 4 Neon): its tool calls were reads only (prompt.md, two critiques, listings, a README diff, a model count). No file changed, so nothing Gemini-written exists in this item.
- Opus span of 15 Dec 03:08:36-03:55 UTC, while Fable 5.2 was down: redone by Claude Fable 5.2 in session 6 (09:34-10:00 UTC). It derived the code and the rebase onto 00f0626f again (commit a7ae41da, tree 16a0432c, message by Fable), rewrote PLAN.md and ran proof run r7. The span's other files were replaced later: SHAPE-TREE.md, the shape round 6 answers, the prose round 5 answers, mr-body.visible.md, models-line.txt, make_traces.py, the proof README and tested-paragraph.md edits, the r6 run wrappers, RESULTS-r6.md, prose rounds 6 and 7, the queue draft, SUMMARY.wip.md and sync_lane.sh. None of them is a deliverable now.
- From 10:16 UTC on 15 Dec the writer gate found Fable 5.2 and Fable 5.1 unavailable and started sessions 7, 9 and 10 on Claude Opus 5.5. Under the 15 Dec rule (AGENTS.md section 2: while Fable 5.2 access is constrained, Fable 5.1 or Opus 5.5 write), Opus 5.5 is the writer for those sessions and is named as `council.py --author`. Written there: the commit amends (trailers, then one sentence: 2c538391, then ff1e0496), the patch and bundle export, PLAN.md's decision and prose-round sections, shape round 10, proof run r9 and RESULTS-r9.md, the MR text, the proof folder pf-r9, the recipe rerun, the answers of plan rounds 7-8, patch round 9, shape round 10 and prose rounds 7-14, the final sync script, the queue item and the first version of this summary.
- Session 12 (from 21:07 UTC, Claude Opus 5.5 under the same rule) wrote the MR text's new layout (`mr-body.visible.md`, the new `testing.md`, `mr-body.md`), PLAN.md's last section, the answers of prose rounds 15 and 16, `final-checks.sh`, the assembler's new argument, the sync script's file list, the queue item's base, target, push note, text credit and prose fields, the session-12 notes, this summary's updates and STATUS. The patch, bundle, title, model line, trace folds and proof folder are byte-identical to session 10's.

## Duplicate check

Last run 15 Dec 21:15 UTC. Upstream: the diffs of all 63 open MRs (64 at 14:50 UTC; !1744 was merged since), plus MR and issue searches for `blob_size`, `amdgpu_renderer_get_blob`, `Invalid blob size`, `blob size`, `amdgpu`, `munmap` and `map_fixed`. None adds the amdgpu GEM blob-size check (the same result as every scan since 14 Dec). Open MRs touching `amdgpu_renderer.c` are !1651, !1414 and !1413, none of them on this path. Ours: tracker `docs/submissions.md` (6ba87e62, 20:54 UTC) has no virglrenderer entry; the judge queue holds this lane's own EXP-U35-F07-FABLE item (session 10's version, replaced by this one) and the superseded EXP-U35-ver item with its hold note; a GitHub search for author:faycalbaklouti virglrenderer gives 0; gitlab.freedesktop.org has no user faycalbaklouti. Not a duplicate.

## Cleanup

Session 12 started no VM and no container. It removed the 4.18 GB Mesa CI image this lane had pulled into root's Podman storage on aws2 (image 2d4242e77538, no container used it). aws3 and aws4 didn't answer ssh at 21:09 and 21:17 UTC, so their state rests on session 10's record. Session 10 removed this lane's old run folders on aws4 (`/srv/e2e/runs/EXP-U35-F07-FABLE`, `-r5`, `-r7`, 46 MB each, their logs already copied into the lane dir) and the recipe scratch on aws2 (`tmp/recipe-r9`, 141 MB) were removed. No process of this lane is left on aws2 or the lab host. The blobless clone and its worktrees stay in `tmp/` on aws2 (114 MB) for a later rebase or shape round and can go once the MR is posted.

## Follow-ups (tracker only, not in this MR)

- msm, asahi, i915, panfrost and panthor return on a blob-size mismatch without freeing the object the lookup already removed from the blob table (the leak this patch avoids for amdgpu).
- A run on an AMD GPU with a Mesa guest (an AWS g4ad instance would do) before the MR leaves Draft.
- F05 (GEM blob created before the shmem blob, a NULL write) stays a separate tracker note.
- The strace filter in `run-harness.sh` drops calls that `strace -f` splits between threads; a future harness change could join `<unfinished ...>` and `resumed` lines. The published logs keep the complete strace output.
