# Round 8 (plan) responses

Written 15 Dec 2026 by Claude Opus 5.5, the author of this round's PLAN.md revision. Two critiques are valid, from the two outside families: GPT 6.3 Astra and Gemini 4 Neon. The Anthropic slot (configured as Fable 5.2, answered as Opus 5.5 after provider errors) left a 181-byte non-answer. The Gemini 4 Carbon spare lost its connection to the provider at 10:47 UTC and left no review. Both count as not done.

## GPT 6.3 Astra (blocks)

B1. The page-size limit has to be visible. Accepted. The MR text gets one limitation sentence: the check rounds to the host page size, so on a host whose pages are larger than the guest's it can reject blobs the guest considers valid, and such a host wasn't tested. The round-7 answer left this out of the visible text. That decision is reversed, because a reviewer would ask about this case and D2.3 asks for a behaviour change beyond the fix to be visible.

B2. Dropping the strace exit lines would leave empty blocks, and the folds lack the commands. Accepted. The exit lines stay, and nothing is removed from the folds except host identity: host name, boot id, KSM state, kernel, and one reference to our planning notes in the subject of a harness-only commit. Each fold now opens with the exact commands that produced it, taken from run-harness.sh and run-ci.sh: the per-case command with its ASAN and UBSAN options, the LeakSanitizer command, the strace command, the CI job environment, and clang-format-diff. The strace fold also says what its filter shows, and that a blob the patch rejects is never mapped, so its block holds only process exits. The per-case logs stay linked in the proof folder.

NB, problem wording ("in two directions" conflated, "which removes VMM mappings" assumes they exist). Accepted. PLAN.md now says the two mapping paths use the sizes differently, and that unmapping "can remove" adjacent mappings. The MR text uses the same conditional form.

NB, renderer-local validation and no overflow branch. Agreed, no change.

NB, "LeakSanitizer shows 40 bytes and the buffer leaked". Accepted. The text now says LeakSanitizer reported one 40-byte allocation from `amdgpu_object_create()` for each rejected blob. The unreleased buffer follows from the destructor and wasn't measured by the mock.

NB, option C wording. Accepted in PLAN.md: putting the object back keeps it available for another lookup or for context teardown, and the one-time contract allows consuming it on failure.

NB, keep one commit, the subject, the cleanup explanation and `Fixes:`. Agreed.

NB, keep "Found by fuzzing.", use the `Assisted-by:` form, put the full attribution in the MR. Agreed, see Neon B1.

NB, keep the external harness, and describe the shareable and large-buffer controls as creation tests. Accepted in the README and in the MR fold notes. The release-only fuzzer failure stays labelled in the fold summary.

NB, "CI runs in the project's CI image" can read as an upstream pipeline. Accepted. The text says I ran the jobs locally in the project's CI image, and it reports only what their own logs show.

NB, separate the QEMU reading from the harness observation, name only QEMU, keep the Draft, the tag and one table. Accepted, in the security-grounds paragraph.

NB, the two brief sentences. Accepted in a form close to Astra's: "No Qubes OS release ships the amdgpu native context." sits next to the proof link. "As a pseudonymous contributor I can't certify the DCO, so the commit has no `Signed-off-by`. Please take the patch over if the project needs one." ends the visible text and doesn't say the project requires one.

CHOICE B: agreed.

## Gemini 4 Neon (blocks)

B1. Four `Assisted-by:` trailers, two of them Gemini. Accepted. Upstream's one `Assisted-by:` precedent (ec7b7cd9, !1685) names the model that helped write the commit, and the AI-found fixes (9368c896, 375e6cb9, 1b4259cc, 54b362cd) carry one attribution line each. The Gemini models found and verified the bug and wrote none of the submitted patch. The commit therefore keeps "Found by fuzzing." and only the trailers of the two models that wrote the code and the message: `Assisted-by: Claude:claude-opus-5-5` and `Assisted-by: Claude:claude-fable-5-2`. The MR body's `Models used:` line names every model for every step. This changes only the commit message; the tree stays 16a0432c.

B2. The fold plan: commands, the scrub list, strace completeness. Accepted, as for Astra B2. The scrub covers `ksm_run`, the kernel string and the planning-note reference. Two parts are not taken. The container paths under `/w/` stay, because the published recipe mounts the run folder at `/w`, so they are part of the commands a reader runs. The harness-only commit hashes stay too (reverted, 1.3.0 with the patch, the check without the free), since they identify what ran; each line also gives its tree hash, which a reader can check. The hash of the submitted commit changes with B1, so the proof runs once more, on the final commit after the shape round, as the brief orders. The folds then show the submitted commit.

B3. Security grounds. Accepted. The attacker is "a malicious guest". The precondition names virglrenderer 1.3.0 or later, built with `-Ddrm-renderers=amdgpu-experimental`, next to the QEMU 11.0.0 options and the AMD GPU. The paragraph keeps the two evidence tiers apart in separate sentences: what the harness showed, with GPU access mocked, and that QEMU reaching these calls comes from reading its source. It is three to five short sentences.

NB, first-person untested sentence and a split verification sentence. Accepted: "I have no AMD GPU, so nothing ran on a real render node or with a QEMU guest." stands apart from the sentences on what ran.

NB, place of the two brief sentences. Accepted: both sit in the visible text, before the folds. The `Models used:` line and `Written with AI assistance.` come last.

NB, the three table rows. Accepted as Neon lists them: the oversize blob, the undersize blob with `map_fixed`, and the exact and page-rounded controls. The "without" column gives only what main shows. The 1.3.0 SEGV appears only in the README and the folds.

NB, the commit body. Not taken. The body already says that the mismatch concerns blobs that aren't shareable and that `virgl_renderer_resource_map()` "reports more memory than it mapped". The rounding is explained by the code comment the check carries, which msm and asahi carry too. The body stays as Claude Fable 5.2 wrote it, apart from the trailers.

NB, D0 faults in PLAN.md. Fixed where they could carry over: the possessives on code, "virgl_context.h:104 calls" (now the header comment), and the long Problem bullets.

CHOICE B: agreed.

## Claude Opus 5.5 in the Fable slot, Gemini 4 Carbon (spare)

No review from either (see above). Counted as not done.

## Decision

Option B stays, and the code is unchanged (tree 16a0432c). The commit message loses the two Gemini `Assisted-by:` trailers (Neon B1), giving commit 2c538391. `git diff --shortstat` against main 00f0626f: "1 file changed, 11 insertions(+)" before and after this round. PLAN.md records the decision. Next come patch round 9 on the amended commit, shape round 10 on its tree, the final proof run on that commit, and then the prose rounds on the new merge request text.
