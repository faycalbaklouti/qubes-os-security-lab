# qubes-linux-scrypt

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c linux-scrypt -d host-fc41 -d vm-fc44 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-linux-scrypt`-specific facts and exceptions.

## 1. What it is

`qubes-linux-scrypt` packages the Tarsnap `scrypt` password-based encryption utility (`1.3.3`) as an RPM for Qubes OS dom0 and Fedora VMs. It is a minimal spec-only wrapper with zero downstream patches.

## 2. Code style

- **No linter configs or lint CI:** Packaging-only repository (`scrypt.spec.in`, `.qubesbuilder`, legacy `Makefile`/`Makefile.builder`); `.gitlab-ci.yml` does not include `common.yml`.
- **Untrusted inputs:** `.qubesbuilder:11-13` verifies the upstream tarball with `sha256: scrypt-@VERSION@.tgz.sha256`. Legacy `Makefile:34-51` verifies Tarsnap's signed checksum list (`scrypt-sigs-$(VERSION).asc`) via `gpgv --keyring` against checked-in `tarsnap-signing-key-{2015,2017,2020,2023,2025}.asc` (`Makefile:40`: never rely on `gpg` for signature verification), then runs `sha256sum --quiet --strict -c` inside `downloads.UNTRUSTED/`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.2/` and `/r4.3/` `gitlab-{base,host,vm}.yml` (build, install, and `reprotest`).
- **Build-time tests:** None (`scrypt.spec.in` has no `%check` section).
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c linux-scrypt -d host-fc41 package fetch prep build
  ./qb -c linux-scrypt -d vm-fc44 package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` and `vm` RPM builds (`scrypt.spec`). No Debian or Arch packaging.
- **RPM (`scrypt.spec.in`, 42 lines):** Tab-aligned header tags, `Version: @VERSION@`, `Release: @REL@%{?dist}`, `%setup -q` (line 25), `%configure` / `make %{?_smp_mflags}` / `%make_install`, explicit `/usr/bin/scrypt` and `/usr/share/man/man1/scrypt.1.gz`, and `@CHANGELOG@` (line 42).
- **Signing keys:** Keep annual `tarsnap-signing-key-YYYY.asc` files up to date when bumping upstream versions (`3b69ea5` added `tarsnap-signing-key-2025.asc`). Keep filenames matching `$(wildcard *-key-*.asc)` (`Makefile:23`).
- **Versions and changelogs:** Maintainers bump `rel` in `version X.Y.Z-R` commits. PRs must not bump `rel`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 2 commits, 100% Marek Marczykowski-Górecki (`Update to 1.3.3`, `ci: drop R4.1, add R4.3`). Median subject **19 chars**, p90 **22.2 chars**; 1/2 prefixed (`ci:`); 1/2 body.
- **All-time (`--no-merges`):** 39 commits (Marek 20, fepitre 12, Demi Marie Obenour 3, others 4). Median **24 chars**, p90 **43.6 chars**; 30.8% prefixed; 38.5% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 12 merged human PRs (fepitre 6, marmarek 3, jpouellet 1, DemiMarie 1, deeplow 1), 0 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** Median **4.0 visible words**, p75 **6.8 words** (min 0, max 91). 3/12 empty, 2/12 link an issue/PR, 0 folds/headings. External PRs explain verification rationale (for example key verification in `#1` and TLS/proxy rationale in `#6`).
- **Real examples:**
  - [#12](https://github.com/QubesOS/qubes-linux-scrypt/pull/12) (6 words): "And also include 2025 signing key."
  - [#6](https://github.com/QubesOS/qubes-linux-scrypt/pull/6) (27 words): "curl has a better security track record than wget"
  - [#1](https://github.com/QubesOS/qubes-linux-scrypt/pull/1) (91 words): "All the patches we were using locally made it into this release, so we can drop them now."

## 7. What reviewers ask for

- **Keyring filename globs and source verification:** On [#1](https://github.com/QubesOS/qubes-linux-scrypt/pull/1), marmarek caught a broken CI build caused by renamed key files ("key importing is wrong, since you've renamed key files") and pointed to the exact Makefile glob.
- **PGP-signed commits:** [#1](https://github.com/QubesOS/qubes-linux-scrypt/pull/1) also required a valid OpenPGP key uploaded to keyservers before `check-git-signature` passed. (Remaining 3 comments on `#5`/`#8` are `PipelineRetry`/`PipelineRefresh` triggers.)

## 8. Avoid

- Renaming `tarsnap-signing-key-*.asc` files without matching `Makefile:23`'s wildcard, or verifying upstream signatures with `gpg` instead of `gpgv` (`Makefile:40`).
- Dropping older signing keys or omitting a new year's signing key during an upstream version bump.
- Bumping `rel` in a PR.

## 9. Sources

- Commit read: `b7f2734acc08` (`main`, 2026-01-11).
- Repository and PRs: https://github.com/QubesOS/qubes-linux-scrypt, [#1](https://github.com/QubesOS/qubes-linux-scrypt/pull/1), [#6](https://github.com/QubesOS/qubes-linux-scrypt/pull/6), [#12](https://github.com/QubesOS/qubes-linux-scrypt/pull/12)
