# Plan: QubesOS/qubes-anaconda#42 (which RPM keys the installer imports)

Author: anthropic/claude-fable-5-2. PR head today: a068a9a on main 388f85b, one commit, `50-qubes.ks` +8/-1. No review or comment yet.

## Problem

A fresh R4.3 install ends with five keys in dom0's RPM database. Two of them, the devel host key and the R4.3 community templates key, are used by no dom0 repository. The installer's post-script `50-qubes.ks` runs `rpm --import /etc/pki/rpm-gpg/*`, and `qubes-release` ships those two key files for other purposes. dom0 accepts any update package signed by a key in that database (QubesOS/qubes-issues#11404, labelled `security` by the maintainers).

## What the repository already has

- Owner of the state: Anaconda's `ImportRPMKeysTask` (DNF payload, `post_install_with_tasks`) imports the keys listed under `[Payload] default_rpm_gpg_keys` in the Qubes profile `qubesos.conf` into the installed system. `data/anaconda.conf` documents it: "GPG keys to import to RPM database by default ... Substitutions for $releasever and $basearch happen automatically." Today the list has `RPM-GPG-KEY-fedora-41-primary` and `RPM-GPG-KEY-qubes-4.3-primary`.
- Existing helper: that task replaces `$releasever` with `VERSION_ID` of the installed system (4.3 on R4.3, `devel` on main's qubes-release). dom0's repository files name exactly `RPM-GPG-KEY-qubes-$releasever-primary` and `RPM-GPG-KEY-qubes-$releasever-unstable`.
- Second place doing the same job: `50-qubes.ks`, whose whole body is the glob import. It runs later and imports everything, which is the bug.

## Options

A. Keep the post-script and name the keys in it (the PR as it is): source `/etc/os-release`, loop over `fedora-*-primary`, `qubes-${VERSION_ID}-primary`, `qubes-${VERSION_ID}-unstable`, skip missing files. `50-qubes.ks` +8/-1.
   - For: one file, no error line on devel.
   - Against: two places keep importing keys, each with its own list. The loop and the `VERSION_ID` substitution repeat in shell what `ImportRPMKeysTask` does.

B. Make the profile list the only place. In `qubesos.conf` list the three keys dom0's repository files name (`fedora-41-primary`, `qubes-$releasever-primary`, `qubes-$releasever-unstable`); delete `50-qubes.ks` and its `Source8:` and `cp` entries in `anaconda.spec.in`. About +3/-8 in 3 files.
   - For: one owner, Anaconda's own mechanism, one file less. The same commit serves main (devel) and release4.3.
   - Against: on a devel install `RPM-GPG-KEY-qubes-devel-unstable` doesn't exist yet, so Anaconda logs "Failed to import the GPG key." once and goes on (the task only logs). A devel install no longer gets the 4.3 release key; the devel repository is signed with the devel key (18 of 4283 packages sampled, all key `1cbe626c`).

C. Leave the installer alone, rely on `qubes-release` shipping only this release's keys (our QubesOS/qubes-qubes-release#38), and close #42.
   - For: no installer change; #8632 was fixed that way (qubes-release b2387d6).
   - Against: the glob stays. Twice since then a key file added to `qubes-release` for another purpose became trusted by new installs (1d1a67f "needed here only when building installation image", eb9fde6 devel key). That is how #8632 came back.

## Which one the maintainers would prefer: B

- marmarek keeps the key paths in `qubesos.conf` (7960cc5 "Update dom0 GPG key paths").
- He replaced a post-script by Anaconda's own mechanism and deleted the script, leaving the `Source` number gap (9dc9cf4 "Install kernel-latest package via "requirements" instead of post-script": "This way it's properly included in the installation progress").
- Repository guide: Qubes-only settings live in `qubesos.conf`; reviewers reject duplicated logic (core-admin#999, "the amount of duplication").

## Must keep working, and how each is checked

1. R4.3 install: Fedora 41, Qubes 4.3 release and 4.3 unstable keys present, nothing else (full install of the R4.3.2 ISO in KVM: stock, PR build, base build).
2. The other post-scripts still run: hostname, systemd presets, template packages copied (same runs).
3. Devel install gets the devel key (the real `ImportRPMKeysTask` with the profile against a root that has main's `qubes-release`, in a Fedora 41 container; a devel ISO install if lab capacity allows).
4. First boot installs templates without dom0's RPM keys: `qvm-template install --nogpgcheck` (qubes-anaconda-addon `service/tasks.py:158`); source only.

## Tests

No unit tests in this repository; CI builds the RPM. So: full `rpmbuild -ba` in a Fedora 41 container (base and branch), upstream `test_profile.py` with the Qubes profile, the container run of item 3 in three arms (base, branch, reverted), then the installs of item 1.

## Left out

`0001-profile-add-Qubes-OS.patch` (the spec overwrites its copy of the profile), renumbering `Source9`, anything in `qubes-release`, version or changelog bumps.

## Choice

B, unless the council shows a maintainer preference for another option.

## Decision after the council's plan round (14 Dec)

B. All three critics chose it; the answers to their points are in round-1/RESPONSES.md.

- Diff: `qubesos.conf` names `fedora-41-primary`, `qubes-$releasever-primary` and `qubes-$releasever-unstable`; `50-qubes.ks` and its `Source8`/`cp` entries go. `Source1` is the only installed copy of the profile (`data/profile.d/Makefile.am` doesn't list it).
- Three keys, not two: fresh installs have the unstable key today, `--enablerepo=qubes-dom0-unstable` needs it in dom0's RPM database until core-admin-linux#254 lands, and qubes-release's `%posttrans` imports it.
- `$releasever`, not literals: these are the names in `qubes-dom0.repo`, and main's devel builds need the devel host key. A devel install logs one failed import until a devel unstable key file exists.
- Layers: #254 changes which keys `qubes-receive-updates` checks against, qubes-release#38 cleans existing installs, this PR decides which keys a new install's RPM database gets. Commit trailer: bare `QubesOS/qubes-issues#11404`.
- Proof: container run of the real task plus the packaged post-script on the built RPM (base, branch; the reverted tree equals main's tree); R4.3.2 installs in KVM with the stage-2 image respun from the built RPMs (stock, branch, pre-patch build): exact key set, `packaging.log`, the two receive-updates commands on a devel-signed and an R4.3-signed package, qvm-template's `verify_rpm()` on the copied Whonix template, hostname, default target, template packages. A devel ISO install if a KVM host has room. Initial setup is not run.
