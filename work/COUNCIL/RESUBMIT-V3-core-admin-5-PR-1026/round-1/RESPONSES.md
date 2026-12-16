# Responses, RESUBMIT-V3-core-admin-5-PR-1026 round 1 (plan)

Author: Claude Opus 5.5.

BLOCKING
- One fold for all runs; exit 0 alone is not enough: accepted. FACTS.md asks for the bold Testing and
  verification spoiler first, then one plain fold per run (stock, rebuilt, stock again, unit/CI), each with the
  command and the lines that say which qubes were restored ("mail" and "keep" restored, "mail" on the default
  template), not the exit code alone.
- "Each commit passes CI's lint and unit tests": accepted as wording. FACTS.md says: black, pylint and mypy and
  four unit test modules (api_admin, ext_admin, ext_gui, backup: 328 passed, 5 skipped) passed on main, on the
  policy commit alone and on both commits; the integration test ran only on the test system; the existing
  `test_000_basic_backup` didn't finish within 45 minutes there and gives no result. I don't run the full
  suite: the policy commit changes no Python file and the second only adds an integration test that the unit
  runner skips; the claim is cut to what ran.
- Rebase onto fb2b66d8: rejected, with evidence. `git diff --stat a9419362 fb2b66d8` is one line in
  `qubes/tests/integ/misc.py`, a file neither commit touches, and `git merge-tree` with fb2b66d8 is clean
  (checked 16 Dec 06:3x UTC; GitHub reports MERGEABLE). marmarek merges every PR with a merge commit
  ("Merge remote-tracking branch 'origin/pr/N'", repository guide section 5), so the base doesn't reach history.
  Keeping the base keeps the tree that the proof page and the earlier shape round name. Accepted part: FACTS.md
  distinguishes the live package (v4.3.53 plus the three policy lines, identical payload diff) from the branch
  checks on main.
- Tag [bug:mid] against the issue's P: major: accepted. Kind judgement in this lane: `bug` (a failed restore,
  no boundary crossed), priority `high` to match the maintainers' P: major on QubesOS/qubes-issues#8481
  (recorded by lane w2d on 14 Dec; the anonymous API was rate-limited today). An issue and its fix PR share the
  tag. Title: "Allow reading default templates in paranoid mode restore [bug:high]".
- Our earlier comment on #8481 lists rules the revision drops: accepted as a fact, recorded for the orchestrator
  in SUMMARY.md as an in-place correction owed after the push (no queue item for it exists; it is a separate
  text with its own review). Not part of this item.

NON-BLOCKING
- Policy ownership, scope, reuse, the one integration test, commit order and backport: agreed; no change. FACTS.md
  says the 4.3 test helper can't forward the options, so only the policy commit cherry-picks onto release4.3,
  and that the named-disposable and --skip-broken paths were shown by live runs, not by the test.
- Opening sentence, "Allow the restore disposable to read default_template and default_dispvm from dom0", the
  limitation sentence for named disposables, and "reads of default_netvm and clockvm were still refused":
  accepted into FACTS.md as facts; the writer words them.
- Proof model list: the pipeline writes it from the item's `models` field.
