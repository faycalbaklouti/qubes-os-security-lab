# Responses, round 3 (prose delta), author Claude Opus 5.5

All 4 cuts are rejected, so the paragraph stays as this round reviewed it.

## Cuts

1. REPLACE "For links to `QubesOS/qubes-issues`, the check accepts the issues the audit opened, which it reads from the generated submissions page, and a short list of issues opened by other people." with "For `QubesOS/qubes-issues`, the check accepts the audit's issues from the generated submissions page and a short list of issues others opened." Rejected: the next sentence says "such links", which needs "links to" here as its antecedent, and the check judges links, not issues.
2. REPLACE "The check ignores such links in proofs, audit notes and advisories, which may cite any related upstream issue." with "Proofs, audit notes and advisories are exempt and may cite any related upstream issue." Rejected: the code critic of FINDINGS-UPSTREAM-STATUS-20261217-CHECK round 2 asked for active voice with the check as the subject.
3. REPLACE "The issue-link scan also skips the ops, skills and work folders, which mirror the audit's tools and working data." with "The issue-link scan also skips the mirrored `ops/`, `skills/` and `work/` folders." Rejected: the same critic asked to name the mirrored trees in plain words, because three code identifiers in one sentence trip W11 in style-check.
4. REPLACE the failure sentence with "The check fails if a scanned page or log links to any other issue in that tracker or if no scanned page or log links to an issue on the short list." Rejected: "no scanned page links to an issue on the short list" can mean one issue or each issue, which is the reader's question 5. "an issue of the short list that none of them links any more" says it per issue.

## Reader

- 5: `check_index.py` requires each issue of the short list to be linked: the check reports `missing=` for every entry of `OTHERS` that no scanned page links (`test_hand_kept_issue_without_link_fails`). References in proofs, audit notes and advisories don't count: `linked_issue_numbers()` skips those folders, as answered in the CHECK round 2 responses.
- 6: the skimmed sentences are base text outside this change; kept.
- 7: the implementation and tests were reviewed in the CHECK rounds, and their runs are in check-demo-3.log.
