# DOCS-PROOFS-08-A2 lane notes

skills loaded: clear-human-communication, qubes-description-quality, qubes-code-quality, qubes-submission-council 2026-12-18T04:13Z (no context compaction in this session, so no reload was needed)
writer model: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at start, family.note 2026-12-18T04:10:57Z)
host: qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636
guide read: none needed; this lane edits only tracker documents, no code in a QubesOS repository

## Base and inputs

- Base: tracker `main` 759bdc744cffbcccac70b12f900324e47589ff64 (2026-12-18 03:43 UTC). No commit after it touches the 26 files.
- The predecessor folder `DOCS-PROOFS-08/` does not exist on the lab host, so nothing was reused.
- Sources: `docs/submissions.md` (02:01 UTC), GITHUB-SNAPSHOT (taken 03:36:57Z), JUDGE-QUEUE done/ and held/ notes, the upstream
  clones under /srv/qubes-lab/repos (qubes-manager, qubes-builderv2, qubes-app-linux-usb-proxy), and 18 anonymous GitHub API
  calls (rate limit 60/h; the first check showed 60 left).
- Sibling lanes DOCS-PROOFS-01-A2 and DOCS-PROOFS-07 (done, published) set the shape of the pages and gave the checks
  (guard.py, measure_tables.py).

## Decisions

- Page shape: lead (what breaks, what was shown, where it ran), a dated status paragraph, a result table that fits 390 px,
  the decisive log lines, setup, not covered, files, and one disclosure sentence.
- Lab qube names are kept only inside verbatim blocks and file names. Prose uses roles plus "names starting with e2e-... in
  the logs", as the published usb-proxy#65 record does. Each removed name has a guard exception with its reason.
- The literal `/srv/qubes-lab/runs/...` was dropped from prose (style-check FAIL "internal path"); the sentence keeps its
  meaning. Pages whose logs contain no such path drop the scratch-path clause.
- KSM is always stated together with "nothing here depends on timing or memory" (style-check rule).
- Screenshots embedded only after viewing them: 484 paste pair, 10433 dialog pair, 10996 crash pair.
- The btrfs heading "A fix, and what was tested of it" is kept: four tracker files link its anchor.
- Models sections (11391, btrfs, 156, fw-apply-ok) are appended byte for byte from the base.
- 5554: the same-port replacement limit is named under Not covered with a link to the public fact sheet; its live log is not
  published, and the page says so.
- 11387: the base listed `build/` files that are not in the folder; the page links the copy under `work/QI-fix/...`.

## Council

- Round 1 (prose, GPT 6.3 Astra cut and reader): clean. 61 cuts, applied by hand with changes listed in round-1/RESPONSES.md;
  four reader questions answered with one sentence each.
- Round 2 (prose, GPT 6.3 Astra cut and reader): clean. 35 cuts; about two thirds applied, the rest rejected with reasons in
  round-2/RESPONSES.md; five fixes for the reader's questions.
- Round 3 (prose, GPT 6.3 Astra cut and reader): clean. 34 cuts, none applied, to keep the reviewed text; reader points
  answered in round-3/RESPONSES.md.
- After round 3, four one-line corrections (notes/interdiff-r3-final.diff): the search lead narrowed back to the base's
  "`[` or `(`", the dvm-appmenus KSM state restored (found by checks/keywords.py), the linux-utils 156 tree line, and the
  5554 paraphrase of the maintainer. council.py caps at round 3 without GRANT-ROUND-4, so no fourth round ran; SUMMARY.md
  says so for the judge.
