# What is in a report folder

- `issue.md`: the text exactly as it is to be posted. Line 1 is `Title: <title>`; the body starts after the blank line. For qubes-bsd-guests the texts are `advisory.md` (title and description for the private form) and `contact-request.md` (the fallback issue).
- `issue.body.md` (`advisory.body.md`, `contact-request.body.md`): the same body without the title line, ready to post.
- `PLAN.md`: the plan with its options and the decisions made after each council round; `plan-*.md` are the reviewed first plan and the answers to its round.
- `RESPONSES-round-<n>.md`: the answer to every point of every critic of that round. `RESPONSES-round-<n>-incomplete.md` (and `-stalled`, `-killed`) answer rounds that had fewer than two valid critiques; they don't count.
- `style-check.txt`: the output of the stock checker on the final text.
- `COUNCIL.md`: each round, its result and where its record is.
- `POSTING.md`: the posting notes for the judge, as the last round saw them.
- `DUPLICATE-SEARCH.md`: the duplicate and channel searches for all four repositories, the last one on 15 Dec at 13:25 UTC. For qubes-bsd-guests, `DUPLICATE-SEARCH-20261215.md` adds the checks of its reporting channel.
