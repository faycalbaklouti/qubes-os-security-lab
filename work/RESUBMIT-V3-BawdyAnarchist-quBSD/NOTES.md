# Lane RESUBMIT-V3-BawdyAnarchist-quBSD: notes

Model: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; `family.note`: "Fable unavailable at start ... writer model anthropic/claude-fable-5-2 -> anthropic/claude-opus-5-5 (writer gate)"). Host `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. Transcript: `/srv/lanes/RESUBMIT-V3-BawdyAnarchist-quBSD/out.jsonl` on aws2.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T03:33Z (before the first read of the repository)

guide read: none exists for quBSD (no `references/repos/quBSD.md` in the code skill, no `STYLE-*/repos/quBSD.md` on the lab host, no entry in `references/repos.md`). The repository's norms come from its own history: the earlier lane's `REPO-NORMS.md` (15 Dec), re-checked here on `main` `19a380f` (no CI files, no test suite, broker built by hand, no component prefixes in subjects), 2026-12-16T03:44Z.

## Timeline (UTC, 16 Dec)

Steps 1 to 9 ran between the lane start (03:31) and 03:44, in this order:

1. AGENTS.md rules, the four skills, DUP-999 INSTRUCTIONS.md, REVIEW/PROOF/CLARITY rules and the judge-queue README read.
2. GitHub snapshot (taken 03:03Z): #14 open, not a draft, no comment, no review, no label; head `286891d`, one commit, 1 file, +2/-2.
3. Earlier rework RESUBMIT-CODE-BawdyAnarchist-quBSD read (DECISION, PLAN, FACTS, REPO-NORMS, push.md; held only because it predates the 15 Dec standards).
4. `git ls-remote`: upstream `main` `19a380f` (was `54b18b3` on 15 Dec), `refs/pull/14/head` `286891d` (= our fork's branch), `refs/pull/14/merge` `5b8aa89`.
5. Transcripts: no `/srv/lanes/QUBSD-14`, `/srv/lanes/JQ10` or `/srv/lanes/RESUBMIT-CODE-BawdyAnarchist-quBSD` on aws2.
6. Blobless clone of upstream in `scratch/work/qubsd`: no commit under `c_code/` in `ff1a077..19a380f` (38 commits, all shell scripts, docs and housekeeping); `main:c_code/xephyr-xclip.c` = `ff1a077:c_code/xephyr-xclip.c` = blob `076d9a39`; `pr14:c_code/xephyr-xclip.c` = blob `b9da3c19`; lines 771 and 773 on `main` still set 1.
7. Duplicates: `docs/submissions.md` lists only our #14 and #13; the only open PR on the repository is ours (anonymous API); search `xephyr` finds #13, #14 and the unrelated #9. Queue: `RESUBMIT-V3-ISSUES-other-1-quBSD-13` (issue edit of #13, `[sec:low]`, refers to #14), `PRIORITY-REJUDGE-20261215-BawdyAnarchist-quBSD-13` (held, superseded by that item), `QUBSD-14-pr14-rebase` and `QUBSD-14-issue13-comment` (done, 12 Dec).
8. The proof's `0001-xephyr-xclip.patch` applied to `ff1a077` gives blob `b9da3c19`: the PR's file is exactly the tested fix.
9. The maintainer's own words on the broker (issue #9, 24 Jul 2025): it "doesnt actually expose the clipboard to any other display until the user inputs a raw Keypress event only detectable on :0".
