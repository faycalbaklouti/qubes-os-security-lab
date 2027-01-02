VERDICT: PASS

Both parsers reject an explicit empty `user=`. Omitting the policy parameter
still leaves `action.user` at `None`, and the engine sends `user=DEFAULT`.
The daemon accepts that value. An allow response missing the field altogether
is still malformed.

Reviewed tree: `821133a61a98b3134440465fa112ccc182b5cd78`

## Revision and exports

| Revision | Commit | Tree |
|---|---|---|
| Base | `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` | `91aeb9e1215c33073f19b513241135b1c946d93f` |
| Fix | `293afcd4e0f944cec205c6e5c58d28961e9938f0` | `b8c2a363282e25857d6489db644a646c3ffdf057` |
| Tests / HEAD | `9bc1c3d004067287397446ea66735054cef5f0ab` | `821133a61a98b3134440465fa112ccc182b5cd78` |

Each new commit has the preceding revision as its sole parent. Both list
`faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>` as
author and committer. The index and worktree were clean, including untracked
files. Both exports in `out/patches/` matched
`git format-patch --no-signature --stdout -1 <commit>` byte for byte.

## Regression checks

`qrexec/tests/policy/parser.py:890-913` supplies an empty value to both
`allow` and `ask` and requires `PolicySyntaxError`. The daemon test at
`qrexec/tests/socket/daemon.py:428-455` supplies `b""` and checks both
`MSG_SERVICE_REFUSED` and the request ID. The saved trace confirms that
the stub wrote `user=\n`, not an omitted field.

Both suites test colon and slash. Only the committed Python tests include
NUL and ESC. The C parser rejected both in a separate in-memory check, not
in the committed socket test. NUL fails the response length check at
`daemon/qrexec-daemon.c:904`; ESC fails the name comparison at line 938.

I ran seven focused Python tests and eleven C parser cases. All passed.
In `out/logs/19-astra-round2-review/`, `r1.log` shows both empty-name
cases failing on round one. `head.log` shows all five new tests passing.
I compared the archived full runs in `out/logs/01-*`, `02-*` and `03-*`:
407, 407 and 412 passed, respectively. The same five agent tests failed
in each run. I did not rerun the full suite or test on live Qubes OS.

## Removal-only shape review: ship

Keep both checks. `Rule` handles both policy formats at
`qrexec/policy/parser.py:1468-1469`. Its validator at lines 214-228 adds
one use of `get_invalid_characters()` (two calls on base, three on HEAD).
`parse_policy_response()` checks a separate process's reply at
`daemon/qrexec-daemon.c:927-941`, reusing `sanitize_name()` (six calls
on base, seven on HEAD). Neither adds a character table. Both documents
describe the new restriction. No unrelated changes or removable hunks.

Both `style-check --kind commit-msg` runs reported zero failures and zero
warnings. `style-check --kind shape --base e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`
reported zero failures and three warnings:

- `test-ratio` (70:16): the fixtures check distinct outcomes in rule parsing, active include replacement and daemon replies.
- `same-stmt`: the fixed-string `PolicySyntaxError` count rose from 12 to 13 for the distinct empty-name diagnostic, not a duplicate check.
- `old-tests`: the one replaced line lets the stub read a per-test name. Setup still supplies `toto` and no assertion was removed.
