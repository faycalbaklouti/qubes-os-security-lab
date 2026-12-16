# RESUBMIT-V3-mirage-mirage-qubes: summary

Lane model: Claude Opus 5.5 (anthropic/claude-opus-5-5; all 508 assistant messages in out.jsonl, no refusal fallback). Fable 5.2 is constrained.
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T05:13Z (no compaction since). There is no repository guide for mirage-qubes (no references/repos/mirage-qubes.md, no Mirage family guide), so I used the repository's own history.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [mirage/mirage-qubes#84](https://github.com/mirage/mirage-qubes/pull/84) | rewrite: every line written again in this lane (the MV2 transcript isn't on aws2). After shape round 2, `read_line` uses the existing `split` helper | 4 -> 4 (same split, new messages), head 60a50fec, tree db789b82 | 4 files, +8/-14 -> 4 files, +11/-22 (net -6 -> -11) | no test suite in the repository; each commit passes `dune build @install` and `dune runtest`; bare-metal run repeated on the final tree (before/after plus firewall ProxyVM regression), results match the 12 Dec record | proof-for-publish/mirage__mirage-qubes__84-rework/ | JUDGE-QUEUE/items/RESUBMIT-V3-mirage-mirage-qubes-PR-84.json (pr-revision) |

No duplicate: #84 is our own open PR. Issue #85 (ours) holds the remaining #83 questions, and no other PR touches this code.

## Council

- Round 1 (plan, GPT 6.3 Astra): blocking, 5 points. Accepted: describe the `Msg_chan` check as an error change only, run `dune build`/`runtest` per commit, compare full tree hashes, and put testing in the bold fold. Rejected with reasons: dropping commit 4 (it is #83 item 1, and #85 says #84 handles it), changing the title, and `Related to #83` instead of `Fixes` (#85 holds every remaining item).
- Round 2 (shape, GPT 6.3 Astra, tree 415f0f9c): shrink. `read_line` repeated the arithmetic of `RExec.split`, so it now calls `split` (fixed in the owner).
- Round 3 (shape, GPT 6.3 Astra, tree db789b82ed629f4273de3b150ffa4b114cb708ff): ship.
- Body round 1 (cut-only prose with a reader test, GPT 6.3 Astra): clean. I took 12 cuts unchanged and restored nothing.

## Models per step

- Finding: unknown (attribution.json after DEEP-ATTRIB).
- Verification: Claude Opus 5.5 (earlier L6-e2e-mirage and MV2; the new bare-metal run, per-commit builds and unikernel builds in this lane).
- Code: Claude Opus 5.5 (this lane).
- Review: earlier Claude Opus 5.5 (MV, JQ-MV2); this lane's council GPT 6.3 Astra (four rounds).
- Text: body drafted by Claude Opus 5.5 via prose_writer and cut by GPT 6.3 Astra. FACTS.md, commit messages, fold lines, disclosure and proof README by Claude Opus 5.5. The original body (Gemini 4 Neon) is fully replaced.
- Kind judgement: [bug:low] kept (JQ-MV2, Claude Opus 5.5; agreed by GPT 6.3 Astra in round 1).

## Style-check WARNs answered

- commit-msg, all four: "an unprefixed subject is a capitalized sentence". The repository's subjects are lowercase prose ("update CHANGES", "fix raise error, our qrexec request_id ..."), so they stay lowercase.
- shape: "33 changed non-test code lines (above 30 needs a written reason)". 22 of the 33 are deletions. The clipboard decoder drops an 11-line check for a struct gui-daemon never sends, and `read_line` drops its own index/sub code for `split`. The code shrinks by 11 lines.
- body: S6 long sentence on the disclosure line, which has to be one sentence.
- proof README: W11 identifier density on 11 lines and S11 on one. A proof page has to name the files, commands, packages and logs a reader opens to reproduce the run. Also an S6 on the disclosure line.

## Notes for the judge

- Sign the four commits and push only tree db789b82 (force-with-lease against 2660400). Title unchanged, no reply. Check OCaml CI on the pushed head: the anonymous API quota was used up here.
- The lab host still has the proof folder under proof-for-publish/. Replace PROOF_URL in body.md with its permalink.
- Lab use: perf2bm, 05:33-05:52Z, throwaway qubes e2e-rv3mq-* and kernel dirs, all removed (0 left), START/END NOTE lines in /root/e2e/SWAP.log, no dom0 package change, no host lock needed.
- Follow-up for the tracker, not in this PR: `GUI.connect` starts `debug_window` for window 0, which logs every event at info level, so decoded clipboard text now reaches the info log. That predates this PR (on `main` the clipboard never arrived).
