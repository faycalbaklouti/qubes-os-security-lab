# Round 7 (plan) responses

Written 15 Dec 2026 10:40 UTC by Claude Opus 5.5. The lane's writer gate chose Opus 5.5 because Fable 5.2 and Fable 5.1 weren't answering, and the 15 Dec rule allows that. The plan in this round was Claude Fable 5.2's (09:53 UTC). Two critiques are valid: Claude Opus 5.5 (same family as the author) and Gemini 4 Neon. GPT 6.3 Astra returned a non-answer and the Gemini 4 Carbon spare was cut off. So round 8 reruns the plan round on the revised PLAN.md.

## Claude Opus 5.5

B1. No AMD GPU, so the MR is a Draft; rent a g4ad instance. Rejected for this lane, with a follow-up. The brief limits proof runs to the lab hosts under the capacity and lock rules. Renting a GPU instance on an AWS account is a spending and account decision that this lane can't make, and the lane holds no cloud credentials. AGENTS.md 6a covers this case: a blocker that needs the user is reported with what stands in for it, and a patch that can't be fully tested goes out only as a draft that says plainly what is untested. Accepted part: the untested sentence in the MR now gives the concrete reason (no AMD GPU, so no real render node and no QEMU guest), not "no lab host". Follow-up for the orchestrator in SUMMARY.md: one g4ad run (Radeon Pro V520) of the harness without the mock, and QEMU 11 with `drm_native_context=on`, would close the gap and allow dropping Draft.

B2. "Found by fuzzing." has no record behind it. Rejected, with evidence that round 7 lacked. The finder lane's report (`EXP-U35/finding-07/report.md`, Result section) says: "Found by Target 2 campaign `C1-mainfix-amdgpu` after ~100 min (3.8M executions): input `crash-fb598c7d` (157 B) created a `0x1000`-byte GEM BO, registered it as a `0x3d50`-byte blob, mapped and unmapped it". The libFuzzer harness is `fuzz_drm.c`, which Gemini 4 Carbon wrote and Claude Opus 5.5 edited. So a fuzzer found it first, and the line is true. It can't name the model in prose: upstream's form is "Found by Claude Opus 4.8." (9368c896, 375e6cb9, 1b4259cc), but `style_check.py --kind commit-msg` refuses model names in a commit body (Neon's point below). So the models go in `Assisted-by:` trailers in ec7b7cd9's form. That file is now a round-8 context file. In this harness the 157-byte input faults only on 1.3.0. On main it exits cleanly, because the over-unmap there hits nothing the process touches later. The plan now says so, and the MR text won't use that input as a main reproducer.

NB1. `ALIGN_POT` and `getpagesize()` don't appear in the file. Fixed in the plan: they come from `util/u_math.h` and `<unistd.h>`, which the file already includes. The commit message doesn't mention them.

NB2. Host page larger than guest page. Fixed in the plan: the must-keep list now has this case as a limit the fix shares with msm and asahi, accepted unchanged (0a13497d, suggested by Rob Clark). On such a host, a 4 KiB-page guest's small buffers would be refused. The plan leaves it out of the visible MR text, because nobody here has run the amdgpu native context on a 64 KiB-page host.

NB3. VERDICTS.md corrections 1 and 2. Accepted: the security grounds name only QEMU and give the whole precondition in one sentence.

NB4. Folds. Partly accepted: three folds instead of one per run. They hold the harness case table for all trees, the strace and LeakSanitizer lines, and the CI jobs with clang-format. The CI output stays folded because the standing rule asks for unit and CI output in folds. The strace fold drops the `+++ exited with 0 +++` lines of helper processes and says so. The raw log is linked.

NB5. The reason for the free belongs in the commit. Already done: the commit body says "Unlike them, also free the object. The lookup has already removed it from the blob table, so nothing else would free it."

NB6, NB7. Problem sentence (S6, D2.1) and the hidden agent (S3). Fixed in the plan's Problem section.

NB8. Model attribution. Accepted. The code was written by Claude Opus 5.5 on 14 Dec and derived again unchanged by Claude Fable 5.2 on 15 Dec (same tree, 16a0432c). The commit message is Fable 5.2's. The trailers name all four models that wrote part of the finding or the patch. From this session on, everything this lane writes is Opus 5.5's and goes to council.py as `--author anthropic/claude-opus-5-5`.

Council question. Drop the Signed-off-by sentence; fold the Qubes OS clause into the disclosure line. Partly accepted. The brief for this lane requires both: a note that no Qubes OS release ships this code, and a sentence that the commit has no Signed-off-by because the pseudonymous author can't certify the DCO, asking a maintainer to take the patch over if one is required. A critic can't overrule that, but the form can be the least intrusive one. So each becomes one short sentence at the end of the visible text, just before the `Models used:` line, and neither tells how the bug was found (D2.5). The conflict goes to the orchestrator in SUMMARY.md: both critics call the two sentences noise for this project, since 150 of the last 200 commits have no Signed-off-by.

CHOICE B: agreed.

## Gemini 4 Neon

B1. "Found by fuzzing." and the precedent citations. The provenance part is rejected with the finder's record (see Opus B2). The citation part is accepted: the plan now separates the two forms. 9368c896, 375e6cb9 and 1b4259cc credit a model in a "Found by" line, and ec7b7cd9 uses an `Assisted-by:` trailer. The model credit stays in trailers, as Neon advises, because the checker refuses model names in the body.

B2. The map_fixed direction and the VERDICTS.md corrections. Accepted. The Problem section now states the two directions apart: a blob larger than its buffer is reported and unmapped past the buffer, and a buffer larger than its blob is mapped with MAP_FIXED past the slot the VMM reserved for the blob. The commit body already said this correctly. The MR plan now carries all three corrections: only QEMU named; the precondition (QEMU 11.0.0 or later, `drm_native_context=on`, off by default, hostmem and blobs, an AMD host GPU, a build with `amdgpu-experimental`); and the 3f8af0ac history as one clause. The four security grounds come right after the opening sentence, and that sentence names no code.

B3. Drop both sentences. Same answer as the Opus council question: kept by the brief, one short sentence each at the end, conflict flagged to the orchestrator.

B4. Lab identifiers in folds, fold count, the fuzzer input, a visible example. Accepted except one part. The folds are generated from the run logs with host names, boot ids, KSM state and internal branch names removed. The tree labels are main, patched, reverted, 1.3.0, 1.3.0 with the patch, and "check without the free". Both the internal-name scan and `style_check.py` run on the final body. Three folds, as in Opus NB4. A visible table of at most three rows shows the decisive before and after. Not accepted: deleting the fuzzer-input rows from the folds. The folds stay complete output of the run, so instead the harness fold's summary says the input faults only on 1.3.0.

NB1. CI job name "mesa check meson". Rejected: that is the job's exact name (`.gitlab-ci.yml:495` at 00f0626f, `extends: .make_check_base`, `TEST_SUITE: make-check-meson`).

NB2. The headers note. Fixed (as Opus NB1). Printing `obj->base.size` as well: rejected. The new line prints the guest's `blob_size` and `blob_id`, like the other messages of this function. msm and asahi print neither size, and the code is unchanged since the clean shape round 6, so a cosmetic change would need a new proof run for no behaviour gain.

NB3. Explicit shmem control and a page-rounded map_fixed control. Rejected with evidence. Every mode of `verify_virgl.c` creates the shmem blob (blob_id 0) first and checks the result (`create_shmem()` in its three run functions, lines 55-57, 145 and 195), so all 12 of its cases per tree exercise it. The 13th case per tree is the fuzzer input. The check runs in `get_blob()`, before either map call. So the page-rounded acceptance (control-page-rounded, 256 to 4096) and the map_fixed acceptance (control-map-fixed-exact) together cover a page-rounded map_fixed blob.

NB4. `Fixes:` and history in the commit body. `Fixes: 471447c8b35d` stays. The 3f8af0ac and d27e04e8be6a history goes into the MR text as one clause. Fable's commit body stays as it is: it explains the bug, and the `Fixes:` line gives backporters the history.

NB5. The siblings' plain return stays out of this MR. Agreed: it gets its own tracker note.

NB6. `[sec:mid]` on the MR title only, and the actual writer models. Agreed.

NB7. D0 faults in the plan. Fixed where a sentence could carry into the commit or the MR text: possessives on code and programs, the passive mechanism, the cleft "what exists points to freeing", long sentences and stacked parentheticals.

CHOICE B: agreed.

## GPT 6.3 Astra

No review: a 199-byte answer without the required sections. Counted as not done.

## Gemini 4 Carbon (spare)

Cut off at the lane stop. Counted as not done.

## Decision

Option B stays, unchanged since round 1. `git diff --shortstat` against main 00f0626f: "1 file changed, 11 insertions(+)" before and after this round, since the code didn't change. PLAN.md is revised as listed, and round 8 reruns the plan round with the finder's report and these responses as context.
