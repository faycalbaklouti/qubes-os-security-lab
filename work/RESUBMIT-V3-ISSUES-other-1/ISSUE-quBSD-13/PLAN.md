# PLAN: BawdyAnarchist/quBSD#13 body rework (author: Claude Opus 5.5)

Problem: the live body lists six problems found at 7e92efc, with harness folds. The maintainer fixed four of them on 12 Dec, so the body no longer matches main, and its [sec:high] title names fixed host-root paths.

Options:
A. Keep the six-item body and add a status line. Cheap, but the reader has to work out what is still open.
B. Rewrite around the one open security problem (the xephyr-xclip paste gate), point to PR #14 for the fix and tests, and keep one short status sentence for the other five items so our 12 Dec comment, which numbers them, still reads. Title from the council-clean priority re-judge: "Jailed apps can read the clipboard via xephyr-xclip without a paste [sec:low]" (issue and PR #14 then share [sec:low]).
C. Close #13 in favour of #14. Not ours to decide while our 12 Dec question to the maintainer is open.

Maintainers' preference: ben (12 Dec) says a PR explains a fix better than a model-written issue, so the issue stays short when the PR exists. The maintainer answered by fixing things in commits, not in the thread, so the status of each item belongs in the body. Choice: B.
