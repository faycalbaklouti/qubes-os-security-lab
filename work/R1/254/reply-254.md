I've reworked this along those lines and replaced the earlier commit. qubes-dom0-update now writes the keys of the repositories enabled for the run, after `--enablerepo` and `--disablerepo`, to `/var/lib/qubes/updates/keyring.asc` before it starts the download, and removes the file once the packages are received. qubes-receive-updates refuses a transfer while that file is missing, checks the packages against its keys only, and holds a lock on it, so only one transfer runs at a time.

The key list comes from `dnf --dump-repo-config` on `/etc/yum.repos.d`, so dnf resolves `$releasever` and the repository options. A `gpgkey` that isn't a local `file://` path is skipped with a warning. The description has the before/after runs from a nested 4.3.2 lab with RPMs built from this branch and from main.

Written with AI assistance.
