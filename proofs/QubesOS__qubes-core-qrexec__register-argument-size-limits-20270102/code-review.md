VERDICT: PASS

Removal-only shape: ship. No blocking finding on the pinned `fix/t2-05-qsb099-regarg` series. No hunk, branch or test needs removal.

## Verified Git objects

| Revision | Commit | Tree |
|---|---|---|
| Base | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` | `91aeb9e1215c33073f19b513241135b1c946d93f` |
| Fix | `5f31ba9b1e2a8c5d55587926a5d050fd10996cdd` | `1a31e54ace4988f14f67ce45d10ed76f80cb743b` |
| Tests / HEAD | `00f87a90e7fb6a927aae08b9ab944d0e9d9caf2c` | `3bd3637a9f3630c383ced9f2c057dfd614008e35` |

I verified the two direct parent links and all five working files against HEAD. `git status --porcelain=v1 -uall` was clean before and after the checks. `git diff --check e0e9458..HEAD` passed. The two exports, joined with the single LF Git inserts between messages, matched `git format-patch --no-signature --stdout e0e9458..HEAD` byte for byte. Each diff also matched its commit.

Guide read: qubes-core-qrexec, 2027-01-02 14:47 UTC. I read `FIX_REPORT.md` and checked the following independently.

## Correctness

- `qubes-rpc-dom0/policy.RegisterArgument:140-167` checks uniqueness and validates the complete rule before opening the file. Append mode creates a missing file. The existing exclusive directory lock covers `fstat`, the size check, the write and close, and unwinds on refusal. `qrexec/policy/admin.py:158-181` locks the same directory. With space for one rule, two concurrent registrations returned 0 and 1. The file contained exactly one new rule and the lock was free afterwards.
- A first U2F registration created a 70-byte rule. With a UTF-8 comment already in the file, a projected 1,048,577 bytes left it byte-for-byte unchanged. A projected 1,048,576 bytes succeeded. `st_size` counts existing bytes. `len(rule)` counts characters but equals the written byte count for the normal Linux qrexec path: ASCII service and argument, ASCII domain names and one LF. This relies on the RPC environment, not on the parser alone (`qrexec/policy/parser.py:293-295`; `qrexec/tools/qrexec_policy_daemon.py:84-139`).
- At `policy.RegisterArgument:135-166`, success, duplicate, syntax and capacity messages each logged exactly the first 64 bytes of a long argument. A 32-byte key was logged intact. Two arguments with identical 64-byte prefixes registered separately. Fifty 32-hex keys produced the expected 50 lines (3,500 bytes). This bounds the argument in normal WARNING/ERROR output, not total log growth. The unchanged DEBUG calls still use the full argument or rule; the standalone script configures WARNING.
- `qrexec/tools/qubes_policy_admin.py:57-62` reads one overflow byte so the API can reject rather than silently accept a truncated request. `qrexec/policy/admin.py:126-129` checks raw bytes before decoding, locking or dispatch. UTF-8 `policy.Replace` requests of 1,048,576 and 1,048,577 bytes respectively succeeded and raised `PolicyAdminProtocolException` without creating the second file. Empty-stdin `policy.List` returned the expected name and exit 0. Oversized stdin returned exit 1, the size error and no stdout.

One compatibility caveat: a registered file of exactly 1,048,576 bytes is readable but cannot be saved unchanged through `policy.Replace`. I measured 1,048,648 bytes for `policy.Get` output. The SHA-256 token and newline add 72 bytes, leaving 1,048,504 bytes for content in a token-checked replacement. This follows the specified request cap, which includes framing (`qrexec/policy/admin_client.py:85-98`). The registration cap is global, not per backend, and does not shrink pre-existing files.

## Shape and checks

The append site owns file growth, the script computes one log prefix, and the API owns request validation. The synchronous tool imports the API limit. `read_all_up_to_limit()` in `qrexec/tools/qrexec_policy_daemon.py:142-155` is for asynchronous streams. The two new `1024 * 1024` constants measure different things. The projected-size check, prefix slice and payload check each occur once on HEAD and zero times on base. No unrelated production behavior changed.

`python3 -B -m pytest -p no:cacheprovider -o 'python_files=*.py' -v qrexec/tests/policy/admin.py qrexec/tests/tools/qubes_policy_admin.py`: 21 passed in 0.24s. The log test catches full-argument regressions but does not enforce the exact prefix length. The tool test checks the stream position, which distinguishes a bounded read from the existing refusal of any nonempty List payload.

`style-check --kind commit-msg --repo QubesOS/qubes-core-qrexec` passed for each commit with zero warnings. `style-check --kind shape --repo QubesOS/qubes-core-qrexec --git <checkout> --base e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` returned zero failures and three nonblocking warnings:

| Warning | Review |
|---|---|
| `size` | The 32 changed production lines cover the file, log and request limits at their respective owners. Removing one check would leave a distinct requirement unmet. |
| `same-stmt` | Protocol raises increased from eight to nine and `die(` occurrences from six to seven. Each new refusal uses the existing error convention for a distinct condition, not duplicate validation. |
| `old-tests` | The three replaced lines allow a fixture limit override, expose the stream position and import `unittest.mock` explicitly. No existing assertion was removed. |

Scope: local fixtures, the registration script and the actual admin CLI, not a package build or live dom0. No repository edits, commits, pushes or external posts.
