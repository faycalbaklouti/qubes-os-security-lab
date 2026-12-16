# QubesOS/qubes-qubes-release#38: decision (16 Dec 2026)

**Rewrite, as a revision of the PR's one commit (queue kind `pr-revision`).** The new commit keeps what only qubes-release can do, as the rework of 15 Dec decided: on update, remove the stray keys from the RPM database of existing installs, with a removal that really runs. Compared with that rework it moves the whole devel host key part inside the `%if`, so `main` builds a scriptlet without it. Everything else of the 15 Dec rework stays: its key list, its deferred `qubes-repo-devel` lookup with the devel key first, and its proof method and scripts.

## State read

- PR: open, base `main` `f5da609`, head `b15804d` (tree `e8659155`), one commit, `qubes-release.spec.in` +14/-6, no review, no comment (GitHub snapshot of 2026-12-16T00:55:17Z; `git fetch origin pull/38/head` gave the same head at 02:01 UTC). QubesOS/qubes-issues#11404 has no comment either.
- Upstream: `main` `f5da609`, `release4.3` `ed67a9f` (fresh clone at 02:01 UTC). Neither moved since 15 Dec.
- Related: QubesOS/qubes-anaconda#42 (installer half, open). QubesOS/qubes-core-admin-linux#254 (ours) was merged on `main` on 15 Dec at 19:51 UTC (`3cddca7`): qubes-receive-updates now checks received packages against the keys of the enabled repositories. `release4.3` of that repository doesn't have it (last commit `261db2e`, version 4.3.26), so R4.3 dom0s still accept a package signed by any key in rpmdb. In both branches dnf installs from the local update repository with `gpgcheck = 1` against rpmdb (`dom0-updates/qubes-cached.repo`).

## Why the PR head can't stay

| Hunk of `b15804d` | Problem |
|---|---|
| Commit trailer `Co-authored-by: sisyphus-dev-ai` | Forbidden since 14 Dec (qubes-code-quality C5.3). A new commit is needed in any case. |
| `%install` ships only this release's key files | A second place that decides what a new install trusts, next to the installer (C3.7). It would also drop the next release's key file, which qubes-dist-upgrade imports by name from `/etc/pki/rpm-gpg`. |
| `import_keys` from `%{dist_version}` | Changes which keys a devel dom0 imports, beyond this bug (C3.3). Needed only by the `%install` hunk. |
| `rpm -q qubes-repo-devel` in `%posttrans` | Runs 5 minutes before the removal. `qubes-repo-devel` imports its key 5 s after its install, so one installed in between loses it (container arm `r43-pr-head-repo-devel-during`, again today). |

## What changed against the rework of 15 Dec (`e00a3b0`)

- Round 4 of its council left one blocking point (Gemini 4 Neon): the `%if` guarded only `devel_key=...`, while the deferred lookup and its comment stayed unconditional, so `main`'s scriptlet ran `rpm -q --quiet qubes-repo-devel || echo` with an unset variable. ShellCheck 0.9.0 on that build gives SC2154, `devel_key is referenced but not assigned` (`compare-builds.log`).
- Now the `%if` puts the deferred lookup at the head of `remove_keys`, and the `systemd-run` line loops over `$remove_keys` only. On `release4.3` the unit's command has the same words as the one tested on 15 Dec. On `main` it has no lookup and no devel key. ShellCheck is clean on both builds.
- The comments say why the check waits for the timer (council round 1, GPT 6.3 Astra).
- The commit message is written again from the new diff. It no longer says "dom0 checks update packages against every key in rpmdb", which isn't true on `main` since #254. It now says that rpm and dnf in dom0 trust every key there.

## Owner note (C1.2)

1. Owner: the `%posttrans` key rotation of qubes-release (`remove_keys`, `import_keys`, the `systemd-run` line; marmarek's b2387d6, Fixes QubesOS/qubes-issues#8632). It is the only code that changes the RPM database of an installed dom0 on each qubes-release update.
2. Reused: the `remove_keys` list and its deferred `systemd-run` line. The devel host key belongs to `qubes-repo-devel` on releases, which imports it in its `%posttrans` and removes it in its `%postun`.
3. Siblings: the installer imports keys once per install (anaconda#42). qvm-template uses `/etc/qubes/repo-templates/keys`. `qubes-dom0-update` hands template packages to qvm-template and excludes `qubes-template-*` from dnf. `/etc/yum.repos.d/qubes-templates.repo` says "This file is no longer used".
4. Places this patch changes: the `remove_keys` list (three community templates keys), one assignment under `%if` (the deferred devel key lookup), the `systemd-run` line (one key at a time), and the heading comment of the list.

## Duplication record (C3.7)

| Expression | base `main` | PR head | this revision |
|---|---|---|---|
| Places that decide which keys a new install trusts | 1 (installer) | 2 (installer, `%install` list) | 1 |
| Key-file name lists in the spec | 1 (`import_keys`) | 2 | 1 |
| Places that remove keys from rpmdb | 1 (`systemd-run` line) | 1 | 1 |
| Places that decide about the devel host key | 0 | 1 | 1 (inside the `%if`) |

## Size (`git diff --shortstat` against `main` `f5da609`)

| Tree | Shortstat |
|---|---|
| PR head `b15804d` | 1 file changed, 14 insertions(+), 6 deletions(-) |
| Rework of 15 Dec `e00a3b0` | 1 file changed, 14 insertions(+), 3 deletions(-) |
| This revision `82e72a9`, tree `f125f303` (`48c75bc` before round 2 reworded its message only) | 1 file changed, 13 insertions(+), 3 deletions(-) |

Changed non-test lines: 16, under the 30 of C3.1. The repository has no unit tests, so there are no test commits to split off (C4.7): the branch is one commit, built by CI's job on its own.

## Must keep working, and how it is checked

1. A stable R4.3 dom0 still accepts updates signed by its three keys: live run, R4.3 and Fedora 41 packages after the revision.
2. A devel dom0 keeps the devel key: `main`'s build has no devel key line; container arm `main-revision`.
3. Users of `qubes-repo-devel` keep the devel key, whether it was installed before the update or during the 5-minute delay: container arms and the live run, with the real `qubes-repo-devel` 4.3.9-1.
4. `/etc/pki/rpm-gpg` and every other packaged file stay the same: `rpm -qlp` equal to stock on both branches (25 and 26 files).
5. The old keys are still removed and the import still runs: container arms and the live run.
6. The package builds and installs as CI builds and installs it, on `main` and on `release4.3`: CI's build job and install job, exit 0.

## Noticed, left out (tracker notes, not part of this PR)

- On `main`, `import_keys` names the R4.3 key files although `dist_version` is `devel`.
- `main` ships no `RPM-GPG-KEY-qubes-devel-unstable`, which `qubes-dom0.repo` names for the unstable repository on a devel dom0.
- `release4.3` ships `RPM-GPG-KEY-qubes-devel-primary`, which nothing in R4.3 reads (`qubes-repo-devel` ships its own copy).
- qubes-core-admin-linux `dom0-updates/qubes-cached.repo` names `RPM-GPG-KEY-qubes-4-primary`, a key file that qubes-release stopped shipping in b2387d6. It only matters when dnf has to import a missing key.

## Who did what

- First version (12 Dec, `RESUBMIT-ATTRIB/attribution.json`): finding by Claude Fable 5.2 (EXP-U1), verification by Gemini 4 Carbon, patch and text by Claude Opus 5.5.
- Rework of 15 Dec: decision, code, builds, container arms and live run by Claude Opus 5.5 (lane RESUBMIT-CODE-qubes-release); council by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.
- This revision (16 Dec): decision, code, commit message, builds, container arms, install job and live run by Claude Opus 5.5 (lane RESUBMIT-V3-qubes-release, writer gate pick while Fable 5.2 access is constrained); council round 1 (plan) and round 2 (patch) by GPT 6.3 Astra, both clean.

## Live result of this revision (16 Dec, `live/run-20261216/rv3qr-38.log`)

Qubes OS 4.3.2 dom0 with the key set of a fresh install, UpdateVM `sys-net`, the CI build of `release4.3` plus this commit (`qubes-release-4.3-6.1001`, sha256 `aa049a38...`, the same file as the container arms), real 5-minute timers, 02:15-02:33 UTC. Stock: the devel build `qubes-rpm-oxide-0.2.9-1.1.fc41` was accepted (exit 0). Revision: after the timer, rpmdb kept `7f3fada4`, `9baef944`, `e99d6ad1`; the devel build was refused (exit 1, `Error canonicalizing`), the R4.3 build and Fedora 41 `tree-2.1.0-6.fc41` were accepted. Real `qubes-repo-devel` 4.3.9-1 installed during the delay: the devel key stayed, and its own `%postun` removed it again. Reverted to stock: the stock unit printed 11 `is not installed` errors, removed nothing, still ended `Deactivated successfully`, and the devel build was accepted again. Restore: `rpm -V` clean, stock packages, fresh-install key set, no pending unit.
