# Responses to council RESUBMIT-V3-desktop-linux-common-PR-83, round 1 (patch)

Author: anthropic/claude-opus-5-5. Critic: openai/gpt-6.3-astra, RESULT clean, 0 blocking points.
`git diff --shortstat origin/main HEAD` before: 2 files changed, 21 insertions(+) (head f1d46adb, tree 5b0d4294).
After: 2 files changed, 21 insertions(+) (head 5737f71e, tree cb8f6bb3). No growth.

1. Single guard in update_appmenus(), class check first, removal unchanged: agreed, kept.
2. Commit 1 body lacks the menu-items side effect: fixed in the commit message ("This also stops qvm-appmenus from
   setting menu-items from default-menu-items on it, which nothing reads for an auto-cleanup disposable."). No code.
3. Tense and pronouns in the first paragraph of commit 1: fixed; present tense, "the menus of such a disposable",
   preloaded case in its own sentence.
4. "Return early ... so none of these calls is made. Removing its menus is unchanged.": fixed; the body now gives the
   reason removal stays ("because it also deletes what qvm-sync-appmenus stored"). No speed claim in the commits.
5. Test: assert_called_once_with -> assert_awaited_once_with: accepted, fixed in the test (commit 2). An AsyncMock that
   is called but never awaited would pass the old assertion. Outcome (a), no new branch. Re-run CI on every commit.
6. Commit 2 body comma splice: fixed ("Check that the extension requests a menu update only for the named disposable.").
7. Subjects and fix-before-test order: kept.

style-check --kind commit-msg on both: 0 failures, 0 warnings. --kind shape: 0 failures, 0 warnings.
