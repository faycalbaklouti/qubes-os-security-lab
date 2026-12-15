# qubes-core-admin-addon-whonix

| | |
|---|---|
| Family | `core-admin` ([family guide](../families/core-admin.md)) |
| Languages | Python |
| Test | none; install the RPM in dom0, restart qubesd, create or retemplate a qube and check its tags and properties |
| Lint | `PYTHONPATH=test-packages python3 -m pylint qubeswhonix` |
| Reuse | the existing `features-request` handlers (templates may set flags, never clear them) and `vm.features.check_with_template()` |
| Fixtures | `test-packages/qubes/` stubs (pylint only); add a stub when using another core-admin class |

Read at `main` cc2b3689c8e0 (16 Oct 2026). 26 commits by people since 2024-12-14 (Marek 15, 9 of them version bumps; Aaron Rainbolt 8; Ben Grande 3). 32 PRs in the data (2018-2026, 28 merged, all human; one open PR is ours). Merger: marmarek; reviewers ben-grande and, earlier, DemiMarie. Aaron Rainbolt (ArrayBolt3, Whonix developer) writes most feature changes. The Kicksecure add-on shares this structure: see `qubes-core-admin-addon-kicksecure.md`.

## 1. What it is

A qubesd extension (`qubes.ext` entry point `qubeswhonix:QubesWhonixExtension`, `setup.py`) that recognises Whonix templates and qubes and gives them Whonix defaults: the tags `anon-gateway`, `anon-vm`, `sdwdate-gui-server`, `sdwdate-gui-client` and `whonix-updatevm`, `sys-whonix` (or the gateway named by `whonix-default-gw`) as net qube, a Whonix disposable template, and `gui-events-max-delay`. It also ships `qubes-rpc-policy/80-whonix.policy`, which lets a Whonix-Workstation open files, URLs and applications only in Whonix disposables. It runs inside qubesd in dom0, and a template advertises itself through `features-request`, so that handler is a trust boundary. One module, `qubeswhonix/__init__.py` (287 lines); RPM only.

## 2. Code style

- Same idioms as `qubes/ext/` in qubes-core-admin: one `qubes.ext.Extension` subclass with `@qubes.ext.handler(...)` methods for `domain-add` (with `system=True`), `domain-load`, `domain-feature-set:whonix-ws`/`whonix-gw`, `features-request`, and `property-set:template` plus `property-reset:active_template`.
- black-formatted since 7b59ac8 ("Black formatter", Ben Grande): double quotes, 80 columns. pylint with the repo `.pylintrc` (`max-line-length=80`, line 80; identical to the Kicksecure add-on's). Handler signatures carry `# pylint: disable=unused-argument,too-many-positional-arguments` where needed.
- Feature lookups use `vm.features.check_with_template(name, None)`, so a feature set anywhere in the template chain counts.
- Act only on local qubes: `if not isinstance(vm, qubes.vm.LocalVM): return` (b967857, "Skip RemoteVM etc, they are managed by the remote dom0.").
- Prefer the running template: `qubes.vm.qubesvm.get_active_template(vm)` and `active_template` instead of `template` (d37c4d1, deferred templates).
- Never point a property at a qube that does not exist: check `name in app.domains`, otherwise log with `vm.log.error("QubesWhonixExtension: ... '%s' does not exist", name)` and set `None` (`qubeswhonix/__init__.py:67-73` and 111; Aaron's 1ad1586). Handlers log and fall back; they don't raise.
- `features-request`: only a TemplateVM may advertise `whonix-gw` or `whonix-ws`, only to `True`, and the qube can never clear them ("do not allow to drop that info on its own", `qubeswhonix/__init__.py:259`). Any new flag follows the same rule.
- Hardcoded fallback names are marked `# HARDCODED.` (lines 61, 99).
- Type hints appear only in recent nested helpers (2 of 11 functions added since Dec 2024).
- License: GPL-2.0-or-later header (not core-admin's LGPL), `License: GPLv2+` in the spec.

Policy file (`80-whonix.policy`)
- The header asks users not to edit it but to add a lower-numbered file; columns are aligned; every allow block ends with explicit `@anyvm @anyvm deny` lines.
- Keep legacy service names until everyone has upgraded (568d9a6 "Re-add legacy sdwdate-gui sdwdate policies to allow smooth upgrades").

## 3. Tests and CI

- CI (`.gitlab-ci.yml`): `checks:pylint` runs `pip install pylint` and `PYTHONPATH=test-packages python3 -m pylint qubeswhonix`; build jobs come from the `r4.2/` and `r4.3/` templates. No black job and no unit tests.
- `test-packages/qubes/` holds minimal stubs of core-admin classes so pylint can resolve imports. Using another core-admin class means adding a stub (Kicksecure 7a62789 "tests: add stub of LocalVM class to make pylint happy").
- Behaviour is tested in dom0: build and install the RPM, restart qubesd, create or retemplate a qube and check its tags and properties. Aaron's [#20](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/20) states it in one sentence: "Tested by installing in dom0 on Qubes R4.3", then what was created and seen.
- openQA runs Whonix templates; Ben asked for `openqa-group-*` labels so PRs here get runs ([#31](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/31)), and marmarek linked an openQA test that [#30](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/30) fixes.
- Local: `PYTHONPATH=test-packages python3 -m pylint qubeswhonix`, and `black -l80 --check qubeswhonix` to keep the file formatted.

## 4. Packaging

- `rpm_spec/qubes-core-admin-addon-whonix.spec.in`: `Version: @VERSION@` from `version` (4.4.0), `%changelog` `@CHANGELOG@`. The placeholder matters because RPM takes the reproducible build date from it (Kicksecure 7944ece).
- Only Marek bumps `version` (9 commits since Dec 2024).
- The core-admin dependency is a spec line, `Requires: qubes-core-dom0 >= 4.4.1`, which Marek raises when a needed core-admin feature lands (ef687eb). A PR that needs a newer core-admin says so: `Requires: <core-admin PR url>` ([#31](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/31)).
- The policy is installed as `%config` (not `noreplace`), so updates replace it and user edits go to `.rpmsave` (e9d7644 explains why).
- `release4.3` exists (21 commits since June 2025); backports are Marek's.

## 5. Commits

- 26 commits since 2024-12-14. 9 are Marek's `version X` bumps. Of the other 17, 15 are capitalized imperative sentences without a prefix ("Fix a default_dispvm autodetect failure", "Handle only local VMs"); the two prefixed ones are `ci:`. Median subject 35 characters, p90 63.
- 10 of 26 have a body (median 5 lines). Aaron's bodies explain the user-visible failure and then the fix (1ad1586: "Make sure that the default DispVM name we're about to set actually exists before we set it.").
- Issue lines by author: Aaron `Fixes: https://github.com/QubesOS/qubes-issues/issues/N`, Ben `For:`/`Fixes:`/`Requires: <url>`, Marek a bare `QubesOS/qubes-issues#N`. Only `Fixes QubesOS/qubes-issues#N` without a colon is picked up as a fix by the builder's notifier (see the core-admin guide).
- `Co-authored-by:` only for a real co-author (c70b357, Ben with Aaron).
- 19 of 28 merged PRs are a single commit. Marek merges with a merge commit.

## 6. PR descriptions

28 merged human PRs: visible words median 12, p75 51, p90 80. Maintainers: median 5 (14 PRs). Contributors (ArrayBolt3, adrelanos): median 40, p75 62 (14 PRs). Our open [#32](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32) has 463 visible words.

Shape: prose paragraphs saying what went wrong for the user and what the change does, then the issue link (46% of PRs); a test sentence in 11%.

Examples:
- [#29](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/29) (ArrayBolt3, 78 words): the failing case, its effect, the fix, the fallback.
- [#22](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/22) (ArrayBolt3, 86 words): why the old policy could leak the user's IP address, what the new rules allow, `Implements <issue>`.
- [#20](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/20) (ArrayBolt3, 51 words): one sentence on the change, one on how it was tested, `Fixes <issue>`.

Closed without merge (3), including Marek's own [#24](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/24): "AFAIR this was discussed and rejected."

For our PRs: typical size about 50 visible words, long past 90 (a reference, not a gate).

## 7. What reviewers ask for

- Upgrades that don't break running systems: "maybe better keep the old policy too for some time" ([#21](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/21)); marmarek also asked for the release plan and whether R4.2 needs a backport tested in openQA first.
- Every path a qube can take: "I think you want to handle also domain-add event" ([#20](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/20)); features are copied to a standalone in an order that "is not deterministic" ([#23](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/23)).
- Policy rules users can live with: `@dispvm ask default_target=@dispvm` "so it's just confirmation, not needing user to select disposable template again" ([#22](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/22)).
- Agreement with the Kicksecure add-on, "so the extensions don't fight each other" ([Kicksecure #2](https://github.com/QubesOS/qubes-core-admin-addon-kicksecure/pull/2)).
- pylint clean before review ("pylint complains..", [#23](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/23)).

## 8. Avoid

- Letting a qube clear its own Whonix flag, or accepting a flag from a non-template.
- Raising from a handler, or setting `netvm`/`default_dispvm` to a qube that doesn't exist.
- Removing old policy lines or service names before every user has the new package.
- Acting on RemoteVMs, or on `template` where `active_template` is meant.
- Editing `version`, the changelog placeholder, or the `Requires:` line unasked.
- Long PR bodies (our #32: 463 words against a median of 12).

## 9. Sources

- Code: QubesOS/qubes-core-admin-addon-whonix `main` cc2b3689c8e0 (`qubeswhonix/__init__.py`, `qubes-rpc-policy/80-whonix.policy`, `rpm_spec/qubes-core-admin-addon-whonix.spec.in`, `.gitlab-ci.yml`, `.pylintrc`).
- Excluded from norms: faycalbaklouti (#32, ours). No AI disclosures by others.
- Threads quoted: #20, #21, #22, #23, #24, #29, #30, #31, #32 (all `https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/N`) and qubes-core-admin-addon-kicksecure #2.
