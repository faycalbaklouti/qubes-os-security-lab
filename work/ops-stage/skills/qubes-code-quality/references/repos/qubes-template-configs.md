# qubes-template-configs

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | retired (builder v1) |
| Lint | none in CI |
| Reuse | n/a |
| Fixtures | n/a |

Read at `d7a850a` (main, 2024-01-31). Commits: none since 2024-12-14; the whole history is 40 commits (2015-05 to 2024-01). PRs: 11 (2018-07 to 2022-01), all by maintainers, all merged.

## 1. What it is

Builder v1 configuration files for building template packages, by release (`R2/` to `R4.1/`) and by publisher (`templates-itl/`, `templates-community/`): generic configs (`whonix.conf`, `debian.conf`) and pinned configs that record the exact source revisions of a released template package (`README.md`). Since R4.2 the equivalent builderv2 configs live in qubes-release-configs (`R4.2/`, `R4.3/`, `Rdevel/` `*-templates-itl.yml`, `*-templates-community.yml`).

## 2. Code style

Make-syntax `builder.conf` fragments: `GIT_PREFIX`, `DISTS_VM`, `COMPONENTS`, `BUILDER_PLUGINS +=`, per-component `BRANCH_<component>`, and a trailing block of exact tags or commit ids pasted from `make build-id` (`R2/templates-community/whonix-gw-experimental-3.0.2-201505180340.conf`). Some configs import and trust extra signing keys for unattended builds; the README warns about it.

## 3. Tests and CI

None. A config was tested by building the template with it (`make qubes-vm`, or `make template-in-dispvm` per the README).

## 4. Packaging

None.

## 5. Commits

40 commits in total: subjects median 30, p90 47 characters; 30% prefixed with a release or distribution (`R4.1:`, `R4.0:`, `kali:`); 38% with a body; 18% reference a qubes-issues ticket; 75% signed. Authors: marmarek 27, fepitre 7, Patrick Schleizer 6.

## 6. PR descriptions

11 PRs: median 1 visible word, p90 15; 45% empty and 45% reference an issue. https://github.com/QubesOS/qubes-template-configs/pull/2 (15 words) states why a testing repository is needed and until which update.

## 7. What reviewers ask for

Little review happened: Whonix's maintainer updated Whonix configs and marmarek checked them against other releases (#8, "I'll adjust it in R4.1 config too"; #3, still in testing for R3.2).

## 8. Avoid

- Any new PR here; template build configs for current releases are in qubes-release-configs, and changing them is the maintainers' release work.

## 9. Sources

- Code at `d7a850a`: `README.md`, `R2/templates-community/*.conf`, `R4.1/`.
- Threads: https://github.com/QubesOS/qubes-template-configs/pull/2, /3, /8.
