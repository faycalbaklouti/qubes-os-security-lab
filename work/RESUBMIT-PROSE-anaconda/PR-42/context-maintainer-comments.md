# QubesOS/qubes-core-admin-linux#254: comments by people other than bots (GitHub snapshot 2026-12-15T15:17:35Z)

## marmarek, 2026-12-12T17:53:53Z

For this and other qubes-dom0-update issues I would prefer another solution:
1. Make qubes-dom0-update export keys from all _enabled_ repositories (including also `--enablerepo`/`--disablerepo` options) to a file, lets say `/var/lib/qubes/updates/keyring.asc` (or .gpg?). 
2. Make qubes-receive-updates use this keyring to verify package signatures. Refuse if keyring is missing. And maybe also take a lock on that file?
3. Make qubes-dom0-update remove exported keyring (blocking further `qubes.ReceiveUpdates` calls) after receiving requested packages.

## faycalbaklouti, 2026-12-14T06:41:16Z

I've reworked this as you suggested and replaced the earlier commit. qubes-dom0-update writes the keys of the repositories used for the run to `/var/lib/qubes/updates/keyring.asc` before the download and removes the file once the packages are received. qubes-receive-updates refuses a transfer while the file is missing, verifies against its keys only, and locks it, so one transfer runs at a time.

The key list comes from `dnf --dump-repo-config` with the repository options that the UpdateVM's dnf also gets (`--enablerepo`, `--disablerepo`, `--repo`, `--releasever`, `--setopt`, `--setvar`), so the `--releasever` call in qubes-dist-upgrade gets the next release's key. That part is a small helper, `qubes-export-repo-keys`, so it can be tested the way qubes-check-reboot-required is. The description has the lab runs. On release4.3 it needs a manual merge; I can open a backport PR if you want one.

Written with AI assistance.


QubesOS/qubes-anaconda#42 itself: no comment, no review (same snapshot).
