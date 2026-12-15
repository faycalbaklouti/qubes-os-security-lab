# qubes-issues#11374: the new CheckWithTemplate test fails without the fix

The new test checks that the CheckWithTemplate call of the Admin API rejects unknown option suffixes. It fails on the main branch of qubes-core-admin. With the fix, a run of 22 selected tests passes. Its log shows only the counts, so it doesn't show whether the new test was among the 22. The test is part of `qubes/tests/api_admin.py`, and this is not a Qubes OS run.

Issue: [QubesOS/qubes-issues#11374](https://github.com/QubesOS/qubes-issues/issues/11374). Fix: [QubesOS/qubes-core-admin#1017](https://github.com/QubesOS/qubes-core-admin/pull/1017). The new test is `test_313_feature_checkwithtemplate_options`, as the log without the fix shows.

## Result

- [`f2-v2-prefix-test313.txt`](f2-v2-prefix-test313.txt), 132 bytes: on `main`, the new test fails. The log ends with `1 failed, 303 deselected, 1 warning in 0.99s`.
- [`f2-v2-postfix-feature.txt`](f2-v2-postfix-feature.txt), 46 bytes: with the fix, a run of 22 selected tests passes. The log reads `22 passed, 282 deselected, 1 warning in 1.90s`.

Nothing in these tests depends on timing or memory accounting.

The files are copied unchanged from the working directory of the test run.

Models used: tests by Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
