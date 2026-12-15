# qubes-infrastructure

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Salt |
| Test | the README's `qubesctl` steps on a disposable test system (maintainer-run repository) |
| Lint | none in CI |
| Reuse | the existing Salt states |
| Fixtures | none |

Read at `e7ba3ca` (main, 2026-11-15). Commits: 38 since 2024-12-14 (13 of them version bumps). PRs: 37 (2017-03 to 2026-10), of which 35 merged, all but two by maintainers.

## 1. What it is

The Salt formula `build-infra` that sets up the Qubes OS build machines: per-environment `build-*` and `keys-*` qubes, a `logs` qube, builder disposables, the webhook and ssh-proxy qubes, their qrexec policies, and pillar defaults (`README.md`). It ships to dom0 as the RPM `qubes-mgmt-salt-dom0-qubes-infrastructure` and pins the builder repositories as submodules (`.gitmodules`: qubes-builder, qubes-builder-github, qubes-builderv2, qubes-infrastructure-mirrors, qubes-builderv2-github).

## 2. Code style

- States are YAML with Jinja: `{% set %}` lines at the top, then state IDs that are usually the managed path (`/usr/local/etc/qubes-rpc/qubesbuilder.TriggerBuild:` with `file.symlink`, `build-infra/build-vm.sls:1-30`). Values come from the pillar with `salt['pillar.get']('build-infra:...')` (54 uses in `build-infra/*.sls`).
- Pillar defaults live in `pillar/build-infra/*.sls` and are installed as `%config(noreplace)` (`rpm_spec/qubes-infrastructure-dom0.spec.in`). Optional features stay off unless their pillar key is set (marmarek on https://github.com/QubesOS/qubes-infrastructure/pull/29 and #30).
- `Makefile` is generated from `FORMULA` by the mgmt-salt builder plugin (`Makefile:20`); edit `FORMULA`, not the generated file.
- Security rules a change must keep: build qubes get no extra secrets or write tokens ("I don't want any more secrets available in the build vm.", https://github.com/QubesOS/qubes-infrastructure/pull/21); builder checkouts are pinned by commit id, so they need no extra tag-checking scripts (#23); the webhook qube allows GitHub's published hook addresses (commit `32be8c8`, "Based on https://api.github.com/meta").

## 3. Tests and CI

`.gitlab-ci.yml` includes the shared r4.2 and r4.3 `gitlab-base.yml` and `gitlab-host.yml`, which build the dom0 RPM and test that it installs. There is no lint job and no state test. The README's procedure is the test: `qubesctl top.enable build-infra`, `qubesctl top.enable build-infra pillar=True`, then `qubesctl --all state.highstate` on a disposable test system, never on the real build machine. Reviewers paste rendering errors when a state fails (#8).

## 4. Packaging

`rpm_spec/qubes-infrastructure-dom0.spec.in` takes `Version: @VERSION@` from the `version` file (now `4.3.2`) and `%changelog` from `@CHANGELOG@`, which the builder generates from git. marmarek bumps the version in separate `version X.Y.Z` commits (67 of 67 in history); a PR never changes `version`. New files must be added to `%files` in the spec.

## 5. Commits

| Measure | Value (38 commits; 25 excluding version bumps) |
|---|---|
| Subject length, median / p90 | 24.5 / 48 (32 / 52 without version bumps) |
| Prefix | 10.5% (`webhooks:`, `template-build:`, `ssh-proxy:`, `ci:`); mostly plain sentences ("Install rsync", "Update submodules") |
| Body present | 42%, median 1 line ("Needed to upload packages.") |
| qubes-issues reference | 18%, bare `QubesOS/qubes-issues#N` line |
| Signed | 100% |
| Size, median | 2 files, 4 lines |

Authors: marmarek 34, fepitre 4. No merge commits in this window: maintainers commit directly.

## 6. PR descriptions

Merged PRs (35): median 0 visible words, p75 6, p90 19; 60% empty. The two outside contributions are the longest (median 69): https://github.com/QubesOS/qubes-infrastructure/pull/2 (119 words) explains why templates and net qubes should come from the pillar and what that lets an operator keep unchanged. Maintainer examples: https://github.com/QubesOS/qubes-infrastructure/pull/21 (28 words, why pinning a commit beats verifying tags) and https://github.com/QubesOS/qubes-infrastructure/pull/32 (12 words, the Salt error a duplicate caused). Two PRs were closed without comment (#19, #25).

## 7. What reviewers ask for

marmarek gives 32 of 38 reviews.
- **No new secrets or write access in build qubes.** #21; and on #23, "Please drop the tag check commits." because the commit is already pinned (https://github.com/QubesOS/qubes-infrastructure/pull/23).
- **Pillar-gated options.** "This should be conditional, only if `build-infra:openqa_server` pillar is set." (https://github.com/QubesOS/qubes-infrastructure/pull/29); #30.
- **Unambiguous formats.** "IMO better use `+`, as `_` is a valid character in a host name." (https://github.com/QubesOS/qubes-infrastructure/pull/37).
- **Install what you add.** A new script should be installed into the qubes that use it, not left in dom0's formula directory (#34).
- **States that render.** Salt syntax mistakes were caught by running them (#8).

## 8. Avoid

- Version bumps or changelog edits in a PR (marmarek does those), and submodule bumps from outside contributors (maintainers do them: `1a64a2f` "Update submodules", #18).
- Hand-editing the generated `Makefile`.
- Anything that gives build qubes credentials, network paths or trust they don't have today.
- Testing states on a production build machine.

## 9. Sources

- Code at `e7ba3ca`: `README.md`, `.gitlab-ci.yml`, `.gitmodules`, `Makefile`, `version`, `rpm_spec/qubes-infrastructure-dom0.spec.in`, `build-infra/build-vm.sls`.
- Threads: https://github.com/QubesOS/qubes-infrastructure/pull/N for N = 2, 8, 19, 21, 23, 25, 29, 30, 32, 34, 37; commit `32be8c8`.
