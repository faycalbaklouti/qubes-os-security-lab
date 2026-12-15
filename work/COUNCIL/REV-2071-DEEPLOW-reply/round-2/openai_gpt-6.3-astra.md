BLOCKING: none

NON-BLOCKING:
- W1, T3: “the check on the unquoted path” leaves the reader to distinguish it from the two checks just mentioned. [Deeplow’s original comment](https://github.com/freedomofpress/securedrop-workstation/pull/2071#discussion_r4934868978) specifically identifies `startswith`. | “I kept the prefix check on the unquoted path.”
- The opening answers [deeplow’s follow-up](https://github.com/freedomofpress/securedrop-workstation/pull/2071#discussion_r4935089453) directly. Both rejection conditions match the patch. The S3 detector’s “isn't ASCII” is a predicate adjective, not a passive construction. | Keep the first-person opening and both conditions. No need to revisit UTF-8.
- The test reference makes the three cases easy to find without claiming a successful run. [Deeplow’s related PR](https://github.com/freedomofpress/securedrop-workstation/pull/2025) explicitly calls for tests. | Keep the filename and cases. Leave execution results, proof links and folds in the PR body. D2.6 applies to that body, not this reply.
- The two comments belong to the same discussion. The unmount message, documentation proposal and alternative import design do not need an answer here. `PRS.md` §5 and D5.1–2 favor a direct thread reply over a revision recap. | Keep one inline reply after the revision, without a commit history or additional links. Retain the parenthesized disclosure as recorded in `TEXT-NOTES.md`.

CHOICE: n/a

VERDICT: ready after the non-blocking changes
