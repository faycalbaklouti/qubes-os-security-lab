# Independent Cross-Family Security and Code Review (Round 2)

| Item | Value |
|---|---|
| Verdict | `SHIP` |
| Repository | `QubesOS/qubes-core-admin-client` |
| Base commit | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Commit 1 | `4c058885bdf38e80785afde449e67d39b88e1cc2` |
| Commit 1 subject and tree | `qvm-template: reject reponames not enabled in dom0`, tree `6e0a03e26cf10569044b3f1cd3ba5a26bb436341` |
| Commit 2 and HEAD | `27df8d61457967d163a11593878411ae3e09bd84` |
| Commit 2 subject | `tests: cover qvm-template rejected reponames` |
| Exact `HEAD^{tree}` | `94e795333ef1bdd17dcf0ed622d63473d6b3ffb4` |
| Date | 2026-12-27 |

## Summary

All four blocking points from round 1 and six non-blocking hygiene remarks are fixed and verified on exact tree `94e795333ef1bdd17dcf0ed622d63473d6b3ffb4`. No security bypass, functional regression, lint issue, or structural defect remains. The two-commit series is ready to ship as-is.

## Tree hash and patch replay

1. `git rev-parse HEAD^{tree}` returns `94e795333ef1bdd17dcf0ed622d63473d6b3ffb4`, matching the recorded summary.
2. `git status --porcelain -uall` is empty.
3. `git am` of both patches onto detached `e25f8150ed9631953c43d79fd1939bcd8ce3d510` in a temporary clone exited 0 and reproduced Commit 1's tree (`6e0a03e26cf10569044b3f1cd3ba5a26bb436341`) and HEAD's tree (`94e795333ef1bdd17dcf0ed622d63473d6b3ffb4`).
4. Both commits use the account's noreply author identity and carry no `Co-authored-by` trailer.

## Round-1 blockers

| Point | Change | Verified on HEAD |
|---|---|---|
| Comma and whitespace patterns in `--repoid`, `--enablerepo`, `--disablerepo` | `_split_repo_patterns()` splits on commas and whitespace like DNF4 and DNF5. `matching()` uses `fnmatchcase`. | Comma-separated `disablerepo` leaves `[]`. Glob `disablerepo` with `enablerepo='*'` leaves `['qubes-templates-itl']`. Whitespace lists and case variants behave as expected. |
| `--repoid` with `--disablerepo` or `--enablerepo` | `get_enabled_repos()` unions the `repoid` and `enablerepo` matches, then subtracts the `disablerepo` matches. | A `qubes-templates-*` `repoid` with the community repo excluded drops it in both flag orders. An explicit community `enablerepo` keeps both. |
| Empty `repo_files=[]` | `qrexec_repoquery()` checks `repo_files is not None`. | `get_enabled_repos([], [])` returns `set()`. `repo_files=[]` raises `ConnectionError`. The 126 existing tests that omit `repo_files` still pass. |
| Repo file parsing | `_read_repo_configs()` uses `ConfigParser(interpolation=None)` and `encoding='utf-8'`. | Percent-encoded `gpgkey` paths parse without `InterpolationSyntaxError`. `$releasever` and `${releasever}` both expand. |

## Hygiene remarks

- The useless pylint suppression was removed. `pylint --enable=useless-suppression` on both touched files scores `10.00/10`, with three pre-existing untouched lines flagged.
- New tests follow the `test_NNN_*` numbering and sit beside the existing repoquery and key tests.
- Both commit messages document the `${releasever}` expansion in `gpgkey` paths.
- Remaining commit message style-check warnings are false positives on option names such as `--repoid`.

## Design questions

| Question | Finding |
|---|---|
| Smallest change | Commit 1 is `+75/-4` in `qubesadmin/tools/qvm_template.py`, 57 non-test code lines excluding blanks and docstrings. Commit 2 is `+222/-0` in `qubesadmin/tests/tools/qvm_template.py`, 151 test code lines, ratio 2.65:1. |
| Owner of the state | `qrexec_repoquery()` is the single point where untrusted UpdateVM `qubes.TemplateSearch` output enters dom0. `_read_repo_configs()` is the one repo file reader shared by `get_enabled_repos()` and `get_keys_for_repos()`. `get_enabled_repos()` parallels `repolist()`, which imports the optional `python3-dnf` lazily and is kept out of core operations. |
| Reused helpers and fixtures | `_replace_dnf_vars()`, stdlib `configparser`, `fnmatch` and `re`, `TC_00_qvm_template`, `self.app.expected_calls`, `self.app.expected_service_calls`, and `self.assertAllCalled()`. |
| Hunks, branches, or tests to delete | None. |
| Changes beyond the bug | Only the one-line `_replace_dnf_vars()` call for `${releasever}` in `get_keys_for_repos()` and its test, both named in the commit messages. No packaging, version, changelog, manpage, or formatting edits. |

## Minor non-blocking notes

- A literal empty `--repoid=""` leaves the default-enabled repo set in place. `--repoid` is dom0-user-controlled and the fallthrough never includes disabled repositories, so this has no security impact.
- The `disablerepo` subtest of `test_129_b` uses a repo that is already disabled in the fixture. `test_220_get_enabled_repos_options` exercises comma-separated `disablerepo` after `enablerepo='*'` and fails if comma splitting breaks.
- `_append_keys()` is untouched and keeps default interpolation when building the payload string. That is a separate pre-existing issue, left out of this change.

## Mechanical checks

| Check | Result |
|---|---|
| Exact tree hash | `94e795333ef1bdd17dcf0ed622d63473d6b3ffb4` |
| Patch replay onto base | `rc=0`, same Commit 1 and HEAD trees |
| Commit split | Commit 1 code only, Commit 2 tests only |
| `pylint` on touched files | `rc=0`, `10.00/10` |
| Unit tests on HEAD | `Ran 138 tests in 0.110s`, `OK (skipped=2)` |
| Unit tests with Commit 1 alone | `Ran 126 tests in 0.112s`, `OK (skipped=2)` |
| Base code with Commit 2 tests | `FAILED (failures=9, errors=3, skipped=2)` |
| Commit message style-check | 0 failures on both commits |
| Shape style-check | 0 failures, 1 size warning (79 non-test lines, documented in the summary) |
