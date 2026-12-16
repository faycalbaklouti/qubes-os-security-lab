# RESPONSES, round 2 (shape), RESUBMIT-V3-app-linux-pdf-converter-PR-67

Author: Claude Opus 5.5 (this lane). Critic: GPT 6.3 Astra. Tree reviewed: e8cf9ca0e06398ab840eeddf0ba3ec38f33a1f4c. Verdict: shrink.
`git diff --shortstat origin/main`: before 2 files changed, 18 insertions(+), 1 deletion(-); after 2 files changed, 16 insertions(+), 1 deletion(-). New tree 4fe8cdf6356a6ac0ceeb9794bc265fa761d67c4b.

## BLOCKING

1. `TC_Archive` is a new class for one test; `TC_ClientCancel` already hosts `Job` tests with temporary directories. **Fixed (removal only).** I deleted the `class TC_Archive(unittest.TestCase):` line and the two blank lines before it, so the method now sits in `TC_ClientCancel`. `TC_ClientCancel` already holds `test_008_setup_accepts_video_output_header` and `test_009_receive_video_output_encodes_file` with `tempfile.TemporaryDirectory()`. The method was renamed from `test_000_...` to `test_014_archive_from_other_filesystem`, the next free number in that class (after `test_013_...`), so it doesn't break the class's numbering. The body is unchanged. A sync method in an `IsolatedAsyncioTestCase` runs as a normal test. Re-run as `nobody` with the CI command: base 95 OK; fix commit 95 OK; head 96 OK; head with client.py reverted to main: 1 error, `OSError: [Errno 18] Invalid cross-device link` in `test_014_archive_from_other_filesystem`. pylint: the same pre-existing `no-member` in server.py on base and head. `style-check --kind shape`: 0 failures, 0 warnings.

## NON-BLOCKING

2. The production diff is only the `shutil.move()` substitution. **Agreed.**
3. `Job._archive()` owns the move; no duplicate scheduling. **Agreed.**
4. No archive helper or EXDEV fixture on the base; the output move supplies the idiom. **Agreed.**
5. Keep both assertions. **Agreed**, kept.
6. `shutil.move()` falls back on other rename errors and moves into an existing directory of the same name. **Acknowledged, no change.** Answered in round-1/RESPONSES.md points 1 and 2: the trusted output in the same function already uses `shutil.move()` with the same semantics, and no differing case loses data. FACTS.md lists it under Limits.

The production code is byte-identical to the tree that was built as RPMs and run live (fix commit tree b10e3491be5d is unchanged), so the end-to-end proof still covers it; only the test's location changed. The new unit-test runs for this tree go on the revision's proof page.
