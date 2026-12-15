# Design notes for the #254 revision v2 (lane R1-254-REWORK, 14 Dec 2026)

Author's notes for the judge. The independent maintainer-view review is the judge's gate, not this file.

## What marmarek asked (2026-12-12T17:53:53Z, unchanged on 14 Dec)
qubes-dom0-update exports the keys of all enabled repositories (including --enablerepo/--disablerepo) to a file such
as /var/lib/qubes/updates/keyring.asc; qubes-receive-updates verifies with it, refuses without it, maybe locks it;
qubes-dom0-update removes it after receiving. The v2 commit keeps this design and R1's receive side unchanged.

## What changed against the held draft (bd41250)
- The held draft gave the key export only --enablerepo/--disablerepo (REPO_OPTS); the UpdateVM's dnf gets every option
  in UPDATEVM_OPTS. With --releasever (qubes-dist-upgrade STAGE 2), --repo/--repoid, --setopt or --setvar the keyring
  missed keys that the UpdateVM's dnf trusts, and the next release's qubes-release would be refused.
- v2 passes UPDATEVM_OPTS, unchanged and in order, to a small helper, dom0-updates/qubes-export-repo-keys, installed as
  /usr/lib/qubes/qubes-export-repo-keys next to qubes-check-reboot-required. The helper keeps the options that select
  repositories or set the release or variables in gpgkey (--enablerepo, --disablerepo, --enable-repo, --disable-repo,
  --repo, --repoid, --releasever, --setopt, --setvar) and runs dnf --dump-repo-config on /etc/yum.repos.d with them.
  qubes-dom0-update's own option loop is back to main's, so YUM_OPTS, UPDATEVM_OPTS and QVMTEMPLATE_OPTS are as today.
- keyring.asc gets mode 0644 explicitly (the judge's optional point): with umask 077 the held draft's file was 0600 and
  qubes-receive-updates, which runs as the user, failed with PermissionError (live run U).
- When dnf itself fails (for example --enablerepo=<unknown repository>), the helper stops with dnf's error instead of
  printing "cannot find signing keys"; the update stops before the download either way.

## Why not hand dnf the whole option list (the brief's preference)
Checked with dnf5 5.2.17 (dom0 R4.3) and 5.4.9 (`checks/logs/dnf-dump-probe.log`):
- Without a command, dnf5 refuses command options with --dump-repo-config: `--allowerasing` and `--skip-broken` give
  rc 2 "Unknown argument". qubes-dist-upgrade passes --best --allowerasing, the audio switch --allowerasing.
- With the command, dnf5 prints the configuration and then runs the command: in the probe `downgrade tzdata` and
  `remove foo` went on to resolve their transactions. In dom0 that would run the user's dnf command early.
So the helper takes the same list and keeps only global options that change repositories, their release or their
variables. That is an allow-list: an option outside it can only leave a key out (packages refused), never add one.

## Why a helper script instead of a function in qubes-dom0-update
The key selection needs real dnf5 to be tested, and qubes-dom0-update can't run outside dom0. The repository already
does the same with qubes-check-reboot-required (helper in dom0-updates/, pytest in vmupdate/tests run by run-tests.sh,
merged by marmarek). The new test, vmupdate/tests/test_export_repo_keys.py, runs the helper with a `dnf` wrapper that
calls dnf5 on a test repository file; CI's image (Fedora 45) has dnf5, and the test is skipped without dnf5.

## Behaviour changes a maintainer should know (same as the held draft, plus the last two)
- qubes.ReceiveUpdates calls outside a qubes-dom0-update run are refused ("No dom0 update in progress").
- Packages signed by keys of repositories not enabled for the run are refused, even if dom0's RPM database has the key.
- A gpgkey that isn't a local file:// path is skipped with a warning; with no key left the update stops before the
  download.
- Options after `--` reach the helper like other UpdateVM options (the UpdateVM's script treats them the same way).
- dom0-side configuration that the UpdateVM doesn't get (for example /etc/dnf/repos.override.d or /etc/dnf/vars) can
  make dom0's view differ from the UpdateVM's; that was the same for the held draft and needs a dom0 administrator.

## Not done
- No release4.3 backport PR: the commit conflicts on release4.3 in qubes-dom0-update (no progress-reporting path) and
  in the spec (no qubes-check-reboot-required lines). The reply offers it.
- dnf4-based UpdateVMs were not tested; the option names are the same in dnf4.
