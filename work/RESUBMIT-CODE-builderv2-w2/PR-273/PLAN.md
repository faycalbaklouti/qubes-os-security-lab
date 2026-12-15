# Plan: QubesOS/qubes-builderv2#273 (withdraw in favour of #275)

Author: Claude Opus 5.5 (writer gate: Fable 5.2 access constrained, user 15 Dec).

## Problem

Our #273 adds an RPM signature check for template packages downloaded by `make iso-templates-cache` (qubes-issues#11391). fepitre (maintainer) opened QubesOS/qubes-builderv2#275 "Installer template signatures" on 14 Dec 13:14 UTC with his own implementation (a `verify-templates` script plus tests); its body says "Supersedes https://github.com/QubesOS/qubes-builderv2/pull/273" and "Closes https://github.com/QubesOS/qubes-issues/issues/11391".

## State checked on 15 Dec 13:45 UTC

- #275: open, not merged, head `7821487e` (commits `4a983213` "installer: verify templates cache signatures" and `7821487e` "tests: add installer template signature tests", both on `12fc331`).
- `main` is still `12fc331`: the fix is not merged.
- #11391: open again (fepitre reopened it 15 Dec 10:05 UTC: "It should have never closed the issue while wrongly closing PR on my repo"), labels `security`, `P: major`, `pr submitted`.
- #273: open, head `988b6b6a`, no review, only the Codecov comment.

## Options

1. Close #273 now with one short comment pointing to #275.
   - Removes a PR the maintainer already replaced from the review queue. The existing proof stays in the tracker.
2. Leave #273 open until #275 is merged, then close.
   - Waiting keeps a fallback but leaves two implementations in review; fepitre already chose his.
3. Revise #273 to match #275.
   - Competes with a maintainer's own PR; the orchestrator's note says not to rework or force-push #273.

## Maintainers' preference (evidence)

- fepitre's own words in #275: "Supersedes #273".
- Guide, closed-without-merge pattern: "a maintainer implemented a different design (#150, self-update done in #250; #233)".
- ben: "Less PRs, but more quality"; marmarek on minor PRs flooding the queue (#230). Workspace rule 7a: do what a maintainer decides, closing included, without arguing.

## Choice

Option 1. The comment is one sentence, "I'm closing this in favour of #275.", then the disclosure line `Written with AI assistance (<steps and models>).` with the models from this lane's records. No recap, no claim that the fix is merged, no thanks formula. qubes-issues#11391 stays as it is (open, #275 unmerged). The judge re-reads #273 just before closing and stops if a person commented. The SEC-KIND retitle items for #273 are already held as "do not apply"; closing makes them moot.
