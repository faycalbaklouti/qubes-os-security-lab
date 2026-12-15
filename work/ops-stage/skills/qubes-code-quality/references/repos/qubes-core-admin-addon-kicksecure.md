# qubes-core-admin-addon-kicksecure

| | |
|---|---|
| Family | `core-admin` ([family guide](../families/core-admin.md)) |
| Languages | Python |
| Test | none; install the RPM in dom0, restart qubesd, create or retemplate a qube and check its tags |
| Lint | `PYTHONPATH=test-packages python3 -m pylint qubeskicksecure` |
| Reuse | `vm.features.check_with_template()` and the handler patterns of qubes-core-admin-addon-whonix |
| Fixtures | `test-packages/qubes/` stubs (pylint only) |

Read at `main` a889f1999fff (18 Aug 2026). A young, small repository: 11 commits in all (10 since 2024-12-14; Marek 6, Aaron Rainbolt 3, Ben Grande 1) and 3 PRs, all merged and human-written. It is a sibling of the Whonix add-on and shares its structure, tooling and review; read `qubes-core-admin-addon-whonix.md` for the shared parts. This file has only what differs or what this repository shows on its own.

## 1. What it is

A qubesd extension (`qubes.ext` entry point `qubeskicksecure:QubesKicksecureExtension`) that records when a template advertises itself as Kicksecure (feature `kicksecure`) and tags qubes based on Kicksecure with `sdwdate-gui-client`. It skips qubes that carry `whonix-gw` or `whonix-ws`, which the Whonix add-on handles, and its spec has `Requires: qubes-core-admin-addon-whonix`, so the two always run together in qubesd. One module, `qubeskicksecure/__init__.py`; RPM only.

## 2. Code style

- As in the Whonix add-on: black (95bb1ba "Blacken the source"), pylint with an identical `.pylintrc` (`max-line-length=80`), `@qubes.ext.handler` methods for `domain-add`, `domain-load`, `features-request` and `property-set:template`/`property-reset:active_template`, `isinstance(vm, qubes.vm.LocalVM)` guards, and `vm.features.check_with_template(...)` lookups.
- Reuse the sibling's approach instead of a local variant: Aaron's fix replaced a one-level template lookup: "Use the standard `vm.features.check_with_template()` call to search for the feature recursively, like qubes-core-admin-addon-whonix does." ([#1](https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/1)).
- `features-request`: a TemplateVM may set `kicksecure` to `True` and may not clear it (same comment and rule as the Whonix add-on).
- `apply_tags()` returns early for Whonix qubes so the add-ons don't undo each other's tags.
- GPL-2.0-or-later header; `License: GPLv2+`.

## 3. Tests and CI

- CI: `checks:pylint` with `PYTHONPATH=test-packages python3 -m pylint qubeskicksecure`, plus `r4.2/` and `r4.3/` build jobs. No unit tests.
- `test-packages/qubes/` stubs core-admin classes for pylint; Marek added a `LocalVM` stub so PR #2 would pass (7a62789 "tests: add stub of LocalVM class to make pylint happy").
- Test in dom0 the way the Whonix add-on does: install the RPM, restart qubesd, create or retemplate a qube (including named disposables, the case #1 fixed) and check its tags.

## 4. Packaging

- `rpm_spec/qubes-core-admin-addon-kicksecure.spec.in`: `Version: @VERSION@` from `version` (4.3.2, behind the Whonix add-on's 4.4.0), `Requires: qubes-core-admin-addon-whonix`, `%changelog` `@CHANGELOG@`.
- Marek added the changelog placeholder because "RPM takes source date from here, to build reproducible package" (7944ece). Only Marek bumps `version` (2 commits).

## 5. Commits

- 10 commits since 2024-12-14: 2 `version` bumps; the other 8 are capitalized imperatives ("Dig through multiple layers of templates during retroactive tagging") except Marek's housekeeping `tests:` and `rpm:` commits.
- Aaron's commit bodies describe the failing case, why it fails, and the fix, then `Fixes: https://github.com/QubesOS/qubes-issues/issues/N` (bf0500d, b69a94d). As elsewhere, only `Fixes QubesOS/qubes-issues#N` without a colon counts as a fix for the builder's notifier.
- All 3 PRs are single commits.

## 6. PR descriptions

3 merged PRs: visible words 63, 30 and 22 (median 30).
- [#1](https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/1) (ArrayBolt3, 63 words): the PR body is the commit message: case, cause, fix, `Fixes:` line.
- [#2](https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/2) (ArrayBolt3, 30 words): the behaviour change, then which half of the issue it fixes and the matching Whonix add-on PR.
- [#3](https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/3) (ben-grande, 22 words): one sentence, then `For:` and `Requires:` links (the same change as Whonix #31).

For our PRs: typical size about 40 visible words, long past 80 (a reference, not a gate); link the paired Whonix add-on PR when there is one.

## 7. What reviewers ask for

Only PR #2 had review discussion. marmarek worked through tag semantics with the author: whether a tag should be removed when the template changes, whether users may add these tags by hand, and how to keep the two add-ons consistent, "so the extensions don't fight each other". He pointed to the event API for the remaining case: "take a look at the `oldvalue` event argument", noting it is optional. A change here must say how it interacts with the Whonix add-on and with tags a user set manually.

## 8. Avoid

- A Kicksecure-only fix for logic the Whonix add-on shares; change both, in paired PRs that link each other.
- Assuming `oldvalue` is always passed to `property-set:template` handlers.
- Letting a qube clear `kicksecure`, or acting on Whonix or remote qubes.
- Editing `version` or the changelog placeholder.

## 9. Sources

- Code: QubesOS/qubes-core-admin-addon-kicksecure `main` a889f1999fff (`qubeskicksecure/__init__.py`, spec, `.gitlab-ci.yml`, `.pylintrc`, `test-packages/`); full history (`git log --no-merges`, 11 commits).
- Threads quoted: #1, #2, #3 (all `https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/N`).
