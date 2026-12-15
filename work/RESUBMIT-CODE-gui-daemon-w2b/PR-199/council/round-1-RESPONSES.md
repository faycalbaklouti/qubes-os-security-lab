# Responses, RESUBMIT-gui-daemon-w2b-199 round 1 (plan)

Author: Claude Opus 5.5 (this lane). Valid critiques: GPT 6.3 Astra, Gemini 4 Neon. Gemini 4 Carbon timed out (900 s) and counts as not done. Choice after this round: B, unchanged.

## GPT 6.3 Astra

- B1 (the MFN checks go with the harness): accepted, verification only. The old head's stub test (`test-shmoverride.c`) now runs out of tree against each arm (`build/stubtest.sh`, log `build/logs/stubtest-199.log`): old PR head 3/3 PASS; `main` privcmd PASS, no-privcmd FAIL, locked FAIL; revision privcmd PASS, no-privcmd PASS (grant mapping works, the MFN request returns `MAP_FAILED` with EINVAL and `map_foreign_calls == 0`), locked FAIL; `main` again as `main`. "locked" is the cleanup inversion, unchanged on purpose (tracker note). A variant of the revision without the guard runs too, to show the case fails without it. Separately, a live probe runs against the installed `shmoverride.so` (below). Both are reported apart from the window tests.
- B2 (screenshots; which override the server loaded): accepted. Each nested X server starts after the package install, in its own mount namespace; the run records the mapped `shmoverride.so` (path, inode, sha256) from `/proc/<pid>/maps` and the package NEVRA, and takes full-screen screenshots of `:0` for the no-privcmd case on each arm. The `:0` check is described as a smoke test only: the running dom0 Xorg keeps the library it loaded at boot.
- NB1 (`#ifdef` count): accepted, 3 on base (declaration, open, cleanup) and 4 on head.
- NB2 (B over C): agreed; the guard comes before the allocation and reuses the NULL to `MAP_FAILED` conversion in `mmap()`.
- NB3 (A's trade-off): agreed; harness and Makefile out, cleanup inversion into a tracker note.
- NB4 ("user-reported and the maintainer is working with us" overstates): accepted; DECISION.md and FACTS.md now say that QubesOS/qubes-issues#9717 proposes tighter permissions on the `/dev/xen` devices, and that with a root-only privcmd an X server that can't open it loses qube windows too.
- NB5, NB6 (W1/T1, S3/S6): accepted for FACTS.md and the commit message, which now leads with the behaviour, one fact per sentence.
- NB7 (Python suite, evidence layout): the guide's unit tests cover `qubesguidaemon/` (the microphone extension), which no commit here touches; they run once per tree anyway. The base SHA (`4d8c2519`) and both shortstats are recorded; the body is written by the prose step from FACTS.md after the shape round.

## Gemini 4 Neon

- B1 (guard untested; no gntdev fallback missing): accepted. Stub test and no-guard variant as above; a live probe (`mfnprobe.c`) preloads the installed `shmoverride.so` in the same EACCES namespace, writes an MFN request into its `shm.id` file and maps `/dev/xen/gntdev`, expecting `MAP_FAILED` with EINVAL on the revision and no `shm.id` file (override off) on `main`. New must-keep case: a nested X server where `/dev/xen/gntdev` gives EACCES still starts, and the override turns itself off cleanly, on both arms.
- B2 (no PR text plan): accepted. FACTS.md gives the prose step the title with `[bug:low]`, the reason it stays `bug` although #9717 carries `security` (the PR changes no permission and shows no boundary crossing; it keeps qube windows working once privcmd is tightened), the first sentence without code names, no KSM or lab names in the text or folds, and the trailers.
- NB1 (count; sibling entry points): accepted. `assign_off()` only computes the size for `fstat()` and doesn't use `xc_hnd`; `descfunc()` and the cleanup path don't change. No guard is duplicated.
- NB2 (size estimate): the real diff is `1 file changed, 13 insertions(+), 5 deletions(-)`; the estimate holds.
- NB3 (links): accepted; PLAN.md links https://github.com/QubesOS/qubes-issues/issues/9717, https://github.com/QubesOS/qubes-gui-daemon/pull/178 and https://github.com/QubesOS/qubes-core-admin/pull/905.
- NB4 (D0 in the commit message): accepted; rewritten with fewer identifiers per sentence, contractions and the bare issue line. `style-check --kind commit-msg`: 0 failures, 0 warnings.
- NB5 (revision mechanics, repo, versions): accepted. One commit on `main` `4d8c2519`, author `faycalbaklouti`, no trailer; the judge signs the shape-reviewed tree. `check.sh` runs the CI command with `--extend-exclude artifacts/`. The lab run records the installed set before the swap and restores that same set, checked by header digest, instead of a hard-coded version.
