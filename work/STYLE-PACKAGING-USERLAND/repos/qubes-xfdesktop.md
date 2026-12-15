# qubes-xfdesktop

Shared userland packaging rules live in [`../FAMILY.md`](../FAMILY.md). This guide records `qubes-xfdesktop`-specific facts and exceptions.

## 1. What it is
`qubes-xfdesktop` packages upstream Xfce `xfdesktop` (`4.18.1`) for Qubes OS dom0 (`host-fc41`) and Fedora VMs. It is a thin Fedora SRPM import with zero downstream source patches.

## 2. Code style
- **No linter configs or lint CI:** Packaging-only repository (`.spec.in`, `.qubesbuilder`, legacy `Makefile`/`Makefile.builder`); `.gitlab-ci.yml` does not include `common.yml`.
- **Spec conventions:** Follows Fedora RPM spec formatting (`xfdesktop.spec.in`, 77 lines). Uses HTTPS upstream URLs (`URL:` and `Source0:` updated in `ee09eac`; legacy `Makefile:15` still lists `http://` while `.qubesbuilder:16` uses `https://`).
- **Untrusted inputs:** `.qubesbuilder:15-17` verifies the tarball with `sha512: xfdesktop-@VERSION@.tar.bz2.sha512`.

## 3. Tests and CI
- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.2/` and `/r4.3/` `gitlab-{base,host,vm}.yml` (build, install, and `reprotest`).
- **Build-time checks:** No `%check` section; `%install` validates the settings `.desktop` entry with `desktop-file-validate` (`xfdesktop.spec.in:61-62`).
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c xfdesktop -d host-fc41 package fetch prep build
  ./qb -c xfdesktop -d vm-fc44 package fetch prep build
  ```

## 4. Packaging
- **Targets (`.qubesbuilder`):** `host-fc41` and `vm` RPM builds (`xfdesktop.spec`), with `vm-fc37` and `vm-fc38` explicitly disabled (`build: []`). No Debian or Arch packaging.
- **RPM (`xfdesktop.spec.in`):** `Version: @VERSION@`, `Release: @REL@%{?dist}`, `%setup -q` (line 41; switch to `%autosetup -p1` if adding patches), inline `sed -i` in `%prep` for the Fedora default wallpaper path (lines 45-49; line 44 notes switching to `--with-default-backdrop-filename` at `>= 4.18.2`), `%configure` / `%make_build` / `%make_install`, and `@CHANGELOG@` (line 77).
- **Versions and changelogs:** `version` (`4.18.1`) and `rel` (`7`) are maintainer-managed; PRs must not bump `rel`.

## 5. Commits
- **Since 2024-12-14 (`--no-merges`):** 0 commits.
- **All-time (`--no-merges`):** 3 commits on 2024-09-02, 100% Marek Marczykowski-Górecki (`Import xfdesktop-4.18.1-7.src`, `Update URLs to HTTPS`, `Add qubes-builder integration and CI`). Median subject **29 chars**, p90 **34.6 chars**; 0 prefixes, 0 bodies.

## 6. PR descriptions
- **Dataset (`prs/qubes-xfdesktop.jsonl`):** 0 PRs on GitHub (all 3 commits were pushed directly to `main`). Follow the concise packaging PR norms in [`../FAMILY.md`](../FAMILY.md).

## 7. What reviewers ask for
- No PR review threads exist in `prs/qubes-xfdesktop.jsonl`. Follow [`../FAMILY.md`](../FAMILY.md).

## 8. Avoid
- Using plain `http://` source URLs in `.qubesbuilder` or `xfdesktop.spec.in`.
- Enabling `vm-fc37`/`vm-fc38` in `.qubesbuilder` or bumping `rel` in a PR.

## 9. Sources
- Commit read: `4f22c589b49c` (`main`, 2024-09-02).
- Data files: `data/git_stats.json`, `data/repo_packaging_matrix.json`, `data/pr_stats.json` (from `prs/qubes-xfdesktop.jsonl`, 0 PRs).
- Repository: https://github.com/QubesOS/qubes-xfdesktop
