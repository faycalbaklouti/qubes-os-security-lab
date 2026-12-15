I've reworked this as you suggested and replaced the earlier commit. qubes-dom0-update writes the keys of the repositories used for the run to `/var/lib/qubes/updates/keyring.asc` before the download and removes the file once the packages are received. qubes-receive-updates refuses a transfer while the file is missing, verifies against its keys only, and locks it, so one transfer runs at a time.

The key list comes from `dnf --dump-repo-config` with the repository options that the UpdateVM's dnf also gets (`--enablerepo`, `--disablerepo`, `--repo`, `--releasever`, `--setopt`, `--setvar`), so the `--releasever` call in qubes-dist-upgrade gets the next release's key. That part is a small helper, `qubes-export-repo-keys`, so it can be tested the way qubes-check-reboot-required is. The description has the lab runs. On release4.3 it needs a manual merge; I can open a backport PR if you want one.

Written with AI assistance.
