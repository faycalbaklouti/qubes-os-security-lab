# Thread https://github.com/QubesOS/qubes-core-admin-linux/pull/254 as read on 2026-12-14T15:51Z (GitHub API)

Pull request "dom0-update: verify packages with the enabled repos' keys only [sec:mid]" by faycalbaklouti, open, created 2026-12-12T16:34:05Z, last update 2026-12-14T07:02:23Z. Labels: none.

## Opening text by faycalbaklouti

A compromised UpdateVM can get dom0 to take packages from repositories that the update doesn't use. qubes-receive-updates accepts whatever the UpdateVM sends, at any time, if any key in dom0's RPM database signed it. On a fresh R4.3 install that database also holds the devel and community templates keys (QubesOS/qubes-issues#11404). The UpdateVM is untrusted in the Qubes threat model, and in the runs below main accepts a devel-signed build while `qubes-dom0-update` runs, and dnf lists it as an upgrade. It can only pick among packages signed with keys that dom0 already has. Parallel transfers also each get their own 90% of the free space and race on `/var/lib/qubes/updates/rpm`.

As suggested in the review, qubes-dom0-update now writes the keys of the repositories that the UpdateVM's dnf uses for the run to `/var/lib/qubes/updates/keyring.asc` before the download, and removes the file once the packages are received. qubes-receive-updates refuses a transfer while the file is missing, checks the packages against its keys only (imported into a temporary RPM database for the existing `rpmkeys -K` check), and holds a lock on it, so one transfer runs at a time.

A small helper, `qubes-export-repo-keys`, picks the keys, so that part has tests. It runs `dnf --dump-repo-config` on `/etc/yum.repos.d` with the options from `UPDATEVM_OPTS` that select repositories or set the release or variables in `gpgkey` (`--enablerepo`, `--disablerepo`, `--repo`, `--repoid`, `--releasever`, `--setopt`, `--setvar`), in their order. So qubes-dist-upgrade's `--releasever` call (STAGE 2) gets that release's key. The other options stay out: `--dump-repo-config` refuses options of dnf commands such as `--allowerasing`, and with a command dnf would also run it. A `gpgkey` that isn't a local file is skipped with a warning, and with no key left the update stops before the download. The file is mode 0644 because qubes-receive-updates reads it as the user.

Tested in a nested Qubes OS 4.3.2 lab (KSM on at L0) with `qubes-core-dom0-linux` RPMs built from this branch and from main (f2120f6), installed with `rpm -U`. For the cases below, the UpdateVM (`sys-firewall`) ran a stand-in for its download script that sends what the test names, as a compromised UpdateVM could. Stock 4.3.26 behaves like main in each.

| The UpdateVM sends | main | This PR |
|---|---|---|
| A Qubes-signed package while no update runs | accepted into the dom0 cache | refused: `No dom0 update in progress` |
| During an update, a devel-signed package | accepted, dnf lists it as an upgrade | refused: `digests SIGNATURES NOT OK` |
| During an update, an unstable-signed package | accepted | refused; accepted with `--enablerepo=`, `--repo=`, `--repoid=` or `--setopt=...enabled=1` for `qubes-dom0-unstable` |
| During qubes-dist-upgrade's STAGE 2 call (`--action=update --releasever=4.4 qubes-release`), `qubes-release` signed with a stand-in R4.4 key that was placed and imported first, as the script does | accepted | accepted, the keyring holds the stand-in key |
| The same package during a plain update | accepted | refused |
| During an update, 4 transfers at once | 4 `qfile-dom0-unpacker`, `FileNotFoundError` tracebacks | 1; the other 3 get `Another update transfer is in progress` |

With the real download script, these work as on main and the file is gone after each run: a tzdata update done the way the updater GUI does it (`--refresh --check-only`, then `-y`), `--enablerepo=qubes-dom0-current-testing`, the STAGE 2 call with `--releasever=4.3`, and `--check-only`. With umask 077 the file is still mode 0644, and the transfer works. `vmupdate/tests/test_export_repo_keys.py` passes with dnf5 in Fedora 41 and in the CI image. A container run of the UpdateVM's own download script with 15 qubes-dom0-update command lines found the keyring matching the repositories its dnf used in each.

Not run: real hardware, an UpdateVM with dnf4 instead of dnf5, the progress-reporting path for UpdateVMs with 4.4 agent packages, and a real upgrade to R4.4 (there is no R4.4 repository or key yet, so a stand-in key was used). On release4.3 this needs a manual merge.

Record and logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c3e94171e5e251094a6d3a5c1e85a69cb6c4921a/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md

[[FOLD: This PR: the stand-in UpdateVM cases | 13377 chars, 233 lines]]

[[FOLD: main: the same cases | 16254 chars, 269 lines]]

[[FOLD: This PR: normal use with the real download script | 14798 chars, 244 lines]]

[[FOLD: Tests of the key selection: unit tests, mutants, and the comparison with the UpdateVM's dnf | 11746 chars, 164 lines]]

Related to QubesOS/qubes-issues#11404

Written with AI assistance.


## comment 7655781496 by codecov-commenter, 2026-12-12T16:42:20Z, edited 2026-12-14T07:02:23Z

(bot comment, omitted)

## comment 7656897383 by marmarek, 2026-12-12T17:53:53Z

For this and other qubes-dom0-update issues I would prefer another solution:
1. Make qubes-dom0-update export keys from all _enabled_ repositories (including also `--enablerepo`/`--disablerepo` options) to a file, lets say `/var/lib/qubes/updates/keyring.asc` (or .gpg?). 
2. Make qubes-receive-updates use this keyring to verify package signatures. Refuse if keyring is missing. And maybe also take a lock on that file?
3. Make qubes-dom0-update remove exported keyring (blocking further `qubes.ReceiveUpdates` calls) after receiving requested packages.

## comment 7690041101 by faycalbaklouti (ours), 2026-12-14T06:41:16Z

I've reworked this as you suggested and replaced the earlier commit. qubes-dom0-update writes the keys of the repositories used for the run to `/var/lib/qubes/updates/keyring.asc` before the download and removes the file once the packages are received. qubes-receive-updates refuses a transfer while the file is missing, verifies against its keys only, and locks it, so one transfer runs at a time.

The key list comes from `dnf --dump-repo-config` with the repository options that the UpdateVM's dnf also gets (`--enablerepo`, `--disablerepo`, `--repo`, `--releasever`, `--setopt`, `--setvar`), so the `--releasever` call in qubes-dist-upgrade gets the next release's key. That part is a small helper, `qubes-export-repo-keys`, so it can be tested the way qubes-check-reboot-required is. The description has the lab runs. On release4.3 it needs a manual merge; I can open a backport PR if you want one.

Written with AI assistance.

