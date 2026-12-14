# qubes-qubes-release

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | Ruby |
| Test | `./qb -c qubes-release -d host-fc41 package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Host RPM repository defining Qubes OS dom0 release identity, repository files (`qubes-dom0.repo.in`, `fedora*.repo.in`, `qubes-templates.repo`), RPM GPG signing keys (`RPM-GPG-KEY-*`), DNF protected packages (`protected-packages.conf`), `sysusers-qubes.conf`, installer package groups (`comps/*.xml`), and ISO kickstarts (`conf/*.ks`). The `main` branch tracks `devel` (`4.4`), while `release4.3` tracks Qubes OS 4.3.

## 2. Code style

- **RPM spec (`qubes-release.spec.in`, 157 lines):** Uses tabs between tag and value (`lines 6-28`) and `%define` constants at top (`dist_version devel`, `full_version @VERSION@.1`, `fedora_base_version 41`, `lines 1-4`). Templates `*.repo.in` via `sed` (`lines 82-84`) substituting `%%DIST%%` and `%%FCREL%%`.
- **Key rotation in `%posttrans` (`qubes-release.spec.in:105-123`):** Schedules `rpm -e $remove_keys; rpm --import $import_keys` via `systemd-run --on-active=5min` so it runs outside the active RPM transaction lock.
- **Repo files (`qubes-dom0.repo.in`):** Keep `metalink = ...` enabled, `gpgcheck = 1`, `skip_if_unavailable=False`, and both clearnet and `.onion` `baseurl` lines commented as templates (`lines 3-10`).
- **Comps & kickstarts (`comps/*.xml`, `conf/*.ks`):** 2-space XML indentation (`comps/comps-host.xml:1-30`). Kickstarts use placeholders rendered by `qubes-builder` (`30542cb`) and list weak-dependency exclusions as `-pkg` (`conf/qubes-kickstart.cfg:28-35`).

## 3. Tests and CI

No unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.3/gitlab-base.yml` and `r4.3/gitlab-host.yml` (build, install, `allow_failure: true` repro).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c qubes-release -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `qubes-release.spec` (`BuildArch: noarch`, `spec.in:28`) for `host/rpm`.
- `version` (`4.4`) and `rel` (`0.1`) expand `@VERSION@` and `@REL@%{?dist}` (`spec.in:8-9`); `%changelog` uses `@CHANGELOG@` (`spec.in:157`).
- **Version bumps:** Maintainers (`marmarek`, 10/10 recent bumps) bump `version` and `rel` in `version X.Y-R` commits.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (36 human commits: 31 `Marek Marczykowski-Górecki`, 3 `Frédéric Pierret (fepitre)`, 1 `3np`, 1 `Corey Ford`; 0 excluded):
- **Subject length:** median 22 chars (35 excluding 17 version bumps), p90 45, max 55, 0 over 60, 0 trailing periods.
- **Prefixes:** 3/36 (8.3%) prefixed (`comps:`), lowercase after colon. Non-bump unprefixed subjects use imperative sentence case (`Add devel repo signing key`, `Include Fedora 44 template in the ISO`).
- **Bodies & trailers:** 14/36 (38.9%) have a body (median 1 line); 10 bare `QubesOS/qubes-issues#N`, 1 `Fixes QubesOS/qubes-issues#N`. Median 1 file changed; 0 fixups, 0 reverts.

## 6. PR descriptions

From all 38 PRs (31 merged human, 4 closed-unmerged human, 1 open human; 2 excluded: 1 `faycalbaklouti`, 1 `hippalectryon-0`):
- **Length:** Median 3 visible words, p75 9, max 53; 11/31 (35.5%) empty. 0 headings, 0 folds.
- **Real merged examples:**
  - [#34](https://github.com/QubesOS/qubes-qubes-release/pull/34) (`marmarek`, 23w): "The generated rescue initramfs is not referenced by any boot entry, and it uses over 200M of /boot space"
  - [#31](https://github.com/QubesOS/qubes-qubes-release/pull/31) (`3nprob`, 22w): explains excluding `wl-clipboard` in `qubes-kickstart.cfg` to keep X11 tooling.
  - [#29](https://github.com/QubesOS/qubes-qubes-release/pull/29) (`coyotebush`, 5w): "Fixes https://github.com/QubesOS/qubes-issues/issues/9780 (Presumably - untested.)"
- **Closed-unmerged patterns:** Moved to `qubes-meta-packages` ([#33](https://github.com/QubesOS/qubes-qubes-release/pull/33)), superseded release prep ([#14](https://github.com/QubesOS/qubes-qubes-release/pull/14)), or templating release notes without updating content ([#26](https://github.com/QubesOS/qubes-qubes-release/pull/26)).

## 7. What reviewers ask for

- **Preserve repo IDs and `.repo` filenames for compatibility:** "name of the repository need to stay old, too many places have references to it" ([#20](https://github.com/QubesOS/qubes-qubes-release/pull/20))
- **Guard installer ISO size:** "Installer ISO is already huge, I don't like adding packages that aren't necessary" ([#30](https://github.com/QubesOS/qubes-qubes-release/pull/30))
- **Verify against actual weekly ISO package lists:** `marmarek` checked build logs before accepting kickstart exclusions ([#31](https://github.com/QubesOS/qubes-qubes-release/pull/31)).
- **Keep `%files` synced when adding files:** "And here you need to add it to the `%files` section..." ([#25](https://github.com/QubesOS/qubes-qubes-release/pull/25))
- **No cosmetic version templating on stale release notes:** "it makes things worse, as it will make it appear to be up to date" ([#26](https://github.com/QubesOS/qubes-qubes-release/pull/26)).

## 8. Avoid

- Calling `rpm --import` or `rpm -e` synchronously inside `%post`/`%posttrans` (use `systemd-run` per `qubes-release.spec.in:123` to avoid RPM DB lock deadlocks).
- Changing `gpgcheck = 1` or `skip_if_unavailable=False` in `qubes-dom0.repo.in`, or removing `qubes-core-dom0` from `protected-packages.conf`.
- Mixing `devel` (`main`) keys/versions with `release4.3` branch definitions.

## 9. Sources

- Commit read: `f5da609b469d` (`main`, 2026-09-20)
- PR dataset:  (38 PRs; 31 merged human, 4 closed-unmerged human; 2 excluded)
- Upstream repo: https://github.com/QubesOS/qubes-qubes-release
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-{base,host}.yml`)
