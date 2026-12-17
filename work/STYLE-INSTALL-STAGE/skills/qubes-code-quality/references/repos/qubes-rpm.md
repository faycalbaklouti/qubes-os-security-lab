# qubes-rpm

| | |
|---|---|
| Family | `build-ci` ([family guide](../families/build-ci.md)) |
| Languages | Python |
| Test | the `smoke-test` job on the `release4.x` branches (old releases only) |
| Lint | none in CI |
| Reuse | n/a |
| Fixtures | `test.py` on the release branches |

Read at `release4.0` `9b89ed4` (default branch, 2021-05-05) and `origin/release4.1` `c449a12` (2024-01-24). Commits: none since 2024-12-14; `release4.0` has 13 commits in total and `release4.1` one. PRs: 5 (2021-03 to 2021-05), all by one maintainer: 3 merged, 2 closed.

## 1. What it is

Qubes' own builds of the `rpm` package manager, one branch per use:
- `release4.0`: the Fedora 28 `rpm-<version>` source package imported unmodified (`2383c38`), plus builder integration, `libimaevm` disabled, and hardening and CVE patches listed in `rpm.spec` (`Patch909`-`Patch919`, `rpm.spec:75-85`). It hardened the R4.0 dom0 against malicious packages.
- `release4.1`: Debian's `rpm_4.18.2+dfsg-1` packaging imported as `debian-pkg/debian` (`c449a12`, QubesOS/qubes-issues#8482) and built for bookworm and trixie (`Makefile.builder`, `DEBIAN_BUILD_DIRS.<dist>`).

## 2. Code style

- Changes to `rpm` itself are patch files named in `git format-patch` style (`0001-Verify-lengths-in-hdrblobInit.patch`) and listed in the spec in numbered blocks; the import commit stays unmodified so later diffs show only Qubes changes.
- A patch either exists upstream or is offered upstream: marmarek asked "Can you point at relevant PR upstream (or create one)?" (https://github.com/QubesOS/qubes-rpm/pull/3), and checked a backport against the upstream commit it should match (#1, "And in fact this patch does not apply.").
- Each patch needs a description that explains how it relates to the problem ("This could _really_ use some better description", #3) and justification for changed semantics (#3, on assuming no header has empty data).
- Old files are removed when replaced ("Please also remove the old file.", #3).

## 3. Tests and CI

`release4.0` CI includes the r4.0 dom0 templates and a `smoke-test` job that installs the build in an fc25 dom0 chroot, imports the Fedora and Qubes keys and runs `test.py` (`.gitlab-ci.yml`). `release4.1` includes the r4.1 Debian VM templates. marmarek's test matrix for rpm changes (#3): a package from the Fedora repository, a Qubes package built with the old rpm, one built with the new rpm, and a template package.

## 4. Packaging

The spec (`release4.0`) and `debian-pkg/debian` (`release4.1`) are the packaging. marmarek bumps the release with `version <version>-N` commits after merging (`38788e1`, `0c970ff`, `9b89ed4`); contributors don't.

## 5. Commits

All 13 `release4.0` commits are signed, with plain imperative subjects ("Verify lengths in hdrblobInit()", "Disable libimaevm") or `ci: add simple smoke test`; maintainers' `version` commits follow merged work. The single `release4.1` commit is the import, with the issue reference as its body.

## 6. PR descriptions

All 5 PRs are Demi Marie Obenour's security patches: median 12 visible words, up to 235 for the large hardening PR, which listed each behaviour change (https://github.com/QubesOS/qubes-rpm/pull/3). https://github.com/QubesOS/qubes-rpm/pull/5 (12 words) states the exploitability honestly: "These are not exploitable because of rpmcanon, but should still be fixed."

## 7. What reviewers ask for

marmarek gives 8 of 12 reviews: upstream references for each patch, clear patch descriptions, justification for semantic changes, the test matrix above, and clean replacement of old files (all on #3; #1).

## 8. Avoid

- Patches with no upstream counterpart or upstream proposal.
- Bundling behaviour changes into a security fix without listing them.
- Release bumps or changelog edits in a PR.

## 9. Sources

- Code: `rpm.spec`, `.gitlab-ci.yml` at `9b89ed4`; `Makefile.builder`, `version`, `debian-pkg/debian/` at `c449a12`.
- Threads: https://github.com/QubesOS/qubes-rpm/pull/1, /3, /5.
