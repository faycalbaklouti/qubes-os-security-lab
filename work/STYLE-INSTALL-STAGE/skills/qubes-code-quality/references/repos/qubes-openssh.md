# qubes-openssh

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | Shell |
| Test | `./qb -c openssh -d host-fc37 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-openssh`-specific facts and exceptions.

## 1. What it is

`qubes-openssh` packages Fedora's `openssh` (`9.3p1-11`) and `pam_ssh_agent_auth` (`0.10.4`) for Qubes OS R4.2 dom0 (Fedora 37). It was imported in July 2024 with a single Qubes tweak lowering the `crypto-policies` version requirement for Fedora 37 compatibility (`0a813e4`) and is not wired into R4.3 CI.

## 2. Code style

- **No linter configs or lint CI:** `.gitlab-ci.yml` includes only `/r4.2/gitlab-{base,host}.yml`.
- **Patches and scripts:** All 65 patches (`openssh-*.patch`, `pam_ssh_agent_auth-*.patch`), PAM configs (`sshd.pam`, `ssh-keycat.pam`), systemd units, and shell scripts (`sshd-keygen` and `ssh-host-keys-migration.sh`, both `#!/bin/bash` with 6-7 pre-existing `shellcheck` warnings) are unmodified Fedora SRPM imports. Keep diffs minimal against Fedora's packaging.
- **Untrusted inputs:** Dual source verification in `.qubesbuilder:7-14`:
  - `openssh-@VERSION@p1.tar.gz`: detached OpenPGP `signature:` (`.asc`) verified against checked-in `gpgkey-736060BA.gpg`.
  - `pam_ssh_agent_auth-0.10.4.tar.gz`: `sha512: pam_ssh_agent_auth-0.10.4.tar.gz.sha512`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.2/gitlab-base.yml` and `/r4.2/gitlab-host.yml` only (`host-fc37` build, install, `reprotest`). Not built for R4.3 or VMs.
- **Build-time tests:** `openssh.spec.in:562-566` defines `%check` running `make tests`, disabled by default unless built with `--with check`.
- **Local build command (from `qubes-builderv2`, R4.2 config):**
  ```sh
  ./qb -c openssh -d host-fc37 package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` RPM only (`openssh.spec`). No VM, Debian, or Arch packaging.
- **Spec quirk (`openssh.spec.in`, 757 lines):** Uses `%global openssh_ver @VERSION@p1` (line 49) and `%changelog` `@CHANGELOG@` (line 757), but **hardcodes `%global openssh_rel 11` (line 50) instead of `@REL@`** even though a `rel` file (`11`) exists at repo root.
- **Hardening:** Sets `%global _hardened_build 1` and `%global pie 1` (lines 8, 20). Qubes lowered `Requires: crypto-policies >= 20220815-1` for `clients` and `server` (`openssh.spec.in:290,297`).
- **Versions and changelogs:** Maintainer-managed; PRs must not bump `rel` or `openssh_rel`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits.
- **All-time (`--no-merges`):** 3 commits (Jul 2024), 100% Marek Marczykowski-Górecki (`Import openssh-9.3p1-11.src`, `Add qubes-builder integration and CI`, `rpm: lower crypto-policies requirement`). Median subject **36 chars**, p90 **37.6 chars**; 1/3 prefixed (`rpm:`); 1/3 has a 4-line body explaining the F37 `crypto-policies` floor.

## 6. PR descriptions

- **Dataset (the PR export):** 0 PRs on GitHub (all 3 commits were pushed directly to `main`). Follow [the family guide](../families/packaging-userland.md).

## 7. What reviewers ask for

- No PR review threads exist in the PR export. Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Opening R4.3 PRs here without checking whether R4.3 dom0 uses stock Fedora `openssh` (R4.3 CI is not enabled).
- Reformatting Fedora's 65 patches or helper scripts (`sshd-keygen`, `ssh-host-keys-migration.sh`).
- Assuming `@REL@` is substituted in `openssh.spec.in` (hardcoded at line 50).

## 9. Sources

- Commit read: `0a813e44b3b6` (`main`, 2024-07-07).
- Repository: https://github.com/QubesOS/qubes-openssh
