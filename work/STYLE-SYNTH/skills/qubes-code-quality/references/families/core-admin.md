# Family: core-admin

Core administration family: shared practice, differences.

Repositories: qubes-core-admin (qubesd), qubes-core-admin-client (`qubesadmin` and the `qvm-*` tools), qubes-core-libvirt (libvirt packaging), qubes-core-admin-addon-whonix and qubes-core-admin-addon-kicksecure (qubesd extensions). Per-repository guides are in `repos/`. Numbers count human commits since 2024-12-14 and human merged PRs among the 200 most recently updated PRs per repository; AI-assisted accounts (hippalectryon-0, whose commits also appear as `anon <@>`, and bhuvan-somisetty), PRs with an AI disclosure, our own account and bots are counted separately.

| Repository | Test | Guide |
|---|---|---|
| qubes-core-admin | `./run-tests qubes/tests/<module>.py -k <name>` (pytest; needs a qubes-core-qrexec checkout beside it) | [repos/qubes-core-admin.md](../repos/qubes-core-admin.md) |
| qubes-core-admin-addon-kicksecure | none; install the RPM in dom0, restart qubesd, create or retemplate a qube and check its tags | [repos/qubes-core-admin-addon-kicksecure.md](../repos/qubes-core-admin-addon-kicksecure.md) |
| qubes-core-admin-addon-whonix | none; install the RPM in dom0, restart qubesd, create or retemplate a qube and check its tags and properties | [repos/qubes-core-admin-addon-whonix.md](../repos/qubes-core-admin-addon-whonix.md) |
| qubes-core-admin-client | `xvfb-run ./run-tests` (unittest discover in `qubesadmin/tests`), or `PYTHONPATH=test-packages python3 -m unittest -v qubesadmin.tests.tools.<module>`; `make -C doc man` for option changes | [repos/qubes-core-admin-client.md](../repos/qubes-core-admin-client.md) |
| qubes-core-libvirt | the RPM build runs libvirt's `%meson_test`; locally `git am` the queue on tag `v<version>`, then `meson setup build && ninja -C build test` | [repos/qubes-core-libvirt.md](../repos/qubes-core-libvirt.md) |

## 1. What holds across the family

| | core-admin | client | libvirt | whonix add-on | kicksecure add-on |
|---|---|---|---|---|---|
| Human commits since Dec 2024 | 500 | 238 | 14 | 26 | 10 |
| Subject median / p90 (chars) | 43 / 60 | 39 / 58 | 27 / 44 | 35 / 63 | 24 / 64 |
| Subjects with a `component:` prefix | 31% | 30% | 6 of 14 | 2 of 26 | 2 of 10 |
| Commits with a body | 58% | 56% | 5 of 14 | 10 of 26 | 4 of 10 |
| Single-commit merged PRs | 73% of 229 | 73% of 115 | 2 of 3 | 19 of 28 | 3 of 3 |
| Merged human PRs: visible words median / p90 | 37 / 118 | 20 / 81 | 6 / 36 | 12 / 80 | 30 / 56 |
| Same, contributors who aren't maintainers | 61 (14 PRs) | 37 (21) | 3 (13) | 40 (14) | 47 (2) |
| Our own PRs: visible words median | 504 (27 PRs) | 541 (9) | none | 463 (1) | none |

- One merger. Marek Marczykowski-Górecki merges every PR with `Merge remote-tracking branch 'origin/pr/N'` (229 of 229 PR merges in core-admin, 115 of 115 in the client, all in the others). Every commit lands in history as written and the PR title never does. He does not squash for contributors because it "would invalidate commit signature, which I'd like to preserve" ([client #499](https://github.com/QubesOS/qubes-core-admin-client/pull/499)), so contributors squash review fixes themselves ([core-admin #790](https://github.com/QubesOS/qubes-core-admin/pull/790)).
- Versions and changelogs belong to Marek. He made 72 of the 73 `version ...` commits across the five repositories since Dec 2024; specs use `Version: @VERSION@` and `%changelog` `@CHANGELOG@`, and the client's `debian/changelog` changes only in his version commits. PRs never touch them.
- PRs target `main` (4.4 development). Marek cherry-picks to `release4.3` with `-x` (137 cherry-pick lines in core-admin since June 2025). Contributors say whether 4.3 is affected ("Still affects 4.3.", [client #490](https://github.com/QubesOS/qubes-core-admin-client/pull/490)).
- Commit subjects are imperative with no final period (3 of 788). The default is a capitalized sentence; a prefix is used mainly for `tests:` (80 of 500 in core-admin) and for a few areas (`storage/reflink:`, `q-dev:`, `qvm-template:`, `ci:`). After a prefix the word is lowercase (97% core-admin, 94% client).
- Bodies are short: median 3 lines, p90 7-9, wrapped at 72. Issue lines go last. The lead maintainer writes `Fixes QubesOS/qubes-issues#N` or a bare `QubesOS/qubes-issues#N` line; Ben Grande writes `For: <url>` (116 lines in core-admin and client) and `Fixes: <url>`; Whonix's Aaron Rainbolt writes `Fixes: <url>`.
- Only one form is machine-read as a fix: the builder's issue notifier matches `fixes` or `closes` followed by a space and `QubesOS/qubes-issues#N` or a GitHub URL, and then labels the issue as the package moves through testing and stable (QubesOS/qubes-builderv2-github 4d5630ed, `githubbuilder/notify_issues.py:45-50`, used at 442-506). `Fixes:` with a colon only counts as a mention.
- Changes are small: the median human commit touches 1 file and 5 (core-admin) or 9 (client) non-test lines; p75 24 and 23, p90 83 and 64.
- PR descriptions are plain prose: headings in 2% of human PRs (core-admin, client), bullets in 8-14%, no `<details>` folds and no images in any human PR. Companion PRs in other repositories are linked in 38% (core-admin) and 58% (client) of PRs, with `Requires:`, `For:` or `related:` lines.
- CI on GitLab from QubesOS/qubes-continuous-integration templates; qubesos-bot posts an "OpenQA test summary" on PRs (65 core-admin, 61 client, 16 libvirt PRs in the data); maintainers start extra runs with `openQArun ...` comments and retry pipelines with `PipelineRetry`.
- Python files carry the "The Qubes OS Project" license header (LGPL-2.1+ in core-admin and client, GPL-2.0+ in the add-ons); reST docstrings; untrusted values named `untrusted_*`; errors raised as the project's own exception hierarchy (`qubes.exc`, `qubesadmin.exc`).
- Reviewers repeatedly ask for: a test that shows the bug, the design that fits the whole system rather than the issue, the file's existing style, squashed history without merge commits, upgrade compatibility, and documentation for new options or interactions (per-repo guides, section 7).

## 2. Where the repositories differ

| | core-admin | client | libvirt | add-ons |
|---|---|---|---|---|
| CI checks | pylint, pytest under coverage, mypy, black `-l80` on `qubes/` | pylint, `python3 -m build`, unittest under coverage | RPM build (runs libvirt's `meson test`), openQA | pylint only |
| Formatter | black on the whole tree | none in CI; half converted, black only in separate commits | upstream libvirt style inside patches | black, not enforced |
| Templates | `r4.3/` | `devel/` | `devel/` | `r4.2/` and `r4.3/` |
| Tests | `qubes/tests/`, `test_NNN_` names enforced by pylint | `qubesadmin/tests/`, `expected_calls` mock | libvirt's own suite in `%check` | none; dom0 manual test |
| Packaging | dom0 RPM; `Makefile` lists Admin API methods | RPM, Debian, Arch; manpages checked at build | patch files + `PatchNNNN:` lines | RPM; `Requires:` on core-admin |
| Typing | optional, mypy-checked | wanted (ruff `ANN` config), not CI-checked | n/a | rare |
| Upstream | n/a | n/a | patches must go upstream; libvirt refuses AI-generated patches | Whonix maintainers co-review |

## 3. Counterexamples worth remembering

- Our PRs here are 14 to 27 times longer than the human median, with headings in 33-100% of them and folds in 78-100%. Ben's request on [core-admin #1006](https://github.com/QubesOS/qubes-core-admin/pull/1006), "write the PR description and commit messages instead of making AI do it", is the direct feedback.
- marmarek on our [core-admin #999](https://github.com/QubesOS/qubes-core-admin/pull/999): three passes over the rules and "excessive micro-optimization".
- AI-assisted PRs closed for contradicting a deliberate design ([core-admin #985](https://github.com/QubesOS/qubes-core-admin/pull/985)), for a wrong premise ([client #418](https://github.com/QubesOS/qubes-core-admin-client/pull/418)), or superseded by the maintainer's own smaller fix ([core-admin #913](https://github.com/QubesOS/qubes-core-admin/pull/913), [#917](https://github.com/QubesOS/qubes-core-admin/pull/917)).
