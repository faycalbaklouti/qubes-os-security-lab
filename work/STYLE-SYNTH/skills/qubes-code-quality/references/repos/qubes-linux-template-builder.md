# qubes-linux-template-builder

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Shell |
| Test | retired: no current release uses it |
| Lint | none in CI |
| Reuse | n/a (template work goes to qubes-builderv2 and the builder-* template content) |
| Fixtures | n/a |

Read at `44e9d8f` (main, 2023-07-01). Commits: none since 2024-12-14, so the last 150 (2014-12 to 2023-07) are used. PRs: 27 (2016-06 to 2023-04), 21 merged.

## 1. What it is

The template builder of the legacy builder v1: shell scripts that prepare a root image, run the distribution plugin's stage scripts, "qubeize" it and package it as a template RPM (`prepare_image`, `qubeize_image`, `build_template_rpm`, `functions.sh`, `templates.spec`). builderv2 carries its successor in its own template plugin (`qubesbuilder/plugins/template/scripts/{functions.sh,prepare-image,qubeize-image,build-template-rpm}` in qubes-builderv2), so changes to template building go there or to the distribution's `template_*` directory (see [the template-content notes](../families/build-ci.md#template-content)).

## 2. Code style

For reading only. Bash scripts with a shared `functions.sh` (helpers such as `chroot_cmd` and `templateFile`, now continued in builderv2's copy), a `tests/` directory with `assert.sh`-based checks (`tests/assert/`), shellcheck helpers (`tests/shellcheck`) and flavor tests (`tests/template-flavors`). Reviewers asked for quoted arguments and shellcheck-clean scripts ("please run shellcheck on the script and fix issues", https://github.com/QubesOS/qubes-linux-template-builder/pull/15).

## 3. Tests and CI

`.gitlab-ci.yml` includes `r4.1/gitlab-linux-template-builder.yml` from qubes-continuous-integration. No current release uses this repository.

## 4. Packaging

Was packaged through `templates.spec` with a `version` file (4.0.6); the last `version` commit by marmarek is from 2020-09.

## 5. Commits

Last 150: subjects median 43, p90 67 characters; 24% prefixed (`rpm:`, `debian:`, `functions.sh:`); 42% with a body; 11% reference a qubes-issues ticket (5% with `Fixes`); 58% signed. Authors: marmarek 82, Jason Mehring 30, fepitre 19.

## 6. PR descriptions

Merged PRs (21): median 4 visible words, p75 13, p90 21; 43% empty. https://github.com/QubesOS/qubes-linux-template-builder/pull/26 (32 words) is a good example: the new variable, who may use it, the fallback, the issue line.

## 7. What reviewers ask for

Historical: fix bugs where they are (#6, the cause was in template-whonix, not here); no side effects on package upgrades (#1, re-creating `private.img` would also happen on upgrade); quote arguments and allow-list properties set from build config (#15).

## 8. Avoid

- Any new PR here. Template build changes belong in qubes-builderv2 (`qubesbuilder/plugins/template/`) or a distribution's `template_*` directory.

## 9. Sources

- Code at `44e9d8f`: `README`, `.gitlab-ci.yml`, `templates.spec`, `version`, `tests/`; qubes-builderv2 `qubesbuilder/plugins/template/scripts/`.
- Threads: https://github.com/QubesOS/qubes-linux-template-builder/pull/1, /6, /15, /26.
