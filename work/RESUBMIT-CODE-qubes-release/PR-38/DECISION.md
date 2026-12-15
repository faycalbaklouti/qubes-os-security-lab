# QubesOS/qubes-qubes-release#38: decision

**Rewrite (shrink).** Keep what only qubes-release can do: remove the two keys from the RPM database of existing installs, with a removal that actually runs, and decide about the devel key when the removal runs. Drop what changes which key files the package ships. That part repeats the installer's job, which QubesOS/qubes-anaconda#42 owns, and it would drop the next release's key that qubes-dist-upgrade imports.

## State of the PR

Read from the GitHub snapshot taken 2026-12-15T11:00:23Z (read at 11:35 UTC, same content as the copy read on 14 Dec 22:07 UTC).

- Open, base `main` f5da609, head b15804d, one commit, `qubes-release.spec.in` +14/-6.
- No review and no comment by anyone, on the PR or on QubesOS/qubes-issues#11404.
- Related, open: QubesOS/qubes-anaconda#42 (the installer half; lane RESUBMIT-CODE-anaconda rewrote it so that Anaconda's profile list is the only key importer and `50-qubes.ks` is deleted) and QubesOS/qubes-core-admin-linux#254 (marmarek's design: check dom0 updates against the keys of the enabled repositories only).
- The commit ends with `Co-authored-by: sisyphus-dev-ai`, which the 14 Dec rules forbid (qubes-code-quality C5.3). So the branch needs a new commit in any case.

## Owner note (written before the code)

1. Owner: the `%posttrans` key rotation of qubes-release: `remove_keys`, `import_keys` and the `systemd-run` line from marmarek's b2387d6 ("Remove them from the package, and from rpmdb on update. Then import only keys included in this package instead of all of them.", Fixes QubesOS/qubes-issues#8632). It is the only code that changes the RPM database of an installed dom0 on each qubes-release update.
2. Existing helpers: the `remove_keys` list and its `systemd-run` line. For the devel key, `qubes-repo-devel` (qubes-meta-packages) ships `/etc/pki/rpm-gpg/RPM-GPG-KEY-qubes-devel-primary`, imports it in its `%posttrans` and removes `gpg-pubkey-1cbe626c-6942a63f` in its `%postun`, one key per `rpm -e` call.
3. Siblings: the installer imports keys once per install (anaconda#42). `qvm-template` checks templates with `/etc/qubes/repo-templates/keys` in a temporary RPM database (`qvm_template.py:730`, `:869`). qubes-dist-upgrade imports the next release's key by name from `/etc/pki/rpm-gpg` (`qubes-dist-upgrade-r4.3.sh:377`), which is why `release4.2` of qubes-release ships `RPM-GPG-KEY-qubes-4.3-primary`. The image build reads key files from the qubes-release source tree (`qubes-builderv2` `installer/Makefile:108`).
4. Places this patch changes: the `remove_keys` list (two keys), one variable for the devel key under `%if`, and the `systemd-run` line (removal one key at a time, `qubes-repo-devel` looked up when the unit runs).

## The PR head, hunk by hunk

| Hunk | Outcome | Reason |
|---|---|---|
| `%install` ships only the Fedora key and the `%{dist_version}` primary and unstable keys (+3/-1) | drop | A second place that decides which keys a new install trusts, next to the installer (C3.7). It would also drop the next release's key file, which qubes-dist-upgrade imports from `/etc/pki/rpm-gpg` (release4.2 ships `RPM-GPG-KEY-qubes-4.3-primary` for `qubes-dist-upgrade-r4.3.sh:377`). Existing installs, which are the PR's job, don't need it. The image build reads key files from the source tree, so it is not affected either way. |
| `remove_keys` gets `b8d0b898` and `9f30ddd4` | keep | The cleanup itself. Nothing in dom0 uses these keys from the RPM database. |
| `%if "%{dist_version}" != "devel"`: remove `1cbe626c` unless `qubes-repo-devel` is installed | keep, with the lookup moved | A devel dom0 needs the key, and `qubes-repo-devel` owns it on stable systems. The head runs `rpm -q qubes-repo-devel` in `%posttrans`, five minutes before the removal, so a `qubes-repo-devel` installed in between loses its key. The revision looks the package up inside the deferred command, as the key scriptlets of qubes-meta-packages do (council round 1, both valid critiques). |
| `import_keys` built from `%{dist_version}` and `%{fedora_base_version}` | drop | Only there to match the `%install` hunk. On `main` it changes which keys a devel dom0 imports, which is beyond this bug (C3.3). |
| `systemd-run`: remove one key at a time | keep | `rpm -e` with several names removes nothing when one of them isn't installed. Every fresh R4.3 install lacks the 11 old keys, so without this the new entries would never be removed. |
| `systemd-run`: import loop with `[ -e ]` | drop | Only needed for the missing devel unstable key file under the dropped `%{dist_version}` list. |

## Size (`git diff --shortstat` against `main` f5da609)

| Tree | Shortstat |
|---|---|
| PR head b15804d | `1 file changed, 14 insertions(+), 6 deletions(-)` |
| Revision | recorded in `SIZE.md` after the commit |

## Duplication record (C3.7)

- Places that decide which keys a new install trusts: 1 on `main` (the installer), 2 on the PR head (the installer and the `%install` list), 1 on the revision.
- Key-file name lists in `qubes-release.spec.in`: 1 on `main` (`import_keys`), 2 on the PR head (plus the `%install` list), 1 on the revision.
- Places that remove keys from the RPM database: 1 on `main`, the PR head and the revision (the `systemd-run` line).

## Must keep working, and how it is checked

1. A stable R4.3 dom0 still accepts updates signed with its three keys (Fedora 41, R4.3, R4.3 unstable): live run, the R4.3 build goes through after the change.
2. A devel dom0 keeps the devel key: the build of `main` leaves the devel line out of the scriptlet; a container run of that scriptlet against the devel fresh-install key set.
3. Users of `qubes-repo-devel` keep the devel key: live run with a dummy package of that name (the guard only runs `rpm -q`).
4. `/etc/pki/rpm-gpg` keeps the same files (dist-upgrade, devel ISO, the repository files' `gpgkey` lines, the copy sent to the UpdateVM): `rpm -qlp` of the built package equals the list of `main`'s build.
5. The old keys are still removed and the import still runs: container test and live run.
6. The package builds the way CI builds it (builderv2, `host-fc41`) on `main`, and the commit applies to `release4.3`.

## Noticed, left out (tracker notes, not part of this PR)

- On `main`, `import_keys` still names the R4.3 key files while `dist_version` is `devel`, so a devel dom0 imports the R4.3 keys on each qubes-release update.
- `main` ships no `RPM-GPG-KEY-qubes-devel-unstable`, although `qubes-dom0.repo` names `RPM-GPG-KEY-qubes-$releasever-unstable` for the unstable repository (the anaconda lane noted the same).
- `release4.3` ships `RPM-GPG-KEY-qubes-devel-primary`, which no R4.3 code reads (`qubes-repo-devel` ships its own copy). Dropping it there is a maintainer's call about the release branch.

## Who wrote what

- First version (12 Dec, from `RESUBMIT-ATTRIB/attribution.json`): finding by Claude Fable 5.2 (EXP-U1), verification by Gemini 4 Carbon (EXP-U1-ver), patch by Claude Opus 5.5 (EXP-U1-sub), text by Claude Opus 5.5; no recorded review.
- Revision (15 Dec): decision, plan, code, commit message, tests and proof by Claude Opus 5.5 in this lane. Opus 5.5 writes in place of Fable 5.2 while Fable 5.2 access is constrained (user, 15 Dec); the lane's writer gate picked it (`family.note`). The two added `remove_keys` entries match the PR head's. The devel key handling and the `systemd-run` line are new.
