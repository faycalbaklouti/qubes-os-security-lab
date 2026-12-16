# FINDINGS-EXP-U31-A2 notes

Lane moved from FINDINGS-EXP-U31 (stranded on lanes4 since about 19:59Z on 15 Dec). Writer: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at start, 2026-12-16T11:31:21Z).

skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council 2026-12-16T11:32:48Z
guide read: none exists for faycalbaklouti/qubes-os-security-lab in qubes-code-quality/references/repos (checked 11:33Z); the skills' general rules applied.

- 11:35Z stranded lane state: only STATUS in its lane dir; its drafts are in COUNCIL/FINDINGS-EXP-U31 (round-1 inputs: docs.patch with the 35-file set; round-3 inputs: the latest two pages and EVIDENCE.md). Round 3 had 11 blocking points and no RESPONSES.md.
- 11:37Z duplicates: no EXP-U31 page or proof folder in the tracker, nothing in docs/submissions.md, nothing naming EXP-U31 in the JUDGE-QUEUE.
- 11:40Z clone at BASE 29835fdd9; the round-1 file set applies cleanly.
- 11:45-12:05Z every published raw file compared with its source; scrub fix in scripts/run_bare_metal.sh line 212; new source checks clean-paths-check.log and kernel-recheck.log; every cited range checked.
- 12:05-12:12Z pages rewritten from the round-3 drafts with all round-3 points answered (PRIOR-ROUND3-RESPONSES.md).
- 12:14Z council round 1 (prose): clean; 12:23Z round 2: clean. Final pages = round-2 cut texts with the changes in round-2/RESPONSES.md.
- 12:31Z docs.patch (37 files) built; git apply --check passes on a clean worktree at BASE and reproduces the pages byte for byte.
