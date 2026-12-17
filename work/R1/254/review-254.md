# Maintainer-view review of the #254 revision (lane R1, 12 Dec 2026)

## What the maintainer asked
marmarek, 2026-12-12T17:53:53Z (https://github.com/QubesOS/qubes-core-admin-linux/pull/254#issuecomment-7656897383),
"For this and other qubes-dom0-update issues I would prefer another solution":
1. qubes-dom0-update exports the keys of all enabled repositories (including --enablerepo/--disablerepo) to a file,
   for example /var/lib/qubes/updates/keyring.asc (or .gpg).
2. qubes-receive-updates verifies package signatures with that keyring, refuses if it is missing, maybe locks it.
3. qubes-dom0-update removes the keyring after receiving the requested packages, blocking further qubes.ReceiveUpdates calls.

## How the revision (commit bd41250, replaces fd8c338) maps to it
1. export_repo_keys() asks dnf5 for the resolved config of /etc/yum.repos.d (the online repos that qubes-dom0-update
   also sends to the UpdateVM) with the run's --enablerepo/--disablerepo options (dnf --dump-repo-config='*'), keeps
   the gpgkey URLs of enabled repos, and concatenates the local key files into keyring.asc. It runs just before the
   UpdateVM starts, and only for runs that receive packages (not --check-only, list or search).
2. qubes-receive-updates opens keyring.asc (missing: "No dom0 update in progress"), takes a non-blocking flock
   (held: "Another update transfer is in progress"), refuses if the file was unlinked meanwhile (st_nlink == 0),
   imports it into a temporary RPM database and runs the existing rpmkeys -K check with --dbpath pointing there.
3. After the existing wait for qubes-receive-updates, qubes-dom0-update removes keyring.asc under the same lock, so a
   transfer that already started finishes first; an EXIT trap removes it on every other exit, and a file left by a
   killed run is removed at the start of the next run.

## What was read (repository as a whole)
- dom0-updates/qubes-dom0-update, qubes-receive-updates, qubes-cached.repo, 20-qubes-dom0.conf: dom0's own dnf reads
  /etc/yum.real.repos.d (only qubes-dom0-cached), so the online repos are read with --setopt=reposdir=/etc/yum.repos.d.
- rpm_spec/core-dom0-linux.spec.in: /var/lib/qubes/updates is shipped 0770 root:qubes; qubes-receive-updates runs as
  the default user (member of qubes); the package already Requires python-libdnf5, so dnf5 is a given in dom0.
- vmupdate/update_manager.py and vmupdate.py reach dom0 only through qubes-dom0-update (sudo qubes-dom0-update -y, and
  the --just-print-progress path, which also creates the keyring before its download step).
- qvm-template verifies templates with its own keys from /etc/qubes/repo-templates/keys; untouched.
- No tests exist for dom0-updates in this repo (CI lint and tests cover vmupdate only), so the proof is the live run.

## Alternatives considered
- Parsing .repo files in the script: rejected; dnf5 already resolves $releasever, --enablerepo globs and multi-key values.
- Keeping the earlier flock on /var/lib/qubes/updates: replaced by the lock on keyring.asc, as suggested.
- A binary .gpg keyring: not needed; rpmkeys --import reads every armored key in one .asc file (checked on rpm 4.20.1).
- /run instead of /var/lib/qubes/updates: kept the suggested path; a stale file is removed by the next run.

## Behaviour changes a maintainer should know
- qubes.ReceiveUpdates calls outside a qubes-dom0-update run are refused (intended).
- Packages signed by keys of repositories not enabled for the run are refused, even if dom0's RPM database has the
  key (intended; QubesOS/qubes-issues#11404).
- A gpgkey that is not a local file:// path is skipped with a warning; packages signed only by such a key are refused.
  Before, they passed only if someone had imported that key into dom0's RPM database by hand.
- If no key is found at all (for example --disablerepo='*'), qubes-dom0-update stops before downloading.

## Code checks
- shellcheck: 14 findings on main and 14 on the revision, none on the new lines; pyflakes: only the existing unused
  old_umask in both; bash -n and py_compile pass.
- Size: qubes-dom0-update +38, qubes-receive-updates +24/-2. Applies to main f2120f6; the old commit fd8c338 is dropped.

## Results (filled in after the runs)
- Lab: private nested Qubes OS 4.3.2 lab, one dom0 boot (boot_id 099f8b41-1f0b-4333-9dad-c653746d0fc1), KSM on at L0.
  Stock 4.3.26 and the main build accept all four attack cases; the revision refuses the unsolicited, devel-signed and
  unstable-signed transfers and runs one of four parallel transfers; `--enablerepo=qubes-dom0-unstable` adds the
  unstable key and its package is accepted. Normal use with the real download script works (download, install from the
  cache, --check-only, qubes-vm-update --targets dom0, the 4.3 updater GUI's two dom0 calls with a tzdata update).
- Key selection checked in a Fedora 41 container (dnf5 <public-ip>): disabled repo excluded, --enablerepo adds it,
  https and missing keys skipped with a warning, comma-separated keys split, no key left -> exit 1, no file.
- release4.3: cherry-pick conflicts at the insertion point in qubes-dom0-update (no progress-reporting path there).
- Known edge: a qubes-dom0-update killed with SIGKILL leaves keyring.asc until its next run, which removes it first.
- Proof: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/64a5a151e906cba389b9a8b83fc2c156ae0b9aef/proofs/QubesOS__qubes-core-admin-linux__254-keyring/README.md
