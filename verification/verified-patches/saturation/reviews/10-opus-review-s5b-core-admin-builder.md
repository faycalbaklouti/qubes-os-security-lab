# Lane S5b patches: verification report

Date: 4 December 2026. Directory: `/srv/qubes-lab/runs/saturation-20261204/verify-opus-s5b/` (below: `V/`).
Scope: the 14 patches in `lane-s5b/patches/` (9 repositories), the earlier session's checks in `V/logs` and `V/tests`, and new checks in `V/recheck/`.

## Summary

Two patches break existing functionality. Both have a small fix in `V/fixes/`, proven to fail before the fix and pass after it. Everything else checked out. One patch (qubes-fwupd) only applies on top of another patch set. Some statements in `lane-s5b/findings.md` need correcting (see "Corrections").

| Rank | Repository / patch | Result | Plain-English effect | Fix |
|---|---|---|---|---|
| 1 | `qubes-core-admin-linux` (main + release4.3), commit 1 (`qfile-dom0-unpacker` limits) | **Regression** | `qvm-backup-restore --ignore-size-limit` stops working for backups stored in a qube (USB drive, NAS qube). The restore tool itself tells users to use this option when the size check fails. | `fixes/qubes-core-admin-linux-s5b-unpacker-allow-zero-limits.diff` + `fixes/lane-tests-test_qubes_core_admin_linux_s5b.py.diff` |
| 2 | `qubes-builder-debian` (main), `http` → `https` for deb.qubes-os.org | **Regression** | Debian package builds with pbuilder fail whenever they need a package from the Qubes repository: the build chroot has no CA certificates, so apt cannot use HTTPS. | `fixes/qubes-builder-debian-s5b-pbuilder-ca-certificates.diff` |
| 3 | `qubes-fwupd` (main) | Works, but **not standalone** | The patch only applies after `tracker/patches/verified/frontiers/qubes-fwupd-main.patch` (10 commits). Together they apply cleanly and the tests pass. | None needed; submit after/with the tracker stack |
| 4 | `qubes-core-admin` (main + release4.3) | No regression found | PCI boolean options now fail closed; live PCI detach no longer crashes; feature checks run before storing. | – |
| 5 | `qubes-core-admin-client` (main + release4.3) | No regression found | Backup restore keeps 4.3 device modes and identities. Bonus: `qvm-console` now also works for `@dispvm:…` and `uuid:…` targets, which are broken today. | – |
| 6 | `qubes-rpm-oxide` (main) | No regression found | No panic on a malformed RPM name. `rpmcanon … /dev/null` now works, and as root it no longer replaces `/dev/null` with a file. | – |
| 7 | `qubes-builder-rpm` (main) | No regression found | The stricter signature check gives the right answer on rpm 4.18, 4.20 and 6.0. | – |
| 8 | `qubes-infrastructure` (main) | No regression found | The new GitHub host key is GitHub's current key, checked against GitHub's live API. | – |
| 9 | `qubes-repo-templates` (main + release4.3) | No regression found | On main, the RPM half of the fix lives in the tracker patch; s5b adds the Arch half. | – |

All 13 tested bases are identical to today's upstream heads: `git ls-remote` against `github.com/QubesOS` for main and release4.3 of every repository listed above.

### How things were checked (evidence types)

- **Real code in containers** on the AWS host: compiled binaries, real socat, real rpm, real pbuilder/apt. This is not a live Qubes system.
- **Test-harness runs**: the upstream qubesadmin backup-restore test machinery, and the real qubesd Admin API handlers with libvirt mocked.
- **Upstream unit test suites**: before vs after each patch.
- **Source reading only** is labelled as such where it appears.
- **No live Qubes dom0 was used.** Package freshness of the live 4.3.2 lab was not checked. Nothing here is a live Qubes reproduction.
- **Host:** `ssh aws` resolves to `<aws-lab-ip>` (`<aws-ec2-id>`, m8i.4xlarge, Ubuntu 24.04.5). That is not the instance named in `AGENTS.md` (`<aws-prev-lab-ip>`); it is also not the protected g7.2xlarge.
- **Patch integrity:** `lane-s5b/patches/SHA256SUMS.txt` verifies 14/14. `V/lane-snapshot/patches` is byte-identical to the lane copy.

---

## Regression 1: `qfile-dom0-unpacker` rejects limit `0`, which means "no limit"

**What breaks.** The s5b patch makes `qfile-dom0-unpacker` exit with `Invalid UPDATES_MAX_BYTES value: 0` when a limit is `0`. In libqubes-rpc-filecopy, `0` means "no limit" (`qrexec-lib/unpack.c` checks `bytes_limit && …` / `files_limit && …` at lines 223, 225, 304, 379).

`qvm-backup-restore --ignore-size-limit` relies on that:
- It sets `UPDATES_MAX_BYTES=0` and `UPDATES_MAX_FILES=0` (`qubesadmin/backup/restore.py` main 1490–1492, release4.3 1465–1467).
- For a backup stored in a qube, it runs `/usr/libexec/qubes/qfile-dom0-unpacker <uid> <tmpdir> -v -w 524288000` with those variables (main 1062–1069 and 1089–1090; release4.3 1050 and 1074–1075).
- The restore tool's own error message tells users to use this option (main `restore.py:1599`, release4.3 `:1573`).

**Who is affected.** Anyone restoring a backup kept in a qube with `--ignore-size-limit`, on both main and release4.3. Normal restores, and dom0 updates (`qubes-receive-updates`), still work.

**Proof** (`recheck/unpacker/run.log`):
- The original, s5b and fixed `qfile-dom0-unpacker.c` were compiled with `-Wall -Wextra -Werror -fsanitize=address,undefined`; all three build cleanly.
- They were linked against libqubes-rpc-filecopy built from current `qubes-linux-utils` (a760ba7).
- Each was run as root in a Fedora 41 container, standing in for the SUID-root run, on a real filecopy stream. Arguments and environment were copied from the callers' source code.

| Case | original | s5b | s5b + fix |
|---|---|---|---|
| T1 dom0 update style (`--only-regular-files`, no limits) | rc 0 | rc 0 | rc 0 |
| **T2 `--ignore-size-limit` restore (`UPDATES_MAX_BYTES=0 UPDATES_MAX_FILES=0 … -v -w 524288000`)** | **rc 0** | **rc 1 `Invalid UPDATES_MAX_BYTES value: 0`** | **rc 0** |
| T3 normal restore limits | rc 0 | rc 0 | rc 0 |
| T4 limit 10 bytes, 1000-byte file (limit enforced) | rc 122 | rc 122 | rc 122 |
| T5 `UPDATES_MAX_BYTES=-1` | rc 0 (wraps to huge) | rc 1 | rc 1 |
| T6 `UPDATES_MAX_FILES=12abc` | rc 0 | rc 1 | rc 1 |
| T7 user `nosuchuser` | rc 0, **file owned by uid 0** | rc 1 | rc 1 |
| T8 user `""` | rc 0, **file owned by uid 0** | rc 1 | rc 1 |
| T9 user `user` | rc 0 (uid 1000) | rc 0 | rc 0 |

So the fix keeps every s5b hardening (T5–T8) and restores T2. T7/T8 also confirm the original finding at binary level.

**The fix** (`fixes/qubes-core-admin-linux-s5b-unpacker-allow-zero-limits.diff`, a follow-up commit on top of the s5b commits):
- `0` is accepted again; negative, non-numeric and out-of-range values are still rejected.
- The same diff applies to main (commit `3cf6863` in `recheck/repos/qubes-core-admin-linux`, branch `s5b-fix`) and release4.3 (`25595c4`), giving an identical result.
- Rejecting `0` never added protection: callers in the `qubes` group can always ask for "no limit" with `0`.

**The lane's own test encodes the bug.** `tests/test_qubes_core_admin_linux_s5b.py` (lines 129–134) asserts that `0` must be rejected. `fixes/lane-tests-test_qubes_core_admin_linux_s5b.py.diff` changes it to expect `0` to be accepted and passed through as "no limit" (`bytes=0 files=0`):
- Updated test on s5b: fails on main and release4.3 with `Invalid UPDATES_MAX_BYTES value: 0`.
- Updated test on s5b + fix: passes on both.
- Original lane test on s5b + fix: fails with `UPDATES_MAX_BYTES='0' accepted`, i.e. it would block the fix.

**How a maintainer can check a build.** On a dom0 with the s5b build, this prints `Invalid UPDATES_MAX_BYTES value: 0`. With the original or fixed build it does not; it then complains about the empty input instead.

```
UPDATES_MAX_BYTES=0 UPDATES_MAX_FILES=0 /usr/libexec/qubes/qfile-dom0-unpacker "$(id -u)" /var/tmp/unpack-check -v < /dev/null; echo "rc=$?"
```

---

## Regression 2: pbuilder builds cannot reach `https://deb.qubes-os.org`

**What breaks.** `Makefile-pbuilder.debian` now passes `https://deb.qubes-os.org/...` to `pbuilder build --othermirror`.

- The pbuilder base chroot is made with `debootstrap --variant=buildd`, which does not install `ca-certificates`.
- `pbuilderrc` sets no `EXTRAPACKAGES`, and pbuilder does not add the package on its own. This was checked in pbuilder 0.231 and in the newest Debian pbuilder, 0.231.3.
- apt then fails certificate verification, only warns, and continues. Any build that needs a package from the Qubes repository fails.

**Proof** (`recheck/pbuilder/run.out`, `log-*.txt`): a real pbuilder 0.231.1 / debootstrap 1.0.141 / apt 3.0.4 run in a privileged Debian 13 container.
- It used the Qubes `pbuilderrc`, hooks and keys from each variant, replaying the Makefile's `pbuilder create/update/build` command lines.
- The probe package build-depends on `libqubes-rpc-filecopy-dev` 4.3.19+deb13u1, which only deb.qubes-os.org provides.

| Build | Mirror | Result |
|---|---|---|
| A: original builder | `http://` | rc 0, package built |
| **B: s5b** | `https://` | **rc 1**: `SSL connection failed: error:0A000086:SSL routines::certificate verify failed` → `E: pbuilder-satisfydepends failed.` |
| C: s5b + fix, existing base after `pbuilder update` | `https://` | rc 0; `ca-certificates.crt` now in `base.tgz` |
| D: s5b + fix, fresh `pbuilder create` | `https://` | rc 0 |

The `.deb` listed under B in `run.out` is the leftover from build A: both builds share one results directory, and the file is timestamped 16:28:02, before build A's log closed (16:28:02.6). Build B ran after that and failed (rc 1; its log ends at 16:28:16).

**The fix** (`fixes/qubes-builder-debian-s5b-pbuilder-ca-certificates.diff`, commit `7e71678` in `recheck/repos/qubes-builder-debian`, branch `s5b-fix`):
- It sets `EXTRAPACKAGES="ca-certificates"` in `pbuilderrc`.
- `.prepared_pbuilder` depends on `pbuilderrc`, so existing builders run `pbuilder update`, which installs it (build C).
- The diff applies with `git am` on a fresh clone after the lane patch.
- The fixed `pbuilderrc` passes `bash -n`, and the lane's builder-debian test still passes.
- An alternative is to drop the `https` hunk (the repository metadata is GPG-signed either way); the fix keeps HTTPS.

**How to check a builder:**

```
grep -n '^EXTRAPACKAGES' pbuilderrc
tar -tzf "$CHROOT_DIR/pbuilder/base.tgz" | grep -c '^\./etc/ssl/certs/ca-certificates.crt$'
```

The first should print `EXTRAPACKAGES="ca-certificates"`. The second should print `1` after the next `make … dist-prepare-chroot`.

---

## qubes-fwupd: works, but depends on another patch set

- `qubes-fwupd-s5b-main.patch` does **not** apply to qubes-fwupd main (78180e9) on its own. `debian-pkg/debian/patches/series` fails, because the patch expects `Patch12`–`Patch20` from `tracker/patches/verified/frontiers/qubes-fwupd-main.patch` (10 commits).
- The `series-compose.log` failures ("trailing whitespace") are a false positive of `git am --whitespace=error` on patch-inside-patch files. The 3 flagged lines are blank context lines inside the nested patches 0022/0023, and the tracker's own fwupd patch trips it the same way. That noise hid the real dependency.

Verified composition (`recheck/fwupd/`):
- Tracker stack + s5b apply with plain `git am`, giving `Patch21`–`Patch23` and matching `series` lines in order.
- The pristine `fwupd-2.0.16.tar.xz` has a good signature from the key pinned in the repo's `hughsie.pub` (`163E B501 1922 5DB3 DF8F 49EA 17AC BA8D FA97 0E17`).
- All spec patches apply in `%autosetup -p1` order: 19/19 for the tracker stack, 22/22 with s5b.
- Upstream `contrib/qubes` unit tests: tracker stack alone ran 27 tests with 1 error (the Heads tests cannot import `imp` on Python 3.12); with s5b, 34 ran OK (18 skipped: need Qubes OS).
- The lane's 3 fwupd tests: 3 failed → 3 passed.
- The Heads `--device` default is `x230`. The fixture's real-format ID `com.3mdeb.heads.x230.firmware` still matches, and prefixes such as `x23` no longer do. Real LVFS Heads metadata was not fetched.

---

## Patches with no regression found

### qubes-core-admin (main + release4.3)

- **Upstream suites:** 0 tests changed from pass to fail (974 tests on main, 783 on release4.3). With corrected test metadata (see "Earlier logs"), main gives 865 passed / 31 failed and release4.3 gives 556 passed / 150 failed, identical before and after s5b. In the modules s5b touches, 223 (main) and 159 (release4.3) tests really ran and passed. The 66 skipped need real LVM/ZFS pools; the 3 release4.3 failures already fail before the patch.
- **`qubes/tests/devices.py`**, the only upstream coverage of the reordered `DeviceCollection.assign()`, passes in full before and after: 51/51 main, 46/46 release4.3.
- **The 25 "NEW-NOT-PASSING" tests in `logs/junit-diff.txt` (`ca-r43-stack`) are not caused by s5b.** They are the tracker's 11318/11319/11317c tests. They fail the same way without s5b (25) and with s5b (25) in the full release4.3 suite (`cleanup_gc` teardown), and pass in isolation (25/25 both).
- **PCI end-to-end logs** (`logs/e2e-pci-*`) are valid at harness level: real Admin API handlers and real templates, libvirt mocked. Live attach could not be driven through the API in that harness (main: `pci devices cannot be attached manually.`), so live-attach evidence is handler-level only.
- **The Salt path in the finding is real.** In `qubes-mgmt-salt-dom0-qvm` v4.4.0, `_modules/ext_module_qvm.py:969–971`, `pci_strictreset: true` sends `no-strict-reset='False'`, which the old template turned into `nostrictreset="yes"`.
- **Default installs are not affected.** Qubes' own states only use `pci_strictreset: false` (`qvm/sys-usb.sls:63,90`, `qvm/sys-audio.sls:24,70`), which renders the same before and after the fix. The fail-open case needs an admin-written `true` / `=False` option, consistent with the non-QSB classification.
- **Behavior changes to mention upstream:**
  1. PCI options other than `no-strict-reset` / `permissive`, or non-boolean values, are now refused on assign, live attach and assignment-mode change. VM start is not affected, because `xen.xml` renders stored options without that check. No code in the audited repositories uses other PCI option names.
  2. In `assign()`, the `device-pre-assign` handlers now run before the assignment is stored, the same order `update_assignment()` already uses. The three out-of-tree handlers (mic, USB, webcam) only look at `options`. Source reading only: there is now an `await` between the duplicate check and the store, so two identical concurrent Assign calls could in theory both pass; not tested, admin-only API.

### qubes-core-admin-client (main + release4.3)

**Backup restore end-to-end**, now on both branches (`recheck/restore43/*.log`, upstream v4 restore machinery, `ENABLE_SLOW_TESTS=1`, only the s5b test selected). What the client sends to qubesd:

| Backup entry (4.3 format) | main before | release4.3 before | after (both) |
|---|---|---|---|
| block `sda`, `ask-to-attach`, pinned identity | `required`, identity `*` | `required`, identity `*` | `ask-to-attach`, identity kept |
| PCI `00_14.0`, `required`, pinned identity | identity `*` | identity `*` | identity kept |
| USB `2-1`, `ask-to-attach` | `required`, identity `*` | **refused by client** (`Only pci and block devices can be assigned as required.`), assignment lost | `ask-to-attach`, identity kept |
| two USB `auto-attach` entries on any port (YubiKey, Logitech) | merged into one `port=* device=*` `required` request (any USB device) | refused by client, lost | both kept, `auto-attach`, identities kept |
| backup refers to a missing backend qube (`sys-usb`) | – | `restore_do()` crashes with `KeyError('sys-usb')` | error logged, restore continues |

- **Intended behavior change:** restored assignments keep identity pinning. On different hardware, a pinned PCI device that does not match will not be attached, instead of silently attaching whatever sits at that address. Worth a release-note line.
- **`qvm-console` with real socat** 1.7.4.4 (Debian 12), 1.8.0.0 (Ubuntu) and 1.8.0.3 (Fedora 41) (`recheck/socat/run.log`): the patched script calls `qrexec-client-vm -- <target> admin.vm.Console` correctly for `work-vm`, `@dispvm:work-dvm` and `uuid:…`. The lane's test used a fake socat; this uses the real one.
- **New finding, no security impact:** the original script fails for any target containing `:`. socat reports `E EXEC: wrong number of parameters (2 instead of 1)`, so `qvm-console @dispvm:…` / `uuid:…` are broken today, and the patch fixes this.
- **Minor, source reading only:** `qvm-backup` now calls `fchmod()` on the profile file. If an existing profile is owned by another user but group-writable, this now fails with EPERM, where the old code overwrote it. Rare.
- **Upstream suites:** the earlier junit diff showed 0 pass→fail. The slow-test run (still going, see "Disclosure") differs between main-pre and main-s5b only in `test_300_r4_no_space`, and that difference was caused by my concurrent test run, not by s5b.

### qubes-rpm-oxide (main)

- `cargo test --all-features` on s5b: 61 passed, 0 failed. The lane's "71" included the 7-commit frontier stack.
- The UTF-8 test panics before the patch (`package.rs:70:31`) and passes after. Lead names are limited to an ASCII allowlist (`lead.rs:125–142`), so the remaining `.expect()` cannot panic.
- One pre-patch test failure in `recheck/rpm/test-pre-s5b.log` (`rpmcanon … No such file or directory`) is my mistake: the binary needs `--features bin`. It is not counted.
- `rpmcanon` with a really trusted Fedora 41 key and `fedora-repos-41-3.noarch.rpm` (`recheck/rpm/devnull.log`):
  - Normal user, output `/dev/null`: before rc 1 `Permission denied`; after rc 0.
  - Normal output file: identical bytes before and after (sha256 `b9c46214b54038ca…`).
  - Corrupted package: rejected by both, nothing left behind.
  - Empty keyring: after the patch fails closed with `No key available!`. The first "R4 no trusted key" lines in that log came from a broken database setup and are superseded by the "R4 empty keyring" lines.
- **New observation, no security impact demonstrated:** before the patch, `rpmcanon` run as root with output `/dev/null`, on a tmpfs `/dev` where `/dev/null` is a plain device node (as in build chroots), **replaced `/dev/null` with a 5,737-byte regular file**. After the patch `/dev/null` stays character device 1:3. In a normal podman container `/dev/null` is a bind mount, and the old code fails with `EBUSY` instead.
- The real callers (`qubes-receive-updates`, `qvm-template`) write to regular files and are unaffected.

### qubes-builder-rpm (main)

- The new exact check `-: digests signatures OK` (`LC_ALL=C rpmkeys … --checksig - < file`) gives the right answer on rpm 4.18.2, 4.20.1 and 6.0.2 (`recheck/rpmkeys/run.log`). It accepts only signed + trusted packages, and rejects untrusted, unsigned (`rpmsign --delsign`) and corrupted ones. The verdicts match the old check in the C locale.
- `$localdir` is the script's `$PWD`, so sources still land in the same place.
- `verifyPackages` is defined but not called anywhere in this repository.

### qubes-infrastructure (main)

- The new key is `SHA256:uNiVztksCsDhcc0u9e8BujQXVUpKZIDTMczCvj3tD2s` (RSA 3072). It is listed by `https://api.github.com/meta` today.
- The removed key is `SHA256:nThbg6kXUpJWGl7E1IGOCspRomTxdCARLviKw6E5SY8` (RSA 2048, revoked 2023). It is not listed.
- The patch replaces the only two copies: `build2-vm.sls:223`, `logs-vm.sls:55`.

### qubes-repo-templates (main + release4.3)

- The Arch `backup=` path matches the installed file (`repos/Makefile:4`).
- On main, `%config(noreplace)` for the RPM comes from `tracker/patches/qubes-repo-templates.patch`, not from s5b; they compose cleanly. The release4.3 s5b patch contains both parts.

---

## Corrections to `lane-s5b/findings.md`

1. **S5B-CAL-01:** the patch breaks `qvm-backup-restore --ignore-size-limit` for backups in a qube. It must ship with the fix above, and the lane test must change.
2. **S5B-BLDDEB-01:** the HTTPS change breaks pbuilder builds that need Qubes packages. It must ship with the fix above.
3. **S5B-CAC-01:** main and release4.3 are swapped for USB.
   - On **release4.3**, the client refuses `required` USB, so USB assignments are **dropped** (error logged), not escalated.
   - On **main**, the client sends `required` + `*` USB requests and merges the wildcard-port entries.
   - On **both** branches, `ask-to-attach` block devices become `required` with identity `*`. This is the main real effect.
4. **S5B-FWUPD-01..03:** the patch needs the tracker fwupd stack first. The `--whitespace=error` failure is a false positive.
5. **S5B-INFRA-01:** the lines are `build2-vm.sls:223` and `logs-vm.sls:55`, not 177/53.
6. **S5B-RPMOXIDE:** the patch alone gives 61 passing tests; 71 included the frontier stack.
7. **General:** the s5b patches add no tests to the upstream test folders (`qubes/tests/`, `qubesadmin/tests/`, …), and upstream maintainers will expect them. The lane's external tests should be ported in-tree.

## How to read the earlier session's logs

- `logs/pbuilder-https-regression.log`: right conclusion. It used plain debootstrap + apt; the real-pbuilder run above confirms it and tests the fix.
- `logs/e2e-pci-*`: valid harness evidence (see core-admin). The first two `e2e-ca-r43` blocks in `e2e-pci-server.log` (`no attribute 'TestApp'`) are harness errors, fixed in the later blocks.
- `logs/e2e-restore-43-*`: the `====` lines are the real data. The "Unexpected call"/AssertionError blocks come from **inherited upstream tests** running against the swapped fixture, because the test class inherits every upstream test. Run it with `-k test_s5b_restore_43_device_assignments` and `ENABLE_SLOW_TESTS=1`, as in `recheck/restore43/`.
- `logs/junit-diff.txt`: weaker than it looks. `V/pymeta` was generated without `QUBES_TEST`, so the `testclass` device entry point is missing and all of `qubes/tests/devices.py` failed before and after. Corrected metadata is in `recheck/pymeta/`, and corrected results in `recheck/ca-full-*`.
- `logs/series-compose.log`: apart from fwupd (above), the FAIL lines are tracker patches that do not apply on release4.3, or that conflict with the cherry-picked client patches on main. None of them is an s5b problem; s5b applies on top of `tracker/.../qubes-core-admin-client.patch` alone.
- `logs/client-suites.log` is empty because its job never finished. It was started at 15:51 and is still running as an orphan (PID 4054658). It writes `logs/junit/cac-*.{txt,xml}`, and so far main-pre and main-s5b are done. I did not stop it.

## Disclosure (side effects of this check)

- My restore runs at 16:41:59–16:42:17 used the default `HOME`, so they created and deleted `/home/ubuntu/test-backup`. At the same time, the orphaned job was running `test_300_r4_no_space` for `cac-main-s5b` (16:37:30–16:43:35).
  - That caused its failure (`FileNotFoundError: '/home/ubuntu/test-backup/backup.bin'`) and teardown error in `logs/junit/cac-main-s5b.xml`.
  - The same test passed the other 3 times in that s5b run, including the `TC_11` instance at 16:24–16:30, with the s5b code.
  - The orphaned job's remaining runs use the same directory, so anyone running these slow tests next to it should set a private `HOME`.
- I stopped my own two re-runs of `test_300` (8.1 GB each; the shared disk reached 95%) and deleted their data. The disk is back at about 34 GB free. Their logs are in `recheck/discarded/` and are not evidence.
- I pulled `docker.io/library/debian:trixie` into root's podman store for the pbuilder run and removed it afterwards. Other container images were only used, not changed.
- `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/` and `V/work/` were only read; all edits happened in clones under `recheck/repos/`. No secrets are present (regex scan of `fixes/` and `recheck/` scripts).

## Reproduce

| Check | Script / command | Where |
|---|---|---|
| unpacker | `git -C /srv/qubes-lab/repos/qubes-linux-utils archive HEAD qrexec-lib \| tar -x -C recheck/unpacker`, then `podman run --rm --network=none -v recheck/unpacker:/work:Z localhost/lane-s4-fc41 bash /work/run.sh` | the script builds the library and the three unpackers |
| pbuilder | `sudo podman run --rm --privileged -v recheck/pbuilder:/work docker.io/library/debian:trixie bash /work/run.sh` | about 10 minutes |
| qvm-console / socat | `bash recheck/socat/run.sh` (plus the container lines in `recheck/persist_evidence.sh`) | – |
| rpmcanon | `recheck/rpm/devnull.sh`, `recheck/rpm/r4r2.sh` (see `recheck/persist_evidence.sh`) | – |
| rpmkeys | `recheck/rpmkeys/check.sh <dir>` | – |
| restore e2e | In a clean export of the client branch: copy `logs/backup-qubes-xml-43-r43-pre.xml` (or `…-missing-backend.xml`) over `qubesadmin/tests/backup/v4-qubes.xml`, copy `tests/test_restore_43_devices.py` in, then run `HOME=<private dir> ENABLE_SLOW_TESTS=1 PYTHONPATH=V/pymeta/qubes-core-admin-client[-r43]:. python3 -m pytest -q -s -k test_s5b_restore_43_device_assignments test_restore_43_devices.py` | logs in `recheck/restore43/` |
| core-admin suites | `recheck/full_ca.sh` | uses `recheck/pymeta/` |
| fix branches | `recheck/repos/<repo>` branches `s5b` and `s5b-fix` | – |

## Files

- `fixes/qubes-core-admin-linux-s5b-unpacker-allow-zero-limits.diff`: main + release4.3, apply after `qubes-core-admin-linux-s5b-*.patch`.
- `fixes/lane-tests-test_qubes_core_admin_linux_s5b.py.diff`: updated lane test; the updated file is `recheck/tests/test_qubes_core_admin_linux_s5b.py`.
- `fixes/qubes-builder-debian-s5b-pbuilder-ca-certificates.diff`: apply after `qubes-builder-debian-s5b-main.patch`.
- Evidence: `recheck/unpacker/run.log`, `recheck/pbuilder/run.out` + `log-*.txt`, `recheck/socat/run.log`, `recheck/rpm/devnull.log` + `test-post-all.log`, `recheck/rpmkeys/run.log`, `recheck/restore43/*.log`, `recheck/fwupd/{unittest,s5btest}-*.txt`, `recheck/ca-full-*.{txt,xml}`, `recheck/ca-iso-*-devices2.txt`, `recheck/ca-r43-cp-*`.
