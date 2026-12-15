# QubesOS/qubes-qubes-release#38: decision

**Rewrite (shrink).** Keep what only qubes-release can do: remove the stray keys from the RPM database of existing installs, with a removal that actually runs, and decide about the devel host key when the removal runs. Final: three community templates keys removed unconditionally, the devel host key conditionally. Drop what changes which key files the package ships. That part repeats the installer's job, which QubesOS/qubes-anaconda#42 owns, and it would drop the next release's key that qubes-dist-upgrade imports.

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
4. Places this patch changes: the `remove_keys` list (three community templates keys), one variable for the devel host key under `%if`, and the `systemd-run` command (removal one key at a time, `qubes-repo-devel` looked up when the unit runs and its key handled first).

## The PR head, hunk by hunk

| Hunk | Outcome | Reason |
|---|---|---|
| `%install` ships only the Fedora key and the `%{dist_version}` primary and unstable keys (+3/-1) | drop | A second place that decides which keys a new install trusts, next to the installer (C3.7). It would also drop the next release's key file, which qubes-dist-upgrade imports from `/etc/pki/rpm-gpg` (release4.2 ships `RPM-GPG-KEY-qubes-4.3-primary` for `qubes-dist-upgrade-r4.3.sh:377`). Existing installs, which are the PR's job, don't need it. The image build reads key files from the source tree, so it is not affected either way. |
| `remove_keys` gets `b8d0b898` and `9f30ddd4` | keep, plus `6d5c71b3` | The cleanup itself. Nothing in dom0 uses these keys from the RPM database. The revision also adds the R4.2 community templates key `6d5c71b3` (see below). |
| `%if "%{dist_version}" != "devel"`: remove `1cbe626c` unless `qubes-repo-devel` is installed | keep, with the lookup moved | A devel dom0 needs the key, and `qubes-repo-devel` owns it on stable systems. The head runs `rpm -q qubes-repo-devel` in `%posttrans`, five minutes before the removal, so a `qubes-repo-devel` installed in between loses its key. The revision looks the package up inside the deferred command, as the key scriptlets of qubes-meta-packages do (council round 1, both valid critiques). |
| `import_keys` built from `%{dist_version}` and `%{fedora_base_version}` | drop | Only there to match the `%install` hunk. On `main` it changes which keys a devel dom0 imports, which is beyond this bug (C3.3). |
| `systemd-run`: remove one key at a time | keep | `rpm -e` with several names removes nothing when one of them isn't installed. Every fresh R4.3 install lacks the 11 old keys, so without this the new entries would never be removed. |
| `systemd-run`: import loop with `[ -e ]` | drop | Only needed for the missing devel unstable key file under the dropped `%{dist_version}` list. |

## The R4.2 community templates key (added while writing the code)

The list already removes the R3 and R4 community templates keys (`0c8231bf`, `4022e393`). When marmarek moved to R4.3 (87599ca) he added the R4.2 release and unstable keys to it, but not the R4.2 community templates key. qubes-release never imported that key by name: it reached R4.2 dom0s only through the same installer glob (`50-qubes.ks` on `release4.2` runs `rpm --import /etc/pki/rpm-gpg/*`, and `release4.2` ships `RPM-GPG-KEY-qubes-4.2-templates-community`). So a system upgraded from R4.2 can hold it, and nothing in R4.3 uses it: qvm-template has its own key files. It is the same kind of key as `b8d0b898`, one release older, so the revision lists it next to the others.

Evidence: `key-ids.txt` in the proof folder maps each key file of the repository (branch and blob) to the gpg-pubkey name rpm gives it, `gpg-pubkey-6d5c71b3-64108638` "Qubes OS Release 4.2 Community Templates Signing Key" included. The container arm `r43-revision` imports it with the other R4.2-era keys and shows it removed. Not shown on a real system upgraded from R4.2.

## Size (`git diff --shortstat` against `main` f5da609)

| Tree | Shortstat |
|---|---|
| PR head b15804d | `1 file changed, 14 insertions(+), 6 deletions(-)` |
| Revision 71baea6, tree 69a15574 (council round 2) | `1 file changed, 12 insertions(+), 3 deletions(-)` |
| Revision e00a3b0, tree e31c9ca1 (final) | `1 file changed, 14 insertions(+), 3 deletions(-)`: the two extra lines wrap the `systemd-run` command as the key scriptlets of qubes-meta-packages do |

## Duplication record (C3.7)

- Places that decide which keys a new install trusts: 1 on `main` (the installer), 2 on the PR head (the installer and the `%install` list), 1 on the revision.
- Key-file name lists in `qubes-release.spec.in`: 1 on `main` (`import_keys`), 2 on the PR head (plus the `%install` list), 1 on the revision.
- Places that remove keys from the RPM database: 1 on `main`, the PR head and the revision (the `systemd-run` line).

## Must keep working, and how it is checked

1. A stable R4.3 dom0 still accepts updates signed with its three keys (Fedora 41, R4.3, R4.3 unstable): live run, the R4.3 build goes through after the change.
2. A devel dom0 keeps the devel key: the build of `main` leaves the devel line out of the scriptlet; a container run of that scriptlet against the devel fresh-install key set.
3. Users of `qubes-repo-devel` keep the devel key: live run and container arms with the real `qubes-repo-devel` 4.3.9-1, installed before the update and between the update and its timer.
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
