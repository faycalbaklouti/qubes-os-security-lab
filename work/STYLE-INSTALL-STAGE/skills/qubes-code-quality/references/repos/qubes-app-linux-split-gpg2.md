# qubes-app-linux-split-gpg2

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Python |
| Test | `./run-tests.sh --coverage` (`python3 -m unittest discover -p test_\*.py -v -s splitgpg2 -t .`) |
| Lint | `pylint splitgpg2`; `mypy --strict splitgpg2` |
| Reuse | `sanitize_int()`, the anchored bytes regexes and the `Filtered` exception in `splitgpg2/__init__.py` |
| Fixtures | `splitgpg2/test_*.py`; integration tests `splitgpg2tests/tests.py` |

Read at `main` c72f19ce425e (2026-12-07). Data: 43 PRs (Apr 2022 to Dec 2026), 75 non-merge commits since 2024-12-14 (57 in the norm set). The norm leaves out version bumps, bots, our account and AI or agent-style submissions (the family guide).

## 1. What it is

Split GPG v2: a filtering proxy for the gpg-agent Assuan protocol. In the client qube, `split-gpg2-client` (a systemd user service) exposes an agent socket. Each connection becomes a `qubes.Gpg2` qrexec call, and in the key qube the Python server (`splitgpg2/__init__.py`) checks every command and inquiry before passing it to the real `gpg-agent`. The server parses hostile input from the client qube, so it is the security-critical part.

## 2. Code style

- Layout: `splitgpg2/__init__.py` (the server: `GpgServer` with one `command_<NAME>` and `inquire_<NAME>` method per Assuan verb), `stdiostream.py` (vendored `StdoutWriterProtocol`), `__main__.py`. Unit tests are `splitgpg2/test_*.py`; integration tests are `splitgpg2tests/tests.py` plus `tests/test_*.py` helpers. Shell glue: `qubes.Gpg2.service`, `split-gpg2-client`, `gpg-agent-placeholder` (all bash), config example `qubes-split-gpg2.conf.example`.
- Typing is mandatory: CI runs `mypy --strict splitgpg2` (clean on `main`). 146 of 215 functions are annotated (68%); handlers look like `async def command_SETHASH(self, untrusted_args: Optional[bytes]) -> None` (`__init__.py:956`).
- Formatting: 4 spaces, `.pylintrc` `max-line-length=100` (100 lines over 79). Not black-formatted: `splitgpg2/__init__.py` would change in 1,195 diff lines and uses mostly single quotes (1,276 single to 322 double). Match the surrounding quotes and wrapping; never reformat the module. Only the integration tests were blackened (`fe1a4c9660`).
- Untrusted input: `untrusted_` prefix (269 identifiers). A rejected value raises `Filtered` (`:114`), which closes the connection after one error reply. Validate with the existing helpers: `sanitize_int()` (`:184`), the bytes regexes anchored `\A...\Z` (`_int_re`, `_hex_regex` `:181`, `cache_nonce_regex` `:235`, `command_argument_regex` `:237`), `verify_keygrip_arguments()` (`:671`), the s-expression parser and `check_letter_*` helpers, and the line limit in `read_one_line_from_client()` (`:651`). The validated value gets a new name (`hash_value = untrusted_hash`, `:976`).
- Logging: `self.log = logging.getLogger('splitgpg2.Server')`. `log_io()` (`:446`) replaces non-printable bytes before logging client data. Exceptions carry a message (marmarek on [#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12): "Generally, exceptions should be raised with a message").
- Comments explain non-obvious protocol facts. ben-grande asked to drop comments that restate the code, citing the Qubes coding style ([#33](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/33)).
- Prefer stdlib helpers (`os.makedirs`, `os.path.expanduser`, pathlib) and top-level imports ([#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12): "Please don't, pylint complains about it for a reason").

## 3. Tests and CI

- `checks:tests`: `python3 setup.py build` then `./run-tests.sh --coverage` with `ENABLE_SLOW_TESTS=1`, then codecov (`.gitlab-ci.yml`). `run-tests.sh` runs `python3 -m unittest discover -p test_\*.py -v -s splitgpg2 -t .`. Locally on `main`: 27 tests, OK (1 skipped), about 14 s; needs `gpg` and `gpg-agent`.
- `checks:pylint`: `pylint splitgpg2` (rated 10.00/10 on `main`, so any message fails). `checks:mypy`: `mypy --strict splitgpg2`. Tools come from `pip3 install -r ci/requirements.txt`, unpinned.
- Plus the shared r4.3 package builds (dom0 and Fedora/Debian VMs; no Arch).
- Integration tests: `splitgpg2tests/tests.py`, entry point `qubes.tests.extra.for_template` (`setup-tests.py`), run by openQA (22 of 43 PRs got a qubesos-bot openQA summary). In a disposable test dom0: `sudo -E python3 -m qubes.tests.run -v splitgpg2tests.tests/TC_00_Direct_<template>` (classes `TC_00_Direct`, `TC_10_Thunderbird`, `TC_20_Evolution`).
- What a change adds: a `TC_Server` unit test in `splitgpg2/test_server.py` (named `test_NNN_what`) that drives the real server against a temporary gpg home, and an integration test when the qrexec path changes. Reviewers check that the test exercises the change (marmarek on [#13](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/13): "This test doesn't really cover changes in the load_config_files() function"; ben-grande on [#33](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/33)).

## 4. Packaging

- RPM: `rpm_spec/split-gpg2.spec.in` (VM `split-gpg2` plus `-tests`) and `rpm_spec/split-gpg2-dom0.spec.in` (dom0: `/etc/qubes/policy.d/30-user-gpg2.policy` and the `splitgpg2tests` module). Debian: `debian/control` builds `split-gpg2`, `python3-splitgpg2` and `split-gpg2-tests` via pybuild (`debian/pybuild.testfiles` ships `qubes.Gpg2.service`).
- Put a dependency on the package that needs it (marmarek on [#15](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/15): socat is "needed by the `split-gpg2` package, not `python3-splitgpg2`"). Optional helpers are `Recommends` (`libnotify`, `desktop-notification-daemon`, ben-grande [#16](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/16)).
- A new option or behaviour is documented in `README.md` ("Configuration" section) and `qubes-split-gpg2.conf.example` (marmarek on [#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12), twice).
- `version` and `debian/changelog` change only in marmarek's `version X.Y.Z` commits (19 of 19 since 2022). Never in a PR.

## 5. Commits

| Measure (norm, n=57 since 2024-12-14) | Value |
|---|---|
| Subject length median / p90 | 41 / 58 chars (4 over 60) |
| Prefixed | 54% (`tests:` 26, `ci:` 2, `rpm:` 2) |
| Case after a prefix / without one | lowercase 30 of 31 / capitalised 26 of 26 |
| Has a body / lines (median) | 77% / 3 |

- Examples: `Ensure that we don't send overlong lines to the agent`, `Disallow invalid escape sequenced in unescape_D`, `rpm: adjust for openSUSE`, `tests: fix setting up IMAP on Whonix`.
- Bodies explain why and point to context: a QSB (`See QSB-124 for security impact.`, `a9acfa0285`), an upstream bug URL (`b3330f2cb9`), the commit being fixed (`Fixes: 98cdb20 "tests: use distribution's dogtail package"`, `56d7a969c9`), `Reported-by:` for reports. Issue line: bare `QubesOS/qubes-issues#N` (most common) or `Fixes QubesOS/qubes-issues#N`.
- Small commits: Simon Gaiser's QSB-124 hardening is four separate commits (`099dd9967d`, `9f4fde419a`, `a9acfa0285`, `74e9edb911`), with the rename apart from the fix. No fixup commits in a PR (marmarek on [#11](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/11): "Please squash `fixup!` commit to its base").
- Committers: marmarek 51 of 75, Simon Gaiser 12, Demi Marie Obenour 7.

## 6. PR descriptions

| Merged PRs (norm) | n | Visible words median / p75 |
|---|---|---|
| all | 37 | 17 / 27 |
| created since 2024-12-14 | 20 | 23 / 30 |

- 19% empty, no headings, 5% bullets, no folds, 3% code blocks, 38% with an issue reference, 8% with a test note, 46% single-commit.
- Shape: one to three sentences of why, then the issue line. Test output is not pasted; CI, codecov and openQA report results.
- Examples: [#24](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/24) (HW42): "Otherwise when the stdout stream is closed wait_closed will hang forever", plus one line per extra commit. [#30](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/30) (alimirjamali): one sentence of cause, then `Resolves: QubesOS/qubes-issues#10188`. [#25](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/25) (HW42): a one-sentence why.
- Closed unmerged: [#29](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/29) special-cased quote stripping for one option ("lets keep it consistent with other options"), [#11](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/11) became obsolete after [#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12), and [#41](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/41) was a maintainer copy of [#40](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/40) made to run CI.

## 7. What reviewers ask for

- Tests for each feature, which fail without it ([#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12), [#3](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/3), [#13](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/13), [#33](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/33)); coverage ([#2](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/2): "The diff coverage is `57.47%`").
- Green pylint and mypy, and tests on Debian too ([#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12), [#17](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/17), [#2](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/2), [#8](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/8)).
- Validation as strict as needed, not more: don't hardcode the largest `hash_algos` key, accept flags in any order ([#2](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/2)), and stay consistent across options ([#29](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/29)). New agent commands need a reason and the `allow_keygen` guard ([#3](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/3)).
- Readable code over handling never-happening cases ([#2](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/2): "at the cost of readability for all the 99.99999% other cases").
- Docs and config example updated, and log messages that give context ([#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12)); names that say what they do ([#12](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/12): "Maybe `auto_subkeys_keyring`?").
- Commit descriptions that cite the upstream reason ([#17](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/17)); no fixup commits ([#11](https://github.com/QubesOS/qubes-app-linux-split-gpg2/pull/11)).

## 8. Avoid

- Reformatting `splitgpg2/__init__.py` (black, double quotes) or adding untyped functions (CI fails `mypy --strict`).
- Passing client data to the agent before it matches an allow-list regex; logging raw client bytes without `log_io()`.
- Special cases for one config option, or comments that narrate the code.
- `version` or `debian/changelog` edits; README text that explains the change history instead of the behaviour.

## 9. Sources

- Code: `main` c72f19ce425e; line numbers above refer to it. Local runs on that commit: data/ci-local-runs.txt.
- Commits: data/commits-qubes-app-linux-split-gpg2.json, data/commit-stats-norm.json.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-linux-split-gpg2.jsonl, 43 PRs); data/prs-qubes-app-linux-split-gpg2.csv.
