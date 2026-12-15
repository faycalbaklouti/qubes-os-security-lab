# What is in a report folder

- `issue.md`: the text exactly as it is to be posted. Line 1 is `Title: <title>`; the body starts after the blank line. For qubes-bsd-guests the text is `advisory.md` (title and description for the private form) and `contact-request.md` (the fallback issue).
- `body.md`: the same body without the title line, ready for `gh issue create --body-file`.
- `PLAN.md`: the plan with its options and the decisions made after each council round.
- `RESPONSES-round-<n>.md`: the answer to every point of every critic of that round.
- `style-check.txt`: the output of the stock checker on the final text.
- `COUNCIL.md`: where the council record of each round is, and its result.
- `../../DUPLICATE-SEARCH.md` and `../../POSTING.md`: the duplicate and channel search, and the posting notes for the judge.
