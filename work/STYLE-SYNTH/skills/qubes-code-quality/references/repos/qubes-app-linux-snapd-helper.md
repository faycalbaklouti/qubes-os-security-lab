# qubes-app-linux-snapd-helper

| | |
|---|---|
| Family | `apps` ([family guide](../families/apps.md)) |
| Languages | Shell |
| Test | none; by hand in a Fedora and a Debian template-based qube |
| Lint | none in CI |
| Reuse | follow the existing units and scripts |
| Fixtures | none |

Read at `main` 98932848c9be (2026-11-10). A small packaging-and-glue repository: 24 commits since 2018 and 11 PRs, mostly CI and builder upkeep by fepitre. Two human fixes and an AI-assisted README make up the rest. Most rules come from the shared conventions in the family guide; this file lists the repository's own facts.

## 1. What it is

Makes snaps survive reboots in app qubes. A bind-dirs rule keeps `/var/lib/snapd` and `/snap` (`bind-dirs-snapd.conf`). At boot, `qubes-snapd-mount.service` runs `/usr/lib/qubes/qubes-snapd-mount`, which writes and enables a `.mount` and an `.automount` unit per installed snap. Both parts act only when `/usr/bin/snap` exists (`ConditionPathExists=` in the unit, and a test in the bind-dirs file). It runs as root in the template-based qube, on input from that same qube, so no cross-qube boundary is involved.

## 2. Code style

- `qubes-snapd-mount` is POSIX `sh` without `set -e`: it uses `cd /var/lib/snapd/snaps/ || exit 1` and explicit error messages to stderr (`:23-32`). Indentation is 4 spaces, and unit files are written with here-documents.
- shellcheck reports 8 info-level notes on `main` (unquoted `$unit_name`, `ls *.snap` parsing, `read` without `-r`). CI doesn't run shellcheck. Fix those only when you touch the line anyway, and quote new expansions.
- The bind-dirs snippet is bash syntax sourced by qubes-core-agent (`binds+=( ... )`), guarded by `if [ -e /usr/bin/snap ]`.
- The systemd unit orders itself `After=qubes-mount-dirs.service` and `Before=snapd.service`. Keep that ordering if you add units.

## 3. Tests and CI

- `.gitlab-ci.yml` includes only the **r4.1 and r4.2** VM templates. R4.3 builds aren't in this repo's CI yet (compare usb-proxy or split-gpg, which include r4.3). Adding r4.3 is a `ci:` commit of the kind marmarek makes himself (`ci: drop R4.1, add R4.3` elsewhere).
- No tests. Check by hand in a Fedora and a Debian template-based qube: install a snap, restart the qube, and confirm `systemctl list-units '*.automount'` and the snap still run.

## 4. Packaging

- RPM spec at the repository root, `qubes-snapd-helper.spec.in` (noarch; `%files`: the unit, the preset `70-qubes-snapd.preset`, the script, `/usr/lib/qubes-bind-dirs.d/30_snapd.conf`). Debian `qubes-snapd-helper`. No Arch packaging. The `Makefile` `install` target is the file list.
- There is a `release4.2` branch; `main` carries newer releases.
- `version` and `debian/changelog` are marmarek's (`version 1.0.4`).

## 5. Commits

- Whole history (22 non-merge commits): subject median 19, p90 41 characters; 32% prefixed (`debian:`, `travis:`, `spec:`); 23% with a body.
- Human fixes: `Fix Fedora target_dir symlink problem with respect to upstream`, `Create, enable and start .automount files`. Maintenance: `spec: add BR make`, `debian: update control`.

## 6. PR descriptions

- Merged norm PRs: 9, visible words median 4 (p75 6). The two human fixes are one sentence each: [#1](https://github.com/QubesOS/qubes-app-linux-snapd-helper/pull/1) `Fixes QubesOS/qubes-issues#4798`, and [#10](https://github.com/QubesOS/qubes-app-linux-snapd-helper/pull/10) "This fix for https://github.com/QubesOS/qubes-issues/issues/6836 was created by @lkubb and tested by..." (credit plus test note).
- Closed unmerged: one CI branch switch ([#2](https://github.com/QubesOS/qubes-app-linux-snapd-helper/pull/2)).

## 7. What reviewers ask for

- There are no substantive review threads; only CI retries. Expect the family's asks: an issue reference, a tested result in a real qube, and no behaviour change outside the issue (the family guide).

## 8. Avoid

- Making the service or bind-dirs act when snapd is absent.
- Mount options looser than `nodev,ro`; units named without `systemd-escape -p`.
- Version or changelog edits.

## 9. Sources

- Code: `main` 98932848c9be; line numbers refer to `qubes-snapd-mount`. shellcheck baseline: data/shellcheck-baseline.json.
- Commits: whole history, data/commits-qubes-app-linux-snapd-helper.json.
- PRs: the 14 Dec 2026 PR dataset (prs/qubes-app-linux-snapd-helper.jsonl, 11 PRs); data/prs-qubes-app-linux-snapd-helper.csv.
