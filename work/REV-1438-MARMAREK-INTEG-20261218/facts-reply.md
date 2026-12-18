# Facts for the reply on QubesOS/qubes-linux-kernel#1438

## Context

- This PR (ours) moves the deferred-grant counter increment in the kernel under the list lock. On 17 Dec marmarek asked whether the race reproduces reliably enough for a test, and suggested network.py. Our reply said it reproduces in about a minute with a synthetic load but not with network load, and asked: "Do you want a test under qubes/tests/integ/, or is the standalone reproducer enough?"
- marmarek answered on 18 Dec, quoting that question: "Test in the repo better".
- This reply is a top-level comment that answers him. He knows the race and the reproducer from the earlier comments; don't explain how it works again.

## Facts for the text

- The test is in a new qubes-core-admin pull request: CORE_ADMIN_PR_URL. Write this placeholder exactly where the link goes; the pipeline replaces it with the URL.
- It is in the integration tests' misc module, not network.py.
- On one bare-metal Qubes OS 4.3.2 machine, with five runs per kernel in the test qubes: the test failed in 5 of 5 runs on 7.3.9-1 and in 5 of 5 on 6.18.66-2, and passed in 5 of 5 on a build of this PR's branch.
- A run takes a little over three minutes, three of them load.

## Style

- Plain text, no headings, lists, bold or folds. Lead with the link. One or two sentences in all, plus the disclosure line.
- Last line, exactly: Written with AI assistance (test by Claude Opus 5.5, reviewed by GPT 6.3 Astra and Gemini 4 Neon; reply by Claude Opus 5.5, reviewed by GPT 6.3 Astra).
