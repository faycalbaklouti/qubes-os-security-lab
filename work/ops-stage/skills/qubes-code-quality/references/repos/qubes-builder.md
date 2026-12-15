# qubes-builder

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Make, Shell |
| Test | retired: the legacy builder is no longer used |
| Lint | none in CI |
| Reuse | n/a (send changes to qubes-builderv2) |
| Fixtures | n/a |

Read at `571f0cd` (main, 2024-11-16). Commits: none since 2024-12-14, so the last 150 (2020-12 to 2024-11) are used. PRs: 200 most recently updated (2016-11 to 2023-12), 173 merged by maintainers and regular contributors; the last merge was on 2024-07-20.

## 1. What it is

The legacy Qubes builder (builder v1): a Make-based system (`Makefile`, `Makefile.generic`, `scripts/`, `example-configs/*.conf`, `doc/`) that fetched component sources, verified signed tags (`scripts/verify-git-tag`) and built packages, templates and ISOs through builder plugins (builder-rpm, builder-debian, builder-archlinux) up to Qubes R4.1. qubes-builderv2 replaced it. On 2026-06-09 marmarek closed the remaining open PRs with "Legacy builder not relevant anymore" (https://github.com/QubesOS/qubes-builder/pull/189, #210) and "Legacy builder is obsolete" (#206).

## 2. Code style

For reading or for an exceptional maintainer-requested fix only:
- Make targets per component and distribution (`get-sources`, `qubes`, `qubes-vm`, `template`, `template-in-dispvm`, `sign-all`, `qubes-os-iso`, `Makefile:229-455`); configuration in `builder.conf` variables documented in `doc/Configuration.md`.
- Shell scripts start `#!/bin/bash --` with a usage comment (`scripts/verify-git-tag:1-5`). Make recipes need tabs ("make will be unhappy about indentation with spaces", marmarek on #210).
- Behaviour changes must be named in the commit message: marmarek on #201, a `-E` switch was "change in behavior that is not mentioned in the commit message, and not really welcome one".

## 3. Tests and CI

`.gitlab-ci.yml` still includes the r4.1 templates: a sample component build (`tests:dom0-fc32:no-upstream-tarball`) and negative tests that unsigned or wrongly signed sources are refused (`tests:sources-unsigned`, `tests:sources-unknown-key`). Template-in-disposable builds are tested by following `doc/TemplateDispVMBuild.md` ("Please test it first", #200).

## 4. Packaging

None. Users cloned it and copied an `example-configs/*.conf` file to `builder.conf`; the repository holds the developers' and release signing keys (`qubes-developers-keys.asc`, `qubes-release-*-signing-key.asc`).

## 5. Commits

Last 150: subjects median 41, p90 58 characters; 39% prefixed (`example-configs:` 35, `scripts/build:`, `Makefile:`, `iso:`); 70% have a body (median 2 lines); 31% reference a qubes-issues ticket, mostly as a bare `QubesOS/qubes-issues#N` line; 99% signed. Authors: marmarek 87, Demi Marie Obenour 26, fepitre 16. 144 merges in that span, by marmarek.

## 6. PR descriptions

Merged PRs (173): median 3 visible words, p75 15, p90 35; maintainers 0, other contributors 17.5; 43% empty. https://github.com/QubesOS/qubes-builder/pull/204 (33 words) is typical of a good outside contribution: the missing dependency and why `DEPENDENCIES` didn't pick it up.

## 7. What reviewers ask for

Historical (marmarek gives 153 of 195 reviews):
- **Builder config last.** "Adding things to the qubes-builder's config is the last step (when the actual components exist), not the first." (https://github.com/QubesOS/qubes-builder/pull/178).
- **Realistic threat models.** Proposed hardening against a timing attack was declined because the attack was, in marmarek's words, "a very strong assumption, false in practice" (https://github.com/QubesOS/qubes-builder/pull/199).
- **Test before review.** #200 (template build in a disposable).
- **Use existing mechanisms.** `check-release-status` already detects built packages (#98).

## 8. Avoid

- Any new PR here. Put build-system changes in qubes-builderv2 and template-script changes in the builder-* repositories' `template_*` directories.

## 9. Sources

- Code at `571f0cd`: `README.md`, `.gitlab-ci.yml`, `Makefile`, `scripts/verify-git-tag`, `doc/`.
- Threads: https://github.com/QubesOS/qubes-builder/pull/N for N = 98, 178, 189, 199, 200, 201, 204, 206, 210.
