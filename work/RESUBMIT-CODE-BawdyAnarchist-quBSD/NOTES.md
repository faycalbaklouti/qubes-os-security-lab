# Lane RESUBMIT-CODE-BawdyAnarchist-quBSD: notes

Model: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; `family.note`: "writer model anthropic/claude-fable-5-2 -> anthropic/claude-opus-5-5 (writer gate)"). Host <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330. The lane context calls the lane host aws2, but this boot_id is the machine the `aws4` alias reaches (32 vCPU, `/dev/kvm`); the `aws2` alias reaches `qubes-lab-aws2` (boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636). Checked by the first run and again in session 2 (13:31Z).

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T11:32:07Z

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T13:55Z (session 2, before any edit)

guide read: none exists for quBSD (no `references/repos/quBSD.md`, no `STYLE-*/repos/quBSD.md`; `references/repos.md` doesn't list it). I measured the repository's norms from its own history instead (`PR-14/REPO-NORMS.md`), 2026-12-15T11:40Z.

## Timeline (UTC, 15 Dec)

- 11:31 lane start; rules, skills, judge-queue README and DUP-999 INSTRUCTIONS read.
- 11:35 GitHub snapshot (taken 11:00Z): #14 open, no reviews, no comments, no labels; head 286891d.
- 11:37 `git ls-remote`: upstream `main` is 54b18b3 (was ff1a077); PR head unchanged. Blobless clone in `tmp/work/qubsd` (3.8 MB).
- 11:40 `xephyr-xclip.c` read in full (875 lines); spec and sibling `qubsd_xclip.c` checked; no commit under `c_code/` since ff1a077.
- 11:43 identity checks (`PR-14/logs/identity-checks.txt`); style-check commit-msg and shape both 0/0.
- 11:50 DECISION.md: keep.
- 12:56-13:01 council round 1, `--kind shape`, on tree 30ed3291: GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, each answered by its own model; all `ship`, 0 blocking points. 13:06 TREE.txt. The first run then stopped ("20 assistant turns in a row ended in an error", `attempt-1/end.reason`) before RESPONSES.md, FACTS.md, the queue item and STATUS.
- 13:27 session 2 (long-lived). 13:31 state check: this lane started no VM, job, lock or monitor; the 12 Dec FreeBSD VM of lane QUBSD-14 isn't running (no pid file, no FreeBSD qemu); the qemu processes on this host belong to other lanes' labs.
- 13:42 `git ls-remote`: `main` 54b18b3, PR head 286891d, both unchanged. GitHub snapshot of 13:08Z: no comment, review or label on #14.
- 13:45 code read again (flags, `reset_g_clip()`, `handle_focus_change()`, the event switch); the owner note stands. Attribution (RESUBMIT-ATTRIB): finding unknown; verification, patch and review Claude Opus 5.5; the current body has text by Gemini 4 Carbon and Gemini 4 Neon too, so the prose step writes it again.
- 14:10 DECISION.md corrected (activity check, test coverage: lease expiry wasn't exercised either, checker reference per Neon); PLAN.md; round-1 RESPONSES.md; FACTS.md; push.md.
- 14:14 bundle `quBSD-14-keep.bundle` built and verified in a fresh upstream clone (`bundle-verify.txt`). 14:15 `style-check --kind commit-msg` and `--kind shape` on HEAD 286891d: 0 failures, 0 warnings, tree 30ed3291.
- 14:25 queue item `RESUBMIT-CODE-BawdyAnarchist-quBSD-14` (pr-keep).

## Owner note (C1.2)

See `PR-14/DECISION.md`. Owner: `process_x_events()`, `XI_RawKeyPress`/`XI_RawKeyRelease` branches, `c_code/xephyr-xclip.c` lines 759-773. Places this patch changes: lines 771 and 773.

## Duplication counts (C3.7)

- `g_clip.ctrl_dn =`: 2 places on base, 2 on head.
- `g_clip.shift_dn =`: 2 places on base, 2 on head.

## Size

`git diff --shortstat ff1a077 pr14`: 1 file changed, 2 insertions(+), 2 deletions(-). Before and after this lane: the same (code kept).

## Observations left out

- The spec says the copy lease is 10 seconds; `COPY_LEASE_MS 20` in the code gives 20 seconds. Documentation mismatch in upstream code, no user impact: no note, no submission.
- The older head 86d7cc8's `chflags -fRh` bug is history; it isn't on the PR any more.
