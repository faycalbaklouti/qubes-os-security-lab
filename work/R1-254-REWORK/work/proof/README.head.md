# QubesOS/qubes-core-admin-linux#254: keyring revision, end-to-end record

PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/254 (head when this was recorded: `fd8c3383`, the
lock-only commit that marmarek reviewed on 12 Dec 2026).

Commit tested: `cda98ad40936f585141cd37eddcd58ad72deab1c` on main `f2120f69f8fa`, "dom0-update: verify packages
with the enabled repos' keys only" (`0001-dom0-update-verify-packages-with-the-enabled-repos-k.patch` in this folder).
It replaces `fd8c3383` and follows marmarek's review comment: qubes-dom0-update writes the signing keys of the
repositories that the UpdateVM's dnf uses for the run to `/var/lib/qubes/updates/keyring.asc` before the download and
removes the file after the packages are received; qubes-receive-updates refuses a transfer while the file is missing,
verifies the packages with its keys only (in a temporary RPM database) and holds a lock on it.

This record replaces the one for an earlier draft of the revision, `bd41250`, which was never pushed
(https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64a5a151e906cba389b9a8b83fc2c156ae0b9aef/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md).
That draft built the key list from `--enablerepo` and `--disablerepo` only, while the UpdateVM's dnf also gets
`--releasever`, `--repo`, `--setopt` and other options. With qubes-dist-upgrade's STAGE 2 call
(`qubes-dom0-update ... --action=update --releasever=<next release> qubes-release`) it would have refused the next
release's packages. The runs below include that draft as a separate arm, so the fix is shown against it too.

## How the keys are picked, and why not from the whole option list

qubes-dom0-update passes `UPDATEVM_OPTS`, the list it also sends to the UpdateVM, to a new helper,
`/usr/lib/qubes/qubes-export-repo-keys`. The helper keeps the options that select repositories or set the release or
variables used in `gpgkey` (`--enablerepo`, `--disablerepo`, `--enable-repo`, `--disable-repo`, `--repo`, `--repoid`,
`--releasever`, `--setopt`, `--setvar`), in their order, and runs `dnf --dump-repo-config='*'` on `/etc/yum.repos.d`
with them. It writes the local key files of the enabled repositories to `keyring.asc` with mode 0644.

dnf5 can't take the whole list (`logs/dnf-dump-probe.log`, dnf5 5.2.17 as in dom0 R4.3, and 5.4.9):

- Without a command, `--dump-repo-config` refuses command options: `--allowerasing` and `--skip-broken` give
  `Unknown argument ... (It has to be placed after the command.)`, exit 2. qubes-dist-upgrade passes
  `--best --allowerasing`, and the audio switch `--allowerasing`.
- With the command, dnf5 prints the configuration and then runs the command: in the probe, `downgrade tzdata` and
  `remove foo` went on to resolve their transactions. In dom0 that would run the user's dnf command early.

An option outside the allow-list can only leave a key out (its packages are refused), never add one.
