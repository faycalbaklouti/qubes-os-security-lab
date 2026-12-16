# PREJUDGE-20261216-0441-4: SUMMARY

Judge: Claude Opus 5.5 (anthropic/claude-opus-5-5, no refusal fallback answered any turn). I wrote none of these patches or texts.
skills loaded: qubes-submission-council, qubes-description-quality, qubes-code-quality, clear-human-communication (04:44Z). There is no repository guide for unman/shaker under qubes-code-quality/references/repos/.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-unman-shaker-PR-36 (unman/shaker#36, pr-keep, `[sec:mid]`) | post | The live head 45a0870 and tree bf2de574 match the clean 16 Dec shape round. Nobody has commented or reviewed. The body is the round-3 cut text with recorded changes that add no unreviewed wording. The four security grounds come first, and every claim is on proof page 868a61c or in the repository. | body (pr-body): 0 failures, 1 warning (W11 on the default-`ask`-rule sentence; acceptable because those names are the precondition a maintainer needs to find the rule). commit-msg: 0/0. shape: 0/0, tree bf2de574 |
| RESUBMIT-V3-unman-shaker-PR-37 (unman/shaker#37, pr-keep, `[bug:mid]`) | post | The live head 8958e89 and tree a01e116d match the clean 16 Dec shape round. Nobody has commented or reviewed. The body is the round-3 cut text with two recorded factual corrections that the proof logs support. Every number is on proof page c0e3bac. There is no security paragraph. | body (pr-body): 0 failures, 0 warnings. commit-msg: 0 failures, 1 warning (false positive: the checker's prefix pattern doesn't accept the comma in `qubes-builder, qubes-doc:`, and the summary after it is lowercase; the posted commit is kept, so rewording would need a force-push). shape: 0/0, tree a01e116d |

## Evidence (final reads at 04:47Z)

- Live PRs (anonymous API, `git ls-remote`): both are open and not drafts. Heads are 45a0870 and 8958e89, and main is 963a992. Neither has an issue comment, a review or a review comment. Both commits show as verified on GitHub. In all of unman/shaker, the only open PRs are our #36, #37 and #38 plus #1 (a 2021 typo fix), so nothing duplicates either PR. The older item RESUBMIT-CODE-unman-shaker-36 is held, and this item supersedes it.
- Councils: COUNCIL/RESUBMIT-V3-unman-shaker-PR-36 and -PR-37 round-1 (shape, GPT 6.3 Astra, ship, clean). TREE files equal the live trees. Prose rounds 1-3 of both bodies are clean. The PR-37 plan round (16 Dec) had 3 blocking points about the text, and all are answered in RESPONSES.md.
- Changes after the round-3 cut, each recorded in RESPONSES.md:
  - #36 restores "I showed this on Qubes OS 4.3.2:". This is the security-grounds fact that the cut removed.
  - #36 declines cut 4. That brings back the reviewed input sentence word for word.
  - #36 deletes the sentence the reader called skimmable. The cause stays in the next sentence and in paragraph 1.
  - #37 reverts cut 7. The cut text said nodejs wasn't installed, but `logs/state-qubes-doc-patched.log` shows nodejs22 installed.
  - #37 changes "qube" back to "qubes". Proof table A used two qubes.
- Transcripts on aws2:
  - Lane `out.jsonl`: 315 assistant messages, all claude-opus-5-5.
  - Lane `attempt-1/out.jsonl`: 480, all claude-opus-5-5.
  - Writer sessions -PR-36, -PR-37 and -PR-37-r3: 3 each, all claude-opus-5-5.
  - lanes4 doesn't resolve, but nothing for these items ran there.
  - The code is the posted 12 Dec commits, kept. The proof pages and attribution.json give their author as not recorded, which is honest.
- Claims checked:
  - Before and after lines for #36 are in logs/test-main.log and test-pr.log at tracker 868a61c.
  - f67aea1 is unman's commit of 2022-11-16.
  - `git.spec` `%post` runs only on `$1 -eq 1`, so "applies it only on first install" holds.
  - For #37, the fingerprints, key dates, SHA-256 values, gh 2.107.0, `gpg-pubkey-7f38bbb5...-69d4e1f8` and the nodejs result line are in containers/checks-20261216.txt and logs/ at tracker c0e3bac.
- Tags: no PRIORITY-* or SEC-KIND-XFAM verdict covers unman/shaker, so both titles stay as posted.
- Saved outputs: `checks/` in this lane dir (sc-body-*, sc-commit-*, sc-shape-*, the bodies and commit messages I checked, and the verdict copies).

## Model record (this lane)

| Step | Model |
|---|---|
| All reads, checks, style-check runs, verdicts and this summary | Claude Opus 5.5 (anthropic/claude-opus-5-5) |
