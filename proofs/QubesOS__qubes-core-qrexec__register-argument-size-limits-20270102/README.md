# Size limits for registered arguments and policy admin input

A compromised qube that dom0 policy lets register qrexec arguments controls how large a dom0 policy file grows, and nothing limited it. The files below hold the patches, the logs of two live runs on Qubes OS 4.3.2 and the review of the final tree. In the live runs the stock package accepted a registration past 1 MiB.

## Commits

The fix and its tests are two commits on top of `main`.

| What | Commit |
|---|---|
| Base, `main` | `e0e9458a9e3a` |
| Fix (Limit registered arguments file and policy admin payload) | `5f31ba9b1e2a` |
| Tests (tests: check size limits of registration and policy admin) | `00f87a90e7fb` |
| Tree of the branch head, which is the tests commit | `3bd3637a9f36` |

## Files

| File | What it holds |
|---|---|
| [0001-Limit-registered-arguments-file-and-policy-admin-pay.patch](0001-Limit-registered-arguments-file-and-policy-admin-pay.patch) | The fix commit: 3 files, 28 insertions, 4 deletions |
| [0002-tests-check-size-limits-of-registration-and-policy-a.patch](0002-tests-check-size-limits-of-registration-and-policy-a.patch) | The tests commit: 2 files, 76 insertions, 3 deletions |
| [live-before-4.3.2.log](live-before-4.3.2.log) | Live run 1 on Qubes OS 4.3.2: 100 registrations on the stock package |
| [live-qubes-4.3.2-full.log](live-qubes-4.3.2-full.log) | Live run 2 on Qubes OS 4.3.2: stock, fix applied, normal use, stock restored |
| [code-review.md](code-review.md) | Review of the final tree by a model of another family: PASS |

## Live runs on Qubes OS 4.3.2

The runs used these packages and a scratch qube:

```
qubes-core-qrexec-4.3.15-1.fc41.x86_64
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-dom0-4.3.51-1.fc41.noarch
```

The 4.3.15 package raises `PolicyAdminException`, and the main branch raises `PolicyAdminProtocolException`. Run 2 therefore used an equivalent of the fix for 4.3.15 in place of a package built from the commits above, and the stock files were restored afterwards. A package verification after the run was clean.

| Step | Result |
|---|---|
| Run 1, stock: 100 registrations | All 100 accepted: 100 rules, 11,100 bytes, and 29,700 bytes of log |
| Run 2, stock: one registration with the file at exactly 1 MiB (1,048,576 bytes, 16,384 lines) | Accepted: 1,048,640 bytes, 16,385 lines |
| Run 2, stock: the admin call | `Unexpected payload` |
| Run 2, fix applied: the same registration | Refused, file unchanged at 1,048,576 bytes and 16,384 lines |
| Run 2, fix applied: the admin call | `Payload is larger than 1048576 bytes` |
| Run 2, fix applied: a normal registration and the normal admin calls | All returned 0 |
| Run 2, stock restored: the registration past 1 MiB | Accepted again: 1,048,640 bytes, 16,385 lines |

## Local runs against scratch policy directories

The real registration script and the real policy admin tool ran against scratch policy directories, once from `main` at `e0e9458a9e3a` and once with the fix. Each number is one run.

| Case | Stock | With the fix |
|---|---|---|
| 24 requests with different 65000-byte arguments | 24 accepted, file 1,560,912 bytes, log 1,561,848 bytes | 16 accepted, request 17 refused, file 1,040,608 bytes, log 4,208 bytes |
| 100 repeats of one refused 65000-byte argument | log grows by 6,510,500 bytes (65,105 per request) | log grows by 16,900 bytes (169 per request) |
| 50 registrations of 32 hex digits | 50 accepted, 3,500 bytes | 50 accepted, 3,500 bytes |
| 200 MiB on stdin of `qubes-policy-admin` | refused after reading it all, peak memory 226,424 kB, 0.30 s | refused at once, peak memory 19,704 kB, 0.04 s |

An empty `policy.List` behaves the same before and after. Parsing the registered-arguments file, best of three runs on one machine:

| Registered-arguments file | Rules | Bytes | Parse time |
|---|---|---|---|
| Typical rules (32 hex digits), up to the 1 MiB limit | 14,979 | 1,048,530 | 0.41 s |
| Very short rules (1-character names), up to the limit | 31,907 | 1,048,563 | 0.62 s |
| 65000-byte arguments, up to the limit | 16 | 1,040,608 | 0.38 s |
| 65000-byte arguments, stock after 257 requests | 257 | 16,714,766 | 6.69 s |

## Unit tests

The full suite on `main` at `e0e9458a9e3a` had 284 passed and 128 skipped. With both commits it has 289 passed and 128 skipped. The skipped tests are the socket tests. They need `vchan-socket` and exercise C code that this change does not touch.

| New test | What it checks |
|---|---|
| `test_api_payload_size_limit` | A payload of exactly 1 MiB is accepted and one byte more is refused |
| `test_register_argument_many` | 50 registrations of the usual length still work |
| `test_register_argument_file_full` | A registration that does not fit is refused and one that fits exactly is accepted |
| `test_register_argument_log_is_short` | The log stays short for a 65000-byte argument, accepted or refused |
| `test_tool_admin_payload_too_large` | The tool refuses a payload over the limit and leaves the rest of stdin unread |

Four of the five fail without the enforcement: the two test modules gave `4 failed, 17 passed` on the base code with only the new constants added. Nine one-line mutants of the fix are each caught by the test meant for them. `black -l80 --check qrexec` reports no changes, and pylint reports the same two messages before and after.

## Review

A reviewer of another model family than the writer reviewed the code in two rounds. Round 1 answered shrink on an earlier version of the branch. Its findings led to these changes. The accepted-request log line now logs only the first 64 bytes like the others. The file-size test now catches a check that ignores the length of the new rule. Assertions that pinned message wording now check the exception class and the log level. The tool tests import `unittest.mock`, and the commit text and one code comment were corrected. Three smaller points were left alone on purpose and are follow-ups at most. Round 2 answered ship on tree `3bd3637a9f36`.

A separate removal-only review of the same tree found nothing to remove. [code-review.md](code-review.md) has it, with the checks it ran itself.

## Not tested, and caveats

- A package built from these commits. Run 2 used an equivalent of the fix for 4.3.15.
- A full disk.
- 65000-byte arguments on a live dom0. The local runs above cover them.
- The 128 socket tests, which were skipped before and after.
- The limit is global, so one backend that fills the file blocks later registrations until an admin prunes it.
- A file that is already above 1 MiB keeps working but takes no new registrations.
- The log has no rotation. It now grows by one short line per request instead of up to 65000 bytes, but the number of requests is still not limited.
- A file at the full 1 MiB can be read with `policy.Get` but not saved unchanged through `policy.Replace`. `policy.Get` returns a 72-byte token line before the content, `policy.Replace` must send it back, and the 1 MiB request limit counts it. That leaves 1,048,504 bytes of content.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding | Gemini 4 Carbon |
| Verification and live test | Gemini 4 Neon |
| Patch and tests | Claude Sonnet 5.5 (Claude Sonnet 5.6 was the first choice and its routes failed at session start) |
| Code review in two rounds and removal-only review of the final tree | GPT 6.3 Astra |
| Text of the issue, the pull request and this page | Claude Sonnet 5.5 (Claude Sonnet 5.6 was the first choice and its routes failed) |
| Review of the text | Gemini 4 Neon |

</details>

Written with AI assistance: AI models found, verified, patched, tested and reviewed this change and wrote this page, and no step was checked by hand.
