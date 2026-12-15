# RESUBMIT-CODE-manager

| PR | Keep or rewrite | Diff before and after | Tests | Proof | Queue item |
| --- | --- | --- | --- | --- | --- |
| [qubes-manager #484](https://github.com/QubesOS/qubes-manager/pull/484) | Rewrite, draft only | Four files, +286/-24 to +129/-3 vs. `55a87fe` | Pylint 10/10; 422 baseline, 425 first commit, 426 draft passed. One skip per suite; separate screenshot jobs. Reverting the copy function reproduced three failures. | 4.3 test RPM built. The prior live proof applies to `4d4202a4` only. New run pending. | None. Plan review incomplete; no clean patch or shape review. |

Claude Opus 5.5 wrote the decision, plan, first council response and two draft commits. OpenAI GPT 6.3 Astra reviewed the first plan and later recovered the lane, ran the draft checks, and wrote internal notes and test scripts. Neither Gemini review finished in round 1. See `PR-484/push.md` for the verified bundle and tree hashes and `PR-484/FACTS.md` for evidence scope. The mechanical shape check has zero failures and five warnings, explained in `NOTES.md`.

The open PR is tagged `bug:mid`. The request to remove `ctypes` was answered on December 10. The snapshot has no later maintainer request. There is no outstanding reply or verified security fix to queue under the December 14 hold. No public changes were made.
