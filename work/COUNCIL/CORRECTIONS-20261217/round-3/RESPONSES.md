# CORRECTIONS-20261217 round 3: responses (author: anthropic/claude-opus-5-5)

Result of the round: clean (the reader restated the lead, 0 open reader points). This is the last round. The final docs.patch is this round's input, `inputs/docs.patch`, byte for byte (sha256 72af5ea013aed07c9d8e9e843fcb5c4b0a23f5fb9c95a298c219638358413122). No cut is applied, for the reasons below.

The cut text doesn't apply as a patch. Four cuts (12, 14, 17 and 18) replaced their first match, which is on a removed (`-`) line of the diff: `git apply --cached --check cut-docs.patch` fails with "patch failed: ...87-MEDIUM-OPTIN-qubes-ansible-restored-disp-mgmt-qube-gets-root.md:18". The final docs.patch passes the same check.

Scope rule (brief of 17 Dec): change only the lines the facts made wrong. Cuts of existing, accurate text are out of scope.

## Cuts (critic: openai/gpt-6.3-astra)

1. "Open pull request [Whonix/onion-grater#16](...) fixes it." Rejected, as in round 2 point 1: the subject has no article, and the sentence drops "open", which answered the round 1 reader's question whether #16 is merged.
2. "Each remote client gets upload events only for services it added ..." Rejected: without "With it," the sentence states current onion-grater behaviour, which is false (today every client gets every event).
3. "A three-part reference change ..." Rejected: same meaning, and the current row reads fine.
4. Prototype clause in the page 67 Fix row. Rejected: existing text, accurate, out of scope (round 1 point 4, round 2 point 2).
5. "The scan found only bytes the test had written." Rejected: it drops the qualifier "in the ranges it checks" that the proof README states (round 1 point 6).
6. "Builds without the first part also stopped the leak but failed ..." Rejected: same meaning.
7. "To prevent this, the upstream report changes only the first part ..." Rejected: the report doesn't change anything; it proposes all three parts with a stricter first part, as the current sentence says.
8. Prototype sentence of the page 67 Fix section. Rejected: existing text, accurate, out of scope (round 1 point 8, round 2 point 6).
9. "Two live runs on bare-metal Qubes OS 4.3.2." Rejected: it drops the unit tests (round 2 point 8).
10. "Both patches passed their unit tests. The first passed the first live run and the revision in [qubes-ansible#60][pr60] passed the second." Rejected: same facts as the current row, which names the submitted patch more directly (round 1 point 10, round 2 point 9).
11. "Reported on 16 December 2026 in [qubes-ansible#60][pr60]." Rejected: "the pull request" tells the reader the report is a pull request with no separate issue.
12. "When the play started, the service wrote ..." Rejected: existing text, out of scope, and the cut landed on the removed line.
13. "on both the shipped package and `main` ... in it" Rejected: same meaning.
14. "Look for any other class ..." Rejected: existing text, out of scope (round 2 point 13), and the cut landed on the removed line.
15. "... listed the restored qube, but its hidden status wasn't checked." Rejected: it undoes the split accepted in round 1 point 13.
16. "With either patch, the lookup line disappears ..., as in `disp-mgmt-work-4488c0b1`." Rejected: it drops "in the proof", which tells the reader where the example comes from.
17. "and removes it if setup fails." Rejected: existing text, out of scope, and the cut landed on the removed line.
18. "As in [qubes-mgmt-salt#50][pr50], qubesd rejects ..." Rejected: existing text, out of scope (round 2 point 14), and the cut landed on the removed line.
19. "From dom0, the helper sees only ..." Rejected: same meaning as the current sentence, which round 2 point 15 settled.

## Reader (openai/gpt-6.3-astra)

- Answer 5, "why advisory 87 retains MEDIUM in its filename when the PR is sec:low": the page text no longer states a rank (round 1). The file name is the tracker's severity rank for sorting, and renaming it belongs to the documentation lanes, which keep the links and the index valid. It is a follow-up in SUMMARY.md.
- Answer 6, sentences skimmed: the Salt sentence on page 87 is existing text that names the twin report and fix, so it stays. "In both runs the planted qube was an `AppVM` based on the test template." stays, because it tells the reader which class the check above flags. The two Models used lines and "Written with AI assistance." are the model disclosure, which always stays.
- Answer 7: tracker pages have no Testing and verification fold. The proof links are in the pages.
