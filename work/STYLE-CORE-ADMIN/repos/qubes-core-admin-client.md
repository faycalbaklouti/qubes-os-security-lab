# qubes-core-admin-client: how its maintainers write and accept changes

Read at `main` 9bd168a0688e (7 Dec 2026). Commit numbers cover `git log --since=2024-12-14 --no-merges` by people (238 commits); 90 commits from AI-assisted accounts, AI-disclosed PRs and our own account are counted separately. PR numbers come from the 200 most recently updated PRs (147 merged), of which 96 merged PRs are human-written. Reviewers: marmarek (merges everything) and ben-grande; also marmarta, piotrbartman, fepitre.

## 1. What it is

`qubesadmin`, the Python client library of the Admin API, and the `qvm-*` and `qubes-prefs` tools built on it. It runs in dom0 and in management or GUI qubes and talks to qubesd through a local socket (`QubesLocal`, `qubesadmin/app.py:913`) or qrexec (`QubesRemote`, line 1106). It also restores backups, which may be hostile. Shipped as `qubes-core-admin-client` and `python3-qubesadmin` (RPM, Debian, Arch); `main` is 4.4 development (`version` 4.4.3) and `release4.3` receives cherry-picks.

## 2. Code style

Layout: `qubesadmin/` (`app.py`, `base.py`, `vm/`, `devices.py`, `storage.py`, `firewall.py`, `features.py`, `tags.py`, `events/`, `backup/`, `utils/`), `qubesadmin/tools/` (one module per command), `qubesadmin/tests/` (mirrors the package, `tests/tools/` per command), `doc/manpages/*.rst`, `scripts/`, `etc/`.

Formatting
- pylint is the only style check in CI (`.gitlab-ci.yml:14`); `.pylintrc` sets `max-line-length=80` (line 93) and only 2 non-test lines exceed it.
- black is not run in CI and the repo is half converted: 2085 double- vs 2803 single-quoted strings in non-test code, tests mostly single-quoted (12729 vs 3306). marmarek: "it's never a good time to run black on the whole repo" because every open PR would need a rebase; instead, when changing a file no other PR touches, "run black on it first (in a separate commit!)" ([#412](https://github.com/QubesOS/qubes-core-admin-client/pull/412)). Examples: 209fd42 "Blacken qvm-start", 86f3bb8 "Format utils with black". Inside a fix, keep the file's current quoting and layout.
- String formatting: `.format()` (194), f-strings (126), `%` (27). Use the file's style.

Naming
- snake_case under the `.pylintrc` regexes. This `.pylintrc` has no `test_NNN_` rule, but 837 of 882 test methods use `test_NNN_name` and classes are `TC_NN_name` (`TC_00_qvm_features`); follow that.

Typing
- `pyproject.toml` asks for annotations on every non-test function (`[tool.ruff.lint] select = ["ANN", ...]`, tests exempt), but ruff sits in the `future-dev` group and CI runs neither ruff nor mypy. 64% of non-test functions are annotated; people annotated 52% of the functions they added since Dec 2024 (58 of 111). Annotate new non-test functions and keep the hints true: marmarek's review of the typing series asked for code changes "eliminating `... | None` where it really can't happen" ([#412](https://github.com/QubesOS/qubes-core-admin-client/pull/412)).

Errors and tools
- Library code raises `qubesadmin.exc.*`, which mirrors qubesd's hierarchy (`QubesVMNotFoundError`, `QubesValueError`, `QubesPropertyValueError`; `qubesadmin/exc.py`). Non-test code raises it 137 times and built-ins 84 times.
- A tool is `main(args=None, app=None)` with a `qubesadmin.tools.QubesArgumentParser` and its actions (`VmNameAction`, `PropertyAction`, `qubesadmin/tools/__init__.py:41-310`); usage errors go to `parser.error(...)`, runtime failures to `parser.error_runtime(e)`, success returns 0 (`qubesadmin/tools/qvm_features.py:52-96`).
- Every property read is an Admin API call. Keep the common path cheap: marmarek rejected a change because "it makes the common case execute yet another requests" ([#499](https://github.com/QubesOS/qubes-core-admin-client/pull/499)).
- Leave enforcement to qubesd: "Let the server side enforce the timeout, that's enough." ([#469](https://github.com/QubesOS/qubes-core-admin-client/pull/469)).

Untrusted input
- Backups: `qubesadmin/backup/restore.py` parses `untrusted_header_text` (line 185) and `--paranoid-mode` restores through a disposable (`qubesadmin/backup/dispvm.py`); the mode "exists for cases of potentially malicious backup archive" ([#498](https://github.com/QubesOS/qubes-core-admin-client/pull/498)).
- Templates: downloaded packages go through `verify_rpm()` (`qubesadmin/tools/qvm_template.py:781`).
- Files from qubes: don't process them in a place that trusts them; ben-grande on a wallpaper tool: "This has the problem of trusting the image." ([#453](https://github.com/QubesOS/qubes-core-admin-client/pull/453)).
- Running commands in qubes: "I don't want more uses of qubes.VMShell instead of qubes.VMExec." ([#398](https://github.com/QubesOS/qubes-core-admin-client/pull/398)).

Docs and headers
- Docstrings are reST (`:param` in 132 functions). Every file carries the LGPL "The Qubes OS Project" header (53 of 53 non-test files).

## 3. Tests and CI

CI jobs (`.gitlab-ci.yml`, templates from `devel/gitlab-*.yml`):
- `checks:pylint`: `pip3 install --quiet --group=dev .`, then `PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin`.
- `checks:tests`: `python3 -m build --no-isolation`, then `xvfb-run ./run-tests` with `ENABLE_SLOW_TESTS=1`; `run-tests` runs `python3 -m coverage run --rcfile=ci/coveragerc -m unittest discover -s qubesadmin/tests -p '*.py' -v` (`run-tests:13`), and coverage goes to Codecov, which comments patch coverage on the PR.
- Package builds for dom0 and VM templates from the `devel` templates.

Local runs:
```
pip3 install --group=dev .                     # or the distro packages
PYTHONPATH=test-packages python3 -m pylint --extension-pkg-whitelist=rpm,lxml qubesadmin
PYTHONPATH=test-packages python3 -m unittest -v qubesadmin.tests.tools.qvm_features
xvfb-run ./run-tests -k test_001_set           # whole suite or a pattern
make -C doc man                                # same doc build the packages run
```

Where tests go: `qubesadmin/tests/<module>.py` for library code, `qubesadmin/tests/tools/<command>.py` for a tool.

How tests look: no qubesd is needed. Fill `self.app.expected_calls[(dest, method, arg, payload)] = b"0\x00<reply>"` for every call the code should make, run the code, then `self.assertAllCalled()`; an unexpected call fails the test (`qubesadmin/tests/__init__.py:201-242`). Tools are called as `qubesadmin.tools.qvm_features.main(["some-vm"], app=self.app)` with output captured by `qubesadmin.tests.tools.StdoutBuffer`.

What a fix adds: a unit test (42% of commits touch tests; 30% of code commits include them in the same commit). A changed option also needs its manpage text: marmarek's checklist for a new `qvm-ls` option was sign the commit, "add option to the man page", and add a test ([#111](https://github.com/QubesOS/qubes-core-admin-client/pull/111)).

## 4. Packaging

- `rpm_spec/qubes-core-admin-client.spec.in`, `debian/` (`control`, `rules`, `changelog`, `qubes-core-admin-client.install`) and `archlinux/PKGBUILD.in`. Version from `version`; the RPM `%changelog` is `@CHANGELOG@`.
- Only Marek edits `version` and `debian/changelog`, together, in `version 4.4.x` commits (26 of 26 since Dec 2024; 5b0fa85). A PR touches neither.
- The package build runs `make -C doc ... man` (spec line 65, `debian/rules:14`), and `qubesadmin/tools/dochelpers.py:153` fails it when an option has no manpage text: "The build fails because of missing man page entry" ([#466](https://github.com/QubesOS/qubes-core-admin-client/pull/466)).
- A new command needs a `[project.scripts]` entry in `pyproject.toml`, `doc/manpages/<command>.rst`, and a `man_pages` entry in `doc/conf.py` (line 359): "Man page is not installed, you need to add it to the list in `doc/conf.py`" ([#387](https://github.com/QubesOS/qubes-core-admin-client/pull/387)). The RPM and Debian file lists use globs (`%{_bindir}/qvm-*`, `usr/bin/*`), so they rarely change.
- Keep packaging changes that only matter later out of the PR: "please drop this change from the PR to ease testing" ([#520](https://github.com/QubesOS/qubes-core-admin-client/pull/520)); no dependency lock files ("I'm not okay with committing lock file with some arbitrary versions", [#412](https://github.com/QubesOS/qubes-core-admin-client/pull/412)).
- PRs target `main`; Marek cherry-picks to `release4.3` (167 commits there since June 2025).

## 5. Commits

238 commits by people since 2024-12-14: Marek 86, Ben Grande 53, Ali Mirjamali 22, Rusty Bird 14, Andreas Glashauser 11, Marta Marczykowska-Górecka 9, parulin 9, Piotr Bartman-Szwarc 9.

- Subject: median 39 characters, p90 58; 8% are longer than 60. Imperative (add, fix, version, document, use, revise, remove); a final period in 2 of 238.
- Prefix in 30%: `tests:` (9), `q-dev:` (9), `doc:` (6), `qvm-template:`, `storage:`, `tools/qvm-volume:` (4 each). An unprefixed subject is a capitalized sentence (79%); after a prefix the first word is lowercase (94%).
- A subject says what the commit achieves: "What this commit is about is exiting with the appropriate code." ([#457](https://github.com/QubesOS/qubes-core-admin-client/pull/457), ben-grande, asking for a new title).
- Body in 56%: median 3 lines, p90 7, wrapped at 72 (5% have a longer line).
- Issue lines go last: `Fixes QubesOS/qubes-issues#N` (29 commits), bare `QubesOS/qubes-issues#N` lines (17), Ben's `For: <url>` (27), Ali Mirjamali's `related:`/`resolves: <url>`. Only `Fixes` or `Closes` followed by a space makes the builder's notifier label the issue as fixed (qubes-builderv2-github `githubbuilder/notify_issues.py:45-50`), so write `Fixes QubesOS/qubes-issues#N`.
- No Signed-off-by (1 of 238) and no Co-authored-by.
- Size: the median commit changes 1 file and 9 non-test lines (p75 23, p90 64). 73% of the 115 merged PRs are one commit (p90 3); no `fixup!` commits.
- Marek merges with `Merge remote-tracking branch 'origin/pr/N'` and asks contributors to squash review fixes ("can you squash the commits together?", [#499](https://github.com/QubesOS/qubes-core-admin-client/pull/499)) because doing it himself would break their signatures.

## 6. PR descriptions

96 merged human PRs. Visible words: median 20, p75 44, p90 81. Maintainers: median 16 (75 PRs). Other contributors: median 37, p75 66 (21 PRs). Merged PRs from AI-assisted accounts or ours: median 64, and 31% of them use headings (51 PRs).

Shape: plain paragraphs. Headings in 2%, bullets in 8%, an issue reference in 62%, a link to a companion PR in 58%, a test note in 7%, a code block in 3%; no folds, no images. The companion link matters here because most client changes pair with a qubesd or GUI change: `Requires: https://github.com/QubesOS/qubes-core-admin/pull/870` ([#496](https://github.com/QubesOS/qubes-core-admin-client/pull/496)), `For: .../qubes-desktop-linux-manager/pull/328` ([#515](https://github.com/QubesOS/qubes-core-admin-client/pull/515)).

Examples:
- [#505](https://github.com/QubesOS/qubes-core-admin-client/pull/505) (marmarek, 29 words): cause, then the fix ("Put empty string in that place, instead of None, to avoid" a sort error), then `Fixes`.
- [#497](https://github.com/QubesOS/qubes-core-admin-client/pull/497) (ben-grande, 60 words): when the situation arises ("The summary might be denied in case the user didn't allow the call") and why backup should still run.
- [#490](https://github.com/QubesOS/qubes-core-admin-client/pull/490) (contributor, 46 words): issue link, the real behaviour, "Update the man page to describe the actual behavior.", and whether 4.3 is affected.

Closed without merge (15 in the data): solved elsewhere ([#474](https://github.com/QubesOS/qubes-core-admin-client/pull/474), "Solved in" core-admin #857; [#387](https://github.com/QubesOS/qubes-core-admin-client/pull/387) continued in #470), design refused ([#473](https://github.com/QubesOS/qubes-core-admin-client/pull/473), a client-side dependency check; [#453](https://github.com/QubesOS/qubes-core-admin-client/pull/453), a wallpaper tool), a wrong premise ([#418](https://github.com/QubesOS/qubes-core-admin-client/pull/418): "Nope, the code is correct"), and Marek's CI experiments.

For our PRs: target 40 visible words, limit 80, with one `Requires:` line when the change pairs with another PR; our folded traces go below.

## 7. What reviewers ask for

Shared keyword counts with core-admin are in that guide; client-specific requests:
- Keep logic on the server: duplicating qubesd's check "in an inherently racy way" was refused ([#473](https://github.com/QubesOS/qubes-core-admin-client/pull/473)); "Let the server side enforce the timeout" ([#469](https://github.com/QubesOS/qubes-core-admin-client/pull/469)).
- Fewer Admin API calls: "it makes the common case execute yet another requests" ([#499](https://github.com/QubesOS/qubes-core-admin-client/pull/499)).
- Safe primitives and trust: VMExec over VMShell ([#398](https://github.com/QubesOS/qubes-core-admin-client/pull/398)); don't open untrusted files where they are trusted ([#453](https://github.com/QubesOS/qubes-core-admin-client/pull/453)).
- Manpages with every option and command ([#466](https://github.com/QubesOS/qubes-core-admin-client/pull/466), [#387](https://github.com/QubesOS/qubes-core-admin-client/pull/387), [#111](https://github.com/QubesOS/qubes-core-admin-client/pull/111)).
- Formatting in its own commit, only for files no other PR touches ([#412](https://github.com/QubesOS/qubes-core-admin-client/pull/412)).
- Squashed history and a subject that states the effect ([#499](https://github.com/QubesOS/qubes-core-admin-client/pull/499), [#457](https://github.com/QubesOS/qubes-core-admin-client/pull/457)).
- Accurate type hints rather than many ([#412](https://github.com/QubesOS/qubes-core-admin-client/pull/412)).

## 8. Avoid

- Blackening a whole file inside a fix, or a file another open PR touches.
- A new or changed option without manpage text (the package build fails) and without a test in `qubesadmin/tests/tools/`.
- Re-implementing a qubesd check in the client, or extra Admin API calls per qube in a loop.
- `qubes.VMShell` where `qubes.VMExec` works; handling untrusted files outside a disposable.
- Lock files, pinned dependencies, or `Conflicts:`/`Requires:` changes in a fix PR.
- Editing `version` or `debian/changelog`.
- Headings and long bodies in the PR (AI-assisted median 64 words vs 20).

## 9. Sources

- Code: QubesOS/qubes-core-admin-client `main` 9bd168a0688e; QubesOS/qubes-continuous-integration 47b178b862fb; QubesOS/qubes-builderv2-github 4d5630ed3c3c.
- Commit data: `data/commit-stats-qubes-core-admin-client.json`, `data/commits-qubes-core-admin-client.csv`, `data/merges-qubes-core-admin-client.json`, `data/trailers-per-author.json`, `data/new-defs-annotations.json`.
- PR data: `prs/qubes-core-admin-client.jsonl` (200 most recently updated PRs, GitHub API, 14 Dec 2026); derived `data/pr-stats-qubes-core-admin-client.json`, `data/prs-qubes-core-admin-client.csv`, `data/review-categories-core-admin-client.json`, `data/verified-quotes.json`.
- Excluded from norms: hippalectryon-0 (also the `anon <@>` commits), PRs with an AI disclosure in the body (#495, #498, #499, #500, #502, #503, #504, #508, #509), faycalbaklouti (ours), bots. Reviewer comments on excluded PRs still count as evidence of what maintainers ask for.
- Threads quoted: #111, #387, #398, #412, #418, #453, #457, #466, #469, #473, #474, #490, #496, #497, #498, #499, #505, #515, #520 (all `https://github.com/QubesOS/qubes-core-admin-client/pull/N`).
