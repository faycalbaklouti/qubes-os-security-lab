# Round 4 (shape, on the tree that ships): responses

Author of these responses: Claude Opus 5.5. Round-4 artifact: commit `527089fb`, tree `d63c4ac43b5819fc7edd206a95107795f7b1de2e` (recorded in `TREE_HASH`). Verdicts: GPT 6.3 Astra `ship`, Gemini 4 Neon `ship`, no blocking point. Gemini 4 Carbon timed out after 900 s and counts as not done. The code was written by Anthropic models (Claude Fable 5.2, Claude Opus 5.5), so both valid critics are of other families.

A first launch of this round at 13:41 UTC ended within 6 s for all three critics ("no agent_end"); a manual start of the same critic command showed `EMFILE: too many open files` from the agent runtime, and the same command worked a minute later. That attempt has no review and is kept as `round-4-launch-failed/`.

Nothing changed after this round: the tree that ships is `d63c4ac4`.

## openai/gpt-6.3-astra

| # | Point | Outcome |
|---|---|---|
| N1 | The production diff does only the smallest fix | Agreed. |
| N2 | The two loops own the per-key options; no new reader | Agreed. |
| N3 | No shared reader exists; the tests reuse `setUp()` and `ssh_add()`; `wait_for_socket()` can't show the key is loaded | Agreed, no change. |
| N4 | Keep both hunks and both tests | Agreed. |
| N5 | An unreadable option file now stops the scan, also for `enroll`; the service restarts | Agreed. FACTS.md names this behaviour change and the `enroll` path for the prose step. |
| N6 | Final-package and reverted runs pending; hold publication until they include linked options and recovery | Accepted for the queue item: it is written only after the final-tree run (the two new tests on the build of `527089fb` and on the shipped package) and the fix-arm scenarios (linked option file, E1-E3) have finished. |

## ai-gateway/gemini/gemini-4-neon

| # | Point | Outcome |
|---|---|---|
| Q1-Q5 | Smallest change; owner and the two places (2 on base, 2 on head); no shared helper, the start-forwarder idiom; nothing to delete; operator change only, behaviour change on unreadable or dangling files | Agreed, no change. |
| N1 | `lint.txt` was recorded on tree `419b1be7`, before test_090's last two lines changed | Done: shellcheck and black run again on tree `d63c4ac4` (same single SC2015 info note as on `main`, black clean); `PR-3/lint.txt` updated. |
| N2 | Finish the arms against the exact tree; a new shape round if a result changes the tree | Accepted: the final-tree run is chained in the lab after the stock re-run; if any result needs a code change, the tree changes and this round runs again. |
