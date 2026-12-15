# Round 1 responses (prose: MR title and body), EXP-U35-F07-MR

Author: anthropic/claude-opus-5-5 (refusal fallback of anthropic/claude-fable-5-2). The body reviewed here was
assembled at 16:14Z from the first harness run; the revised body is assembled from the rerun with neutral case
names (16:27-16:29Z) and the regenerated folds.

## openai/gpt-6.3-astra

Its answer is a status line ("0/5 done ...") with no critique; the council counts it as failed. Nothing to answer.

## ai-gateway/gemini/gemini-4-neon (blocks submission)

B1 `<TRACKER_PROOF_URL>` placeholder: the link can exist only after the judge publishes the proof folder (this lane
  has no credentials), so it stays a placeholder, now a bare token `TRACKER_PROOF_URL` that GitLab won't swallow
  as a tag. The queue item makes "publish, then replace the token with the README commit permalink and check it
  opens logged out" a step before posting.
B2 internal IDs in the folds: FIXED. The harness was rerun with neutral names (`oversize-unmap`,
  `undersize-map-fixed`, `fuzzer-input-blob-size.bin`, contexts `blob-size-*`); the folds come from that run and
  contain no `f07`, `t2-` or lane IDs (checked with grep).
B3 commit hash in the "After" fold: FIXED with a legend line: "tree ba2d71cae912 is also the tree of the
  submitted commit 7342aab37bec; only the commit message changed after this run". The tree is what the harness
  built from (`git archive` of that tree).
B4 strace excerpts dropping lines: FIXED. The excerpts are now built from the raw strace files with the split
  "<unfinished ...>"/"<... resumed>" calls joined per pid; they show both shared mappings, the munmap on them and
  the main process's exit status. Only the "Before" fold carries them (on the patched tree the blob is rejected
  before anything is mapped); the full traces are in the proof folder.
N1 subject length (S2) and MAP_FIXED wording: FIXED: "An amdgpu native context lets a malicious guest make the
  VMM process unmap or map over the memory next to a blob mapping."; table row 2 "replacing the page after it".
N2 the "Security grounds:" label, the repeated boundary clause, `GEM_NEW`, the distro snapshot: FIXED. No label;
  `AMDGPU_CCMD_GEM_NEW` in backticks; the boundary clause now says whose memory it is ("belongs to the VMM process
  on the host"), which D4.1 needs; the distro list moved to the proof README, the MR keeps "off by default".
N3 the QEMU sentence (W7, missing defaults): FIXED: "QEMU 11 does this with `drm_native_context=on` (off by
  default) and hostmem and blobs enabled, as far as I can tell from its source."
N4 T6 and repeated facts: FIXED. "as the table below shows" and the run list are gone; the mock and the untested
  scope are stated once, after the table; one clause adds the leak check and the CI result. The revert arm stays
  in the proof folder only.
N5 the fix paragraph (S6, T6, "like msm and asahi"): FIXED: "With the patch, it compares the blob size with the
  page-rounded size of the GEM buffer and rejects a mismatch with `-EINVAL`, as msm and asahi do. Unlike them, it
  also frees the object, ..."
N6 fold volume: FIXED. Five folds (before, after, 1.3.0, leak check, CI); no revert fold; one short header per
  fold; the CI fold keeps only the job options, the test counts and the job results; no fuzzer-input line.
N7 title suffix and folds against local norms: kept, as the critic advises, per the standing rules.
N8 model line: FIXED. The text step names the fallback too: "text by Claude Opus 5.5 (fallback for Claude
  Fable 5.2)". The review list is checked against all council records before queueing.

## anthropic/claude-fable-5-2 (blocks submission)

B1 folds from the older run: FIXED (Gemini B2). B2 strace excerpts: FIXED (Gemini B4).
N1 placeholder: as Gemini B1.
N2 norms files: noted; the evidence used is virglrenderer's own history.
N3 lead with the guest and the effect: kept.
N4 "maps the size of the buffer" (W2): FIXED: "maps the buffer at its own size".
N5 "the effect lands" (W2): FIXED: "the memory that gets unmapped or overwritten belongs to the VMM process".
N6 the QEMU sentence: FIXED (Gemini N3).
N7 "as the table below shows": FIXED: "I reproduced both effects on 1.3.0 and main." ("reproduced", so the claim
  has its verb of evidence).
N8 the limitation stated twice: FIXED (once, after the table).
N9 run narration: FIXED: "... made the same blob calls a VMM makes, on main and 1.3.0:".
N10 "only checks": FIXED: "checks only".
N11 the free read as shared with msm and asahi: FIXED (Gemini N5).
N12 real guests and a question: ADDED: "Going by Mesa's source, its amdgpu virtio driver gives the blob the same
  size as the GEM buffer, so real guests should pass the check. Could someone with an AMD GPU confirm that?"
N13 "shmem blob" in table row 3: FIXED (dropped).
N14 revert fold: FIXED (moved to the proof folder).
N15 commit name in the folds: FIXED (Gemini B3).
N16 "after Claude Fable 5.2 declined": changed to "(fallback for Claude Fable 5.2)". Dropping the fallback
  entirely is REJECTED: the standing disclosure rule names refusal fallbacks.
N17 "independent review by Claude Opus 5.5": FIXED: folded into "verification by Gemini 4 Carbon, Gemini 4 Neon
  and Claude Opus 5.5".
N18 title suffix: kept.
N19 `/cc @pepp`: ADDED as one line before the model line, as this repository's MRs cc the area owner (!1636);
  pepp wrote 471447c8b35d. The judge may drop it if the posting policy says otherwise.
N20-N22 trade-offs (folds, Draft, separate text): kept as the critic advises.
