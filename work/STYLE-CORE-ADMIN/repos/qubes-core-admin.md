# qubes-core-admin: how its maintainers write and accept changes

Read at `main` e4f81ba169bc (14 Dec 2026). Commit numbers cover `git log --since=2024-12-14 --no-merges` by people (500 commits); 93 commits from AI-assisted accounts, AI-disclosed PRs and our own account are counted separately. PR numbers come from the 200 most recently updated PRs (130 merged), of which 58 merged PRs are human-written. Reviewers: marmarek (Marek Marczykowski-Górecki, merges everything) and ben-grande (Ben Grande); also fepitre, piotrbartman, marmarta.

## 1. What it is

qubesd, the dom0 daemon of Qubes OS. It owns `qubes.xml`, starts and stops qubes through libvirt and Xen, manages storage pools, devices, firewall rules and backups, and serves the Admin API (`admin.*`) and the calls qubes make into dom0 (`qubes.FeaturesRequest`, `qubes.NotifyTools`, `qubes.NotifyUpdates`). It runs as root in dom0 and parses requests from less trusted qubes, so every API handler is a trust boundary. Python 3 with asyncio, shipped as the dom0 RPM `qubes-core-dom0`; `main` is 4.4 development (`version` 4.4.1) and `release4.3` receives cherry-picks.

## 2. Code style

Layout: `qubes/api/` (`admin.py` Admin API, `misc.py` calls from qubes, `internal.py`), `qubes/vm/` (qube classes, `mix/`), `qubes/ext/` (extensions hooked on events), `qubes/storage/` (pool drivers), `qubes/tests/` (+ `integ/`), `qvm-tools/`, `qubes-rpc/`, `qubes-rpc-policy/`, `templates/` (libvirt XML).

Formatting
- black, 80 columns, on `qubes/` (CI `lint` job, `.gitlab-ci.yml:71-74` with `common.yml` `BLACK_ARGS: -l80`). The tree is fully black-formatted: 5869 double-quoted vs 26 single-quoted strings outside tests. CI installs Fedora's current `python3-black`; when black changes, a maintainer reformats the tree in a separate commit (c290253e "Format files with black 26.5.1"). If black rewrites lines you did not touch, leave them out of your commit.
- pylint with the repo `.pylintrc` (`max-line-length=80`, line 98). Only 44 non-test lines exceed 80 columns, mostly docstring and comment text.
- String formatting: `.format()` (368 uses) and f-strings (161) coexist and `consider-using-f-string` is disabled. Use what the file already uses: "I don't see f-strings being used on this file." ([#790](https://github.com/QubesOS/qubes-core-admin/pull/790), ben-grande).
- Logging passes arguments instead of formatting: `self.app.log.warning(exc_fmt, meth, arg, src, dest, ...)` (`qubes/api/__init__.py:486`). Qube-specific messages go through `vm.log`, created by `qubes.log.get_vm_logger()` (`qubes/vm/__init__.py:365`).

Naming
- snake_case, enforced by `.pylintrc` regexes; short names only from `good-names` (`vm`, `ip`, `fd`, `e`, `ex`, `log`, ...).
- Tests: classes `TC_NN_Name`, methods `test_NNN_description` (`.pylintrc:57,63`; 299 of 304 methods in `qubes/tests/api_admin.py`). Give a new test the next free number beside related tests (`test_320_feature_set`, `test_321_feature_set_empty`, `test_322_feature_set_invalid_value`).
- A value read from a less trusted source is named `untrusted_*` until validated (518 occurrences in non-test code). API handlers must name the payload argument `untrusted_payload` (`qubes/api/__init__.py:83-88`).

Imports and typing
- `import qubes.exc` style, used fully qualified (`qubes.exc.QubesVMNotFoundError`). `wrong-import-order` and `import-outside-toplevel` are disabled.
- Type hints are optional: 24% of all functions and 44% of the functions people added since Dec 2024 (176 of 400) are annotated. mypy runs in CI, so a hint you add must check; write `bool | None` as in `qubes/api/__init__.py:44-48`.

Errors on API-reachable paths
- Raise `qubes.exc.*`. qubesd sends a `QubesException` message back to the caller (`qubes/api/__init__.py:500`), logs and returns `PermissionDenied` and `ProtocolError` (line 485), and logs anything else as "unhandled exception" (line 526) without a proper reply to the client.
- `ProtocolError` for a malformed request, `PermissionDenied` for a refusal, `QubesValueError` or `QubesPropertyValueError` for a user-facing invalid value, the specific `QubesVM*Error` for a qube state (`qubes/exc.py`). Non-test code raises `qubes.exc` 323 times and built-ins 108 times (mostly `NotImplementedError` in abstract methods and `ValueError` for programming errors).
- Catch specific exceptions (252 specific handlers vs 28 `except Exception` and 21 bare `except`).

Input from other qubes: reuse these helpers
- Handler pattern (`vm_feature_set`, `qubes/api/admin.py:1542`): decode strictly (`decode("ascii", errors="strict")`), check against an allow-list (`re.match(r"\A[\x20-\x7E]*\Z", ...)`), copy to a trusted name and `del untrusted_payload`, call `self.fire_event_for_permission(...)` before acting, then `self.app.save()`.
- `self.enforce(cond, reason=...)` (`qubes/api/__init__.py:345`), `self.enforce_arg(...)` (333), `self.validate_number(untrusted_number, name)` (357), `self.fire_event_for_filter(iterable)` for listings (329).
- Names and values: `qubes.vm.validate_name` (`qubes/vm/__init__.py:44`), `_validate_feature_name` (`qubes/api/admin.py:105`), `qubes.utils.validate_label_name` and `validate_label_value` (`qubes/utils.py:556,571`), `qubes.utils.sanitize_stderr_for_log` before logging output from a qube (377).
- What a qube writes to QubesDB is read through `vm.untrusted_qdb`; `qubes.FeaturesRequest` decodes ASCII and checks a safe character set before firing `features-request` (`qubes/api/misc.py:56-78`). Extensions that handle `features-request` take only keys they know, and a qube may set its own flags but not clear them (`qubes/ext/core_features.py`, and the Whonix add-on).
- A new `admin.*` method needs the `@qubes.api.method(...)` decorator with `wants_arg`, `wants_payload`, `dest_adminvm`, `scope` and `read`/`write`/`execute`, its name in `ADMIN_API_METHODS_SIMPLE` (`Makefile:4`, installed as a qrexec service at line 178, admin policy generated at line 185), a test in `qubes/tests/api_admin.py`, and the client half in qubes-core-admin-client (separate PR, linked).

Events, properties, docs
- Behaviour hooks are `@qubes.events.handler("property-set:...")` on qube classes and `@qubes.ext.handler(...)` in `qubes/ext/`. Properties are declared with `qubes.property("name", type=..., default=..., doc="...")` (`qubes/vm/qubesvm.py:816`).
- Docstrings are reST for Sphinx (`:param ...:` in 145 functions, Google style in 3). `missing-docstring` is disabled and 46% of functions have one; add one when the behaviour is not obvious from the name.
- Every new `.py` file starts with the LGPL-2.1-or-later "The Qubes OS Project" header with a `Copyright (C) <year> <author>` line (21 of 21 new human-written files since Dec 2024; copy `qubes/ext/relay.py:1-18`).

## 3. Tests and CI

CI jobs (`.gitlab-ci.yml`):
- `checks:pylint`: `PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes` (pylint unpinned, from `ci/requirements.txt`).
- `checks:tests`: `PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests`, which runs `python3 -m coverage run --rcfile=ci/coveragerc -m pytest` (`run-tests:71`) with LVM and ZFS pools and `libqubes-pure.so.0` built from qubes-linux-utils; coverage goes to Codecov.
- `mypy`: `mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ --junit-xml mypy.xml qubes`.
- `lint`: `black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes` (pylint skipped in this job).
- Build, install and openQA jobs come from `r4.3/gitlab-*.yml`.

Local runs:
```
git clone https://github.com/QubesOS/qubes-core-qrexec ../qubes-core-qrexec   # run-tests adds it to PYTHONPATH
./run-tests qubes/tests/api_admin.py -k feature_set      # arguments go to pytest
PYTHONPATH=test-packages:../qubes-core-qrexec python3 -m pylint qubes
black -l80 --check --diff qubes
mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
```
Integration tests run in dom0 of a test machine only (they create and remove `test-*` qubes): stop qubesd, run `sudo -E python3 -m qubes.tests.run -v qubes.tests.integ.<module>`, start qubesd again (the wrapper in [#867](https://github.com/QubesOS/qubes-core-admin/pull/867)).

Where tests go: the module for the area (`api_admin.py`, `vm/qubesvm.py`, `ext_*.py`, `storage_*.py`, `devices_*.py`, `firewall.py`, `backup.py`), integration in `qubes/tests/integ/`. List a new module in `load_tests` (`qubes/tests/__init__.py:1873`), which `qubes.tests.run` uses; pytest finds it through `testpaths = qubes/tests` (`setup.cfg:10`).

How tests look: `unittest` classes. API tests call `self.call_mgmt_func(b"admin.vm.feature.Set", b"test-vm1", b"test-feature", b"value")` (`api_admin.py:146`) and assert the result and `self.app.save.called`; a rejection test asserts the exception and that nothing changed (`test_322_feature_set_invalid_value`). Mock the way neighbouring tests do: "Mock `qdb` just as you did on `test_005_qdb_ready_later`" ([#907](https://github.com/QubesOS/qubes-core-admin/pull/907)).

What a fix adds: a unit test, in the same commit or in a `tests:` commit beside it (51% of commits touch tests; 80 of 500 are `tests:` commits). marmarek asks to "write such test first, to see the failure and only then fix it" ([#859](https://github.com/QubesOS/qubes-core-admin/pull/859)).

After the PR opens: qubesos-bot posts an "OpenQA test summary" (65 PRs in the data); maintainers start runs with `openQArun ...` comments and retry pipelines with `PipelineRetry`. Look at failures near your change.

## 4. Packaging

- One spec, `rpm_spec/core-dom0.spec.in`, built for the dom0 host only (`.qubesbuilder`). `Version: @VERSION@` comes from `version`; `%changelog` is `@CHANGELOG@`, which the builder fills.
- Only Marek bumps `version`, in standalone `version 4.4.x` commits (32 of 33 version commits since Dec 2024). A PR never touches `version` or the changelog.
- A newly installed file goes into the `install` target of `Makefile` and `%files` of the spec in the same commit; a new `admin.*` method also goes into `ADMIN_API_METHODS_SIMPLE` (section 2).
- Cross-component needs are `Requires: <package> >= <version>` lines in the spec (`qubes-core-qrexec-dom0 >= 4.3.0`). Say in the PR which other PR it needs (`Requires: <url>`).
- PRs target `main`. Marek cherry-picks fixes to `release4.3` with `-x` (137 `cherry picked from commit` lines there since June 2025) and bumps 4.3.x. State in the PR whether 4.3 is affected; don't open a release4.3 PR unless asked.

## 5. Commits

500 commits by people since 2024-12-14: Ben Grande 185, Marek 177, Guillaume Chinal 22, Rusty Bird 18, Piotr Bartman-Szwarc 16, Frédéric Pierret 12, parulin 12.

- Subject: median 43 characters, p90 60; 10% are longer than 60. Imperative; the commonest first words are add, fix, version, skip, remove, update. A final period appears once in 500.
- Prefix in 31%: mostly `tests:` (80), then `storage:` (12), `storage/reflink:` (7), `q-dev:` (6), `ci:` (6), `api/admin:`, `ext/block:`. An unprefixed subject is a capitalized sentence (84%); after a prefix the first word is lowercase (97%). The excluded AI-assisted commits prefix 82% of subjects and run longer (median 53).
- Body in 58% of commits: median 3 lines, p90 9, wrapped at 72 (6% have a longer line). It says what was wrong and why this change.
- Issue lines go last. Marek writes `Fixes QubesOS/qubes-issues#N` or a bare `QubesOS/qubes-issues#N` line for a related issue; Ben writes `For: https://github.com/QubesOS/qubes-issues/issues/N` (78 commits) and `Fixes: <url>`. The builder's issue notifier counts only `Fixes` or `Closes` followed by a space as a fix and then labels the issue as the package moves to testing and stable (qubes-builderv2-github `githubbuilder/notify_issues.py:45-50`); other forms are listed as mentions only. Write `Fixes QubesOS/qubes-issues#N` for a fix and a bare `QubesOS/qubes-issues#N` line otherwise.
- Signed-off-by appears in 2 of 500 commits and Co-authored-by in 2, both for real people.
- Size: the median commit changes 1 file and 5 non-test lines (p75 24, p90 83). 73% of the 229 merged PRs are a single commit (p90 3). No `fixup!` commits.
- Marek merges every PR with `Merge remote-tracking branch 'origin/pr/N'`, so each commit lands as written and the PR title never reaches history. He does not squash for contributors because that "would invalidate commit signature, which I'd like to preserve" ([client #499](https://github.com/QubesOS/qubes-core-admin-client/pull/499)): squash review fixes yourself, keeping separate commits only for separate changes.

## 6. PR descriptions

58 merged human PRs. Visible words (outside code blocks and folds): median 37, p75 59, p90 118. Maintainers: median 24 (44 PRs). Other contributors: median 61, p75 126 (14 PRs). Merged PRs from AI-assisted accounts or ours: median 104 (72 PRs).

Shape: plain paragraphs. Headings in 2%, bullets in 14%, an issue reference in 53%, a link to a companion PR in 38% (`For:`, `Requires:`, `related:` lines), a test note in 22%, a code block in 9%; no `<details>` folds and no images.

Usual forms: one to three sentences of cause and fix plus the issue line; "See commit message" for a one-commit PR ([#972](https://github.com/QubesOS/qubes-core-admin/pull/972)); a list of companion PRs for a cross-repository change ([#857](https://github.com/QubesOS/qubes-core-admin/pull/857)); a test note after `---`.

Examples:
- [#915](https://github.com/QubesOS/qubes-core-admin/pull/915) (fepitre, 55 words): what leaked, the fix in terms of existing calls ("Filter them like admin.Events and admin.vm.List"), and why.
- [#834](https://github.com/QubesOS/qubes-core-admin/pull/834) (contributor, 59 words): cause, consequence, then "To reproduce:" with a short dom0 shell session.
- [#1028](https://github.com/QubesOS/qubes-core-admin/pull/1028) (ben-grande, 23 words): cause, a `For:` link, `---`, and "Untested."

Closed without merge (12 in the data): superseded by a maintainer's own PR ([#913](https://github.com/QubesOS/qubes-core-admin/pull/913) by #919, [#917](https://github.com/QubesOS/qubes-core-admin/pull/917) by #918), picked by hand ([#883](https://github.com/QubesOS/qubes-core-admin/pull/883)), commits never squashed after review ([#790](https://github.com/QubesOS/qubes-core-admin/pull/790)), not supported by the layer below ([#928](https://github.com/QubesOS/qubes-core-admin/pull/928), libvirt's Xen driver), or against an intentional design ([#985](https://github.com/QubesOS/qubes-core-admin/pull/985)).

For our PRs: keep the visible text near the contributor median (target 60 words, limit 120) and put our folded traces after it; no human PR here has folds, so the text above them must stand alone.

## 7. What reviewers ask for

Maintainer comments in the core-admin and client data (1045 comments), by keyword: tests (85 PRs), design or approach (47), commit hygiene (46), error handling (45), docs (43), naming (31), packaging (28), input validation (20).

- A test that shows the bug: "write such test first, to see the failure and only then fix it" ([#859](https://github.com/QubesOS/qubes-core-admin/pull/859)); regressions surface in openQA after merge ([#904](https://github.com/QubesOS/qubes-core-admin/pull/904)).
- The design that fits the system: "For encrypted volumes, `import_data` should return a path to a luks mapping" ([#871](https://github.com/QubesOS/qubes-core-admin/pull/871)); a permission split is deliberate: "the choice of making `admin.backup.Execute` non-cancelable was intentional" ([#985](https://github.com/QubesOS/qubes-core-admin/pull/985)); one pass instead of three, and no "excessive micro-optimization" ([#999](https://github.com/QubesOS/qubes-core-admin/pull/999), ours).
- The file's own style, and messages that explain: "Please adjust the message to explain why the request is invalid." ([#790](https://github.com/QubesOS/qubes-core-admin/pull/790)).
- Clean history: "Please squash the commits." ([#790](https://github.com/QubesOS/qubes-core-admin/pull/790)); "There still is a merge commit." ([#883](https://github.com/QubesOS/qubes-core-admin/pull/883)); keep a maintainer's commit as is and add yours on top ([#1005](https://github.com/QubesOS/qubes-core-admin/pull/1005)); tests that pass on `main` in one commit, the fix with its tests in the next ([#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006)).
- Names that say what a thing is: "Better use other name like `vm`." ([#870](https://github.com/QubesOS/qubes-core-admin/pull/870)).
- Documentation of new interactions: "this whole shutdown interaction must be documented somewhere" ([#908](https://github.com/QubesOS/qubes-core-admin/pull/908), marmarek's review).
- Human-written text with AI use disclosed: AI "also tends to generate very verbose descriptions" ([#905](https://github.com/QubesOS/qubes-core-admin/pull/905)); to us: "write the PR description and commit messages instead of making AI do it" ([#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006)).

## 8. Avoid

- Built-in exceptions on API paths: the client gets no error reply.
- Using an `untrusted_*` value before it is validated, or acting before `fire_event_for_permission`.
- Reformatting untouched lines, or switching the file's string-format style, inside a fix.
- Editing `version` or `%changelog`, or opening a release4.3 PR unasked.
- A `component:` prefix on every subject, subjects over 60 characters, bodies that retell the investigation.
- Merge commits, `fixup!` commits, or a rewritten maintainer commit.
- Micro-optimisations and extra passes over data ([#999](https://github.com/QubesOS/qubes-core-admin/pull/999)).
- Headings and bullet lists in a PR body; long bodies (AI-assisted median 104 words vs 37).

## 9. Sources

- Code: QubesOS/qubes-core-admin `main` e4f81ba169bc; QubesOS/qubes-continuous-integration 47b178b862fb (`common.yml` `.lint`); QubesOS/qubes-builderv2-github 4d5630ed3c3c (`githubbuilder/notify_issues.py`).
- Commit data: `data/commit-stats-qubes-core-admin.json`, `data/commits-qubes-core-admin.csv`, `data/merges-qubes-core-admin.json`, `data/trailers-per-author.json`, `data/new-defs-annotations.json`.
- PR data: `prs/qubes-core-admin.jsonl` (200 most recently updated PRs, GitHub API, 14 Dec 2026); derived `data/pr-stats-qubes-core-admin.json`, `data/prs-qubes-core-admin.csv`, `data/review-categories-core-admin-client.json`, `data/maintainer-comments-core-admin-client.json`, `data/verified-quotes.json`.
- Excluded from norms: hippalectryon-0 (its commits also appear as `anon <@>`), bhuvan-somisetty, PRs with an AI disclosure in the body (except marmarta's #887, whose notice says no code was generated), faycalbaklouti (ours), bots.
- Threads quoted: #790, #834, #857, #859, #867, #870, #871, #883, #904, #905, #907, #908, #913, #915, #917, #928, #972, #985, #999, #1005, #1006, #1028 (all `https://github.com/QubesOS/qubes-core-admin/pull/N`) and qubes-core-admin-client #499.
