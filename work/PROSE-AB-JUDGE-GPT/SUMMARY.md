# Blind comparison

Seven pairs scored: A won 3, B won 4, with no ties. The issue pair is unscored. These are positions within each pair, not writer totals.

| Item | Winner |
|---|---|
| pr-core-admin-expire-resume | B |
| pr-doc-connecttcp | B |
| pr-openqa-artifacts | A |
| issue-template-manager | Unavailable |
| mail-jan-beulich | B |
| comment-11414 | A |
| comment-11352 | B |
| reply-1006-ben | A |

`blind/issue-template-manager/` was missing from `PROSE-AB-20261214` on the lab host. The writer brief identifies the underlying material, but no blind `A.md`, `B.md` or `FACTS.md` was supplied. That record has null fields in `verdicts.json`. A null is not a tie, zero words or a clean review.

`VERDICTS.md` separates accuracy, hard rules and language. Word counts use the D6 procedure on each file. I checked numbers against supplied records and compared the proof links with the read-only tracker at the cited revisions. I did not rerun the underlying experiments or inspect the pairing key.

One judge wrote both records. No draft was changed and nothing was submitted.
