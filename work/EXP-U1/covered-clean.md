# EXP-U1: what was checked and held up, and what was not checked

Versions are the ones installed on the bare-metal Qubes OS 4.3.2 host (queried read-only, 12 Dec 2026):
qubes-core-dom0-linux 4.3.26 (`261db2ec539d`), qubes-core-admin-client 4.3.36 (`57a4b6c6baff`),
qubes-rpm-oxide 0.2.9 (`7d453a288966`), qubes-mgmt-salt-dom0-update 4.3.5 (`0d17a8385d43`),
rpm 4.20.1 (`c8dc5ea575a2`), rpm-sequoia 1.7.0, dnf5 / libdnf5 <public-ip> (`043c5d1152a5`),
createrepo_c 1.2.0 (`7085e047dc9f`), libsolv 0.7.35, librepo 1.20.0, libarchive 3.7.4, tar 1.35.

Each entry says how it was checked: "run" means the real shipped binaries were executed in a Fedora 41
container with those package versions; "read" means source reading only.

## Held up

### 1. createrepo_c never sees an unverified RPM (read, and run as part of E5)

The lane brief assumed dom0 runs `createrepo_c` on unverified RPMs. In 4.3.26 it does not.
`qubes-receive-updates`:

- line 64: only the UpdateVM may call;
- lines 69-72: the old `rpm/` and `repodata/` directories are removed first;
- line 86: files are unpacked into a fresh `/var/tmp/qubes-updates-tmp*.UNTRUSTED` directory by
  `qfile-dom0-unpacker --only-regular-files` (chroot into that directory, `qfile-dom0-unpacker.c:74`);
- line 89: file names must match `\A[A-Za-z0-9][A-Za-z0-9._+^~-]{0,255}\.rpm\Z`; line 100: `lstat` must
  say regular file;
- line 105: `rpmcanon --allow-old-pkgs` writes a re-built copy into `updates/rpm/` only after the header
  signature and payload digest verified; line 112: `rpmkeys -K` with `_pkgverify_level all` re-checks it;
- line 129: any failure calls `dom0updates_fatal`, which removes the whole `rpm/` directory and exits;
- line 135: `createrepo_c` runs only after every file passed.

So `createrepo_c`, `libsolv` and `dnf5` in dom0 parse only packages signed by a key in dom0's keyring.
A parser bug there needs a maliciously built package with a valid signature. See finding 01 for which
keys that is. No fuzzing of `createrepo_c` was done (see "Not checked").

### 2. rpmcanon + rpmkeys accept only the signed content (run, E4)

31,500 mutations (bit flips, byte and 32-bit overwrites, inserts, deletes, truncation, appended
data, duplicated regions; 4 seeds, 2 packages, one Qubes-signed and one Fedora-signed) were pushed through
the exact dom0 pipeline. Logs: `work/e4-fuzz-seed{1,2,3,4}.log`, `work/e4-diffcheck.log`; totals
computed from the logs by `work/totals.py` (`work/e4-totals.log`).

- Main header mutations: 0 accepted of 8,084. Payload mutations: 0 accepted of 7,874.
- Lead mutations: 233 accepted of 7,749; every output was byte-identical to the canonical form,
  because `rpmcanon` rewrites the lead and signature header (`rpm-writer/src/lib.rs:218-267`).
- Signature header mutations: 8 accepted of 7,793. Two of them gave an output that differs from the
  canonical one in a single byte. That byte is the OpenPGP "left 16 bits of the hash" field inside the
  signature packet. It is not covered by the signature and is only a quick check. Main header and
  payload were byte-identical in both cases. No security impact: the installed content is unchanged.
- No crash, panic or hang; `rpmkeys` never rejected something `rpmcanon` accepted.

By reading: the header signature is verified over the raw main-header bytes before the header is parsed
(`rpm-parser/src/verify/mod.rs:113`, parse at 135); the payload digest comes from the signed header
(137-144); the whole rest of the stream is hashed to EOF (180), so trailing data fails the digest.
Output goes to an `O_TMPFILE` and is linked into place only on success (`rpmcanon.rs:125`, `203`).

The mutations are random, not coverage-guided, so this is a sanity check of the invariant, not a proof.

### 3. Swapping files after dnf's confirmation prompt fails closed (run, E1)

The tracker's `verification/adversarial-review/04-cross-software-interactions.md` item 10 says a second
`qubes.ReceiveUpdates` call can substitute packages after the user confirmed. With dnf5 <public-ip> this
did not work in the test. dnf5 copies each package from the `file://` repository into its cache and
compares it with the checksum from the repodata it loaded before the prompt (`work/e1-swap.log`):

| Case | Result |
|---|---|
| A: no swap (control) | upgrade installed |
| B: file replaced by an older signed build, old repodata | `checksum doesn't match`, nothing installed |
| C: same, repodata regenerated too | `checksum doesn't match`, nothing installed |
| D: file replaced by a different signed package | `checksum doesn't match`, nothing installed |

What remains of item 10: a second call can make a running update fail, and a swap before dnf loads the
repodata is not a race at all (the UpdateVM chooses the package set anyway). The Xen major-upgrade
warning in `qubes-dom0-update` (lines 360-392) reads file names, which the UpdateVM controls; the
warning is a convenience, not a security check.

### 4. Fedora's key cannot replace Qubes-signed dom0 packages today (run, E3)

dom0 trusts the Fedora 41 key, and 55 of the 124 Qubes-signed package names installed in dom0 also
exist in Fedora 41. For none of them does a Fedora build (fedora, updates, updates-testing on
12 Dec 2026) have a higher epoch-version-release, so `dnf upgrade` would not pick one
(`work/e3.log`). Most are protected by an epoch (`1000:` kernel, grub2, libvirt, anaconda; `2001:` xen).
Eleven have epoch 0 and rely on version or release only: `initial-setup`, `initial-setup-gui`,
`initial-setup-gui-wayland-generic`, `python3-gbulb`, `salt`, `salt-minion`, `xfce4-screensaver`,
`xfdesktop`, `xorg-x11-drv-libinput`, `xorg-x11-server-Xorg`, `xorg-x11-server-common`. Whether
Fedora 41 still receives updates was not checked.
This covers same-name upgrades only. `Obsoletes:` in Fedora packages against Qubes packages was not
checked.

### 5. qvm-template: nothing is extracted before the signature check (read)

`qvm_template.py`:

- download: the stream from the UpdateVM goes into `rpmcanon` with a temporary keyring holding only the
  repository's key (713-726); the result is written to `*.rpm.UNTRUSTED` and checked again by
  `verify_rpm` (799-812, `_pkgverify_level all`) before the rename (1041);
- `verify_rpm` reads the header with `hdrFromFdno` only after the signature check (819-820) and requires
  the package name to equal the requested template (822);
- `rpm2archive | tar` (841-849) runs after that, on the verified file, and extracts only members under
  `./var/lib/qubes/vm-templates/<name>/`;
- names from the UpdateVM's search output are checked against `name_re` (626-659).

So `rpm2archive`, `libarchive` and `tar` in dom0 handle unsigned input only with `--nogpgcheck` on a
local file, which is the user's own choice. The known weak point is that the repository name, and with
it the key, comes from the UpdateVM; that is already in the tracker (advisory 25, H08-01) and was not
re-reported.

### 6. `qubes-dom0-update` argument handling (read)

Options are sent to the UpdateVM, not the other way round. The command line for the UpdateVM is built
with single-quote escaping (line 318) and nothing from the UpdateVM's output is evaluated in dom0:
output goes through `qvm-run --filter-escape-chars` (320) and only the exit code is used (335-346).
`--action=` is passed to dom0's `dnf` as one word (397, 411).

## Not checked (still unknown)

- No ASAN/UBSAN harness was built for `createrepo_c`, `librpm`, `rpm-sequoia`, `libsolv`, `libdnf5`,
  `rpm2archive`/`libarchive` or `tar`. Because of point 1 and point 5 these parse signed packages only,
  so their priority dropped, but memory-safety bugs reachable with a signed package were not looked for.
- `librpm` header parsing inside `rpmkeys -K` and `hdrFromFdno`, `rpm-sequoia` OpenPGP parsing, and
  delta RPMs (`drpm` 0.5.2 is installed) were not audited.
- `qubes-vm-update` (`vmupdate/`): only `qube_connection.py` was read. `update_manager.py`,
  `vmupdate.py` and the agent were not.
- `qubes-mgmt-salt-dom0-update`: only `_call_yum`, `_sanitize_output` and `list_upgrades` were read.
- `qvm-template-postprocess` (root.img import, `template.conf` parsing) was not read beyond a grep.
- The UpdateVM side (`qubes-download-dom0-updates.sh`, `qvm-template-repo-query`) was not audited.
- Proxy handling and `qubes.repos.*` services were not looked at.
- Nothing was run end to end through a real UpdateVM on a Qubes host. Live work was read-only queries
  and one read-only signature check on the bare-metal host.
- No independent adversarial review (second model) has looked at the two findings.
