# Lane S5b: hostile verification report (consolidated)

- **Date:** 4 December 2026
- **Directory:** `/srv/qubes-lab/runs/saturation-20261204/verify-opus-s5b/` (below: `V/`)
- **Scope:** the 14 patch files in `lane-s5b/patches/` (9 repositories), the claims in `lane-s5b/findings.md` and `coverage-ledger.md`, and composition with the verified tracker patches.
- **Earlier report:** a previous session wrote `report.md` here at 17:14 while my connection was down. It is kept unchanged as `report.prev-1714.md`. This report supersedes it. Every point taken from it is either re-verified here or labelled as theirs (see "Reconciliation").

## Bottom line

- **No QSB.** Nothing in lane S5b meets the QSB bar. Every item needs an administrator action, a trusted backup restore, build infrastructure, or code that no caller reaches. The lane's own classification (all `02-outside-threat-model-worth-fixing`) stands.
- **Three patches break something that works today.** Each has a small, tested fix in `V/fixes/`:
  1. `qubes-core-admin-linux`: `qvm-backup-restore --ignore-size-limit` stops working for backups stored in a qube.
  2. `qubes-builder-debian`: pbuilder builds that need packages from deb.qubes-os.org fail.
  3. `qubes-fwupd`: the Debian source package no longer builds (patch files missing from `debian/patches/`).
- **Two fixes are incomplete or slightly wrong.** Both have tested follow-ups:
  - The client-side `subdevices` fix still crashes.
  - The reordered `DeviceCollection.assign()` now hits an internal `assert` on concurrent duplicate calls.
- **Several claims are overstated or partly wrong.** The main code fixes (PCI options, backup restore modes) are confirmed end to end at source level. The corrections are listed under "Severity and threat-model placement" and "Corrections".

## Ranked results

| # | Item | Verdict | Plain-English effect | How it was proven | Fix |
|---|---|---|---|---|---|
| 1 | `qubes-core-admin-linux` commit 1 (unpacker limits) | **REGRESSION** | Restoring a backup kept in a qube with `--ignore-size-limit` fails with `Invalid UPDATES_MAX_BYTES value: 0`. | Caller source (`restore.py` main 1490–1492, 1089–1090; r43 1465–1467, 1074–1075) and the lane's own test, which asserts `0` is rejected. Updated test fails on s5b and passes with the fix, on main and r43. | `fixes/qubes-core-admin-linux-s5b-unpacker-allow-zero-limits.diff` (previous session; re-tested here) |
| 2 | `qubes-builder-debian` http→https | **REGRESSION** | The pbuilder chroot has no CA certificates. apt silently ignores the `https://` Qubes repository, so builds needing Qubes packages fail. | Real `debootstrap --variant=buildd` trixie chroot: `http` gives a signed InRelease (rc 0); `https` gives `certificate verify failed` and the repo is ignored. With `ca-certificates`, `https` works. The previous session also ran real pbuilder (build fails, then passes with the fix). | `fixes/qubes-builder-debian-s5b-pbuilder-ca-certificates.diff` |
| 3 | `qubes-fwupd` packaging | **REGRESSION** | `series` lists `0021`–`0023`, but the files are not in `debian-pkg/debian/patches/`. The Debian build stops. | `dpkg-source --before-build` (3.0 quilt): baseline rc 0; s5b **rc 2** (`cannot read …/debian/patches/0021-…`); with the fix rc 0, 22 patches applied. | `fixes/qubes-fwupd-s5b-debian-patches-fix.patch` |
| 4 | `qubes-core-admin` S5B-CA-02 (PCI options, detach, assign order) | **PASS**, plus 1 defect in the fix | Explicit "false" values for `permissive` / `no-strict-reset` used to *enable* the unsafe setting. This now fails closed. Live PCI detach no longer crashes. | Source-bound end to end: real `qvm-pci` CLI and the real Salt module, then the captured Admin API call, the real qubesd handler, and the real `xen.xml`. Main and r43, pre and post. | Concurrency follow-up: `fixes/qubes-core-admin-s5b-assign-recheck.patch` |
| 5 | `qubes-core-admin-client` S5B-CAC-01 (backup restore) | **PASS**, impact corrected | Restoring a 4.3 backup turned `ask-to-attach` block devices into unprompted `required` ones matching *any* device. It also removed PCI identity pinning, dropped USB assignments, and crashed if a backend qube was missing. | Real 4.3 serializer (`LocalVM.load_extras` + `__xml__`, main = r43 byte-identical), then a real v4 backup archive, then the real `restore_do()`. | – |
| 6 | `qubes-core-admin(-client)` S5B-CA-04 / CAC-04 (`subdevices`) | **PARTIAL** | The client fix still crashes for every real child device. No caller exists anywhere in the audited repos, so there is no user impact. | Client deserializer test: pre `'NoneType' … 'port'`, post `'Port' object has no attribute 'port'`, fix returns `['sys-usb:sda']`. | `fixes/qubes-core-admin-client-s5b-subdevices-fix.patch`, `fixes/qubes-core-admin-s5b-subdevices-fix.patch` |
| 7 | `qubes-rpm-oxide` | **PASS**, downgraded | A malformed RPM name no longer panics (it was fail-closed anyway). `rpmcanon … /dev/null` works for normal users. As root it no longer tries to delete `/dev/null`. | Fedora 41 container (rust 1.91.1, rpm 4.20.1), `RUSTFLAGS="-D warnings" cargo test --all-features`: stack 72/72; base rc 101 (2 lane tests fail). Real Fedora-33-signed RPM verified to `/dev/null`. | – |
| 8 | `qubes-core-admin-client` S5B-CAC-02/03 (`qvm-console`, `qvm-backup`) | **PASS**, downgraded | No shell injection through the target argument, and `@dispvm:` targets now work. The backup profile (which contains the passphrase) is mode 0600. | Real socat 1.8.0.0 and 1.7.4.4; real `qrexec-client-vm` option parsing (`getopt_long "+…"` handles `--`). | – |
| 9 | `qubes-core-admin` S5B-CA-01, CA-03, CA-05 | **PASS**, downgraded | Feature checks now run before storing. Malformed `uuid:` values give the proper error. `revert()` validates revisions. | Lane tests 11 FAIL → 16 PASS (main and r43). Upstream suites show 0 pass→fail. | – |
| 10 | `qubes-fwupd` code (S5B-FWUPD-01..03) | **PASS**, downgraded | Heads board IDs must match exactly, a `.cab` SHA-256 is required, and the download URL/SHA are validated. The Python 3.12 test crash is fixed. | Lane 3 FAIL → 3 PASS. Upstream `contrib/qubes` tests: 27 run with 1 error → 34 OK. RPM `%prep` (`--fuzz=0`) 22/22. | (packaging: row 3) |
| 11 | `qubes-infrastructure` | **PASS**, downgraded | The pinned GitHub RSA key is now GitHub's current key. | Byte-exact match with live `ssh-keyscan` and `api.github.com/meta`. | – |
| 12 | `qubes-builder-rpm` | **PASS** (no security change) | Locale-proof signature checks with identical verdicts. | Real `rpmkeys` 4.20.1 and 6.0.2 on signed, wrong-key, empty-keyring and unsigned packages. | – |
| 13 | `qubes-repo-templates` | **PASS** | User edits to `qubes-templates.repo` (onion URLs, enabled repos) survive upgrades. | Spec/PKGBUILD reading and the lane test (5 FAIL → 5 PASS with the other group-2/3 items). | – |
| 14 | `qubes-core-admin-linux` CAL-02/03 (zvol, microcode) | **PASS** | Defense in depth, and a crash fix that also affects some AMD CPUs. | Lane tests (mocked `zvol_id`/`zfs`; fake cpuinfo), plus source reading. | – |

## Evidence tiers and environment

- **Nothing here is a live Qubes reproduction.** All results are one of:
  - source-bound harness runs (real Qubes code, with libvirt/qubesd I/O mocked),
  - real tools in throwaway containers or chroots (socat, rpm/rpmkeys, dpkg-source, debootstrap/apt, cargo),
  - upstream unit suites run before and after the patches.
- **No dom0 was touched.** Package freshness of the live 4.3.2 lab was **not** verified.
- **Host:** `ssh aws` is `<aws-lab-ip>`, instance `<aws-ec2-id>`, m8i.4xlarge. That is not the instance named in `AGENTS.md` (`<aws-prev-lab-ip>`, `<aws-ec2-id>`). It is also not the protected g7.2xlarge.
- **Code freshness:** `git ls-remote` shows every tested base equals today's upstream head:
  - `qubes-core-admin` main `afb19463` / r43 `16d5a733`
  - `qubes-core-admin-client` `5b0fa85` / `57a4b6c`
  - `qubes-core-admin-linux` `27643ac` / `261db2e`
  - `qubes-rpm-oxide` `7d453a2`, `qubes-fwupd` `78180e9`, `qubes-infrastructure` `e7ba3ca`
  - `qubes-repo-templates` `40d5fc1` / `0dd6655`
  - `qubes-builder-rpm` `0839bbf`, `qubes-builder-debian` `4560d9d`
  - fwupd tag `2.0.16` (`9ec04b7`)
- **Clones:** fresh clones under `V/work/`. `lane-s5b/`, `tracker/` and `repos/` were only read.
- **Patch integrity:** 14/14 SHA-256 sums match `lane-s5b/patches/SHA256SUMS.txt`. A byte-identical snapshot is in `V/lane-snapshot/`.

---

## Regression 1: `qfile-dom0-unpacker` rejects limit `0` ("no limit")

**What breaks**
- s5b's `parse_positive_ull()` exits on `0`.
- In libqubes-rpc-filecopy, `0` means "no limit" (`qrexec-lib/unpack.c:223, 225, 304, 379` use `bytes_limit && …`).
- `qvm-backup-restore --ignore-size-limit` sets `limit_bytes = 0`, `limit_count = '0'` (`qubesadmin/backup/restore.py` main 1490–1492, r43 1465–1467). It exports them as `UPDATES_MAX_BYTES`/`UPDATES_MAX_FILES` (main 1089–1090) to `/usr/libexec/qubes/qfile-dom0-unpacker <uid> <tmpdir> -v -w 524288000` (main 1065–1069) when the backup is read from a qube.
- The tool's own error text tells users to use this option (main `restore.py:1599`).

**Retraction.** In an earlier phase I noted "no caller sets 0". That was wrong: I had only searched `qubes-core-admin-linux`. The previous session found the caller.

**Reproducer**
```
# s5b build: prints "Invalid UPDATES_MAX_BYTES value: 0"; original and fixed builds do not
UPDATES_MAX_BYTES=0 UPDATES_MAX_FILES=0 /usr/libexec/qubes/qfile-dom0-unpacker "$(id -u)" /var/tmp/unpack-check -v < /dev/null; echo "rc=$?"
```

**Verified here** (`tests/lane_test_cal_updated.py`, i.e. the lane test with the `0` case corrected):

| Tree | main | r43 |
|---|---|---|
| s5b | 1 failed, 2 passed | 1 failed, 2 passed |
| s5b + fix | 3 passed | 3 passed |

The fixed file also builds cleanly with `-Wall -Wextra -Werror -fsanitize=address,undefined`. The previous session ran the binaries on a real filecopy stream (`recheck/unpacker/run.log`): original rc 0, s5b rc 1, fix rc 0.

**Surgical fix** (`fixes/qubes-core-admin-linux-s5b-unpacker-allow-zero-limits.diff`; it also renames the helper):
```diff
-    if (errno != 0 || !endptr || *endptr != '\0' || val == 0) {
+    if (errno != 0 || !endptr || *endptr != '\0') {
```
The lane test must change too (`fixes/lane-tests-test_qubes_core_admin_linux_s5b.py.diff`): it currently asserts that `0` is rejected, which encodes the bug.

---

## Regression 2: pbuilder cannot use `https://deb.qubes-os.org`

**What breaks**
- `Makefile-pbuilder.debian` now passes `https://` mirrors to `pbuilder build --othermirror`.
- The base chroot comes from `debootstrap --variant=buildd --force-check-gpg` (`pbuilderrc`). Its trixie package set (123 packages) contains `apt` but **not** `ca-certificates`.
- pbuilder 0.231 does not add the package for https mirrors.

**Reproducer** (`tests/pbuilder_https_regression.sh`, `logs/pbuilder-https-regression.log`; real debootstrap chroot, Qubes r4.3 key in `trusted.gpg.d`):

| Mirror line | `apt-get update` result |
|---|---|
| original `http://deb.qubes-os.org/r4.3/vm trixie main` | `Get: … InRelease`, `Packages` fetched (signature verified) |
| s5b `https://…` | `SSL connection failed: … certificate verify failed`. `W: Some index files failed to download. They have been ignored` and **rc 0**, so the failure is silent. |
| s5b `https://…` after installing `ca-certificates` | `Hit: … InRelease` |

**Security note.** `http` was never an integrity hole here: `ALLOWUNTRUSTED=no`, the Qubes key is in `APTKEYRINGS`, and apt verified the signed InRelease.

**Surgical fix** (`fixes/qubes-builder-debian-s5b-pbuilder-ca-certificates.diff`, from the previous session, which confirmed it with real pbuilder create/update/build):
```diff
-#EXTRAPACKAGES=""
+# apt needs ca-certificates for the https:// deb.qubes-os.org OTHERMIRROR
+# entries (Makefile-pbuilder.debian); the buildd variant does not include it
+EXTRAPACKAGES="ca-certificates"
```
- pbuilder installs `$EXTRAPACKAGES` on both `create` and `update` (`pbuilder-createbuildenv`, `pbuilder-updatebuildenv`).
- `.prepared_pbuilder` depends on `pbuilderrc`, so existing builders pick it up.
- Alternative: drop the `https` hunk.

**Rest of the patch is fine.**
- `trixie → deb13` matches what is published: all 139 packages in the real `deb.qubes-os.org r4.3 trixie` index end in `+deb13u1`.
- The `ls_mounts.sh` fix is trivially correct.

---

## Regression 3: Debian packaging of `qubes-fwupd`

**What breaks**
- `debian-pkg/debian/source/format` is `3.0 (quilt)`. Patches are read from `debian-pkg/debian/patches/`.
- The baseline stack copies every patch file there (e.g. commit "debian: apply the same Qubes patches as the RPM package").
- `qubes-fwupd-s5b-main.patch` adds `0021`–`0023` to the repo root and to `series`, but not to `debian-pkg/debian/patches/`.

**Reproducer** (`logs/fwupd-debian-quilt.log`): fwupd 2.0.16 source plus the package's `debian/` directory, then `dpkg-source --before-build .`:

| qubes-fwupd tree | Result |
|---|---|
| baseline (frontiers stack) | rc 0, 0001–0020 applied |
| + s5b | **rc 2** `dpkg-source: error: cannot read fwupd-2.0.16/debian/patches/0021-qubes-do-not-use-removed-imp-module-in-Heads-tests.patch: No such file or directory` |
| + s5b + fix | rc 0, 22 patches applied |

**Surgical fix** (`fixes/qubes-fwupd-s5b-debian-patches-fix.patch`): add byte-identical copies of the three patch files.
```
cp 0021-*.patch 0022-*.patch 0023-*.patch debian-pkg/debian/patches/
# diffstat: 3 files added under debian-pkg/debian/patches/ (45 + 93 + 56 lines), identical to the root copies
```

**The RPM side is fine.**
- `%autosetup -p1` emulation (`patch -p1 --fuzz=0` in spec order): 19/19 baseline, 22/22 s5b.
- The `fwupd-contrib-qubes-2.0.16-s5b.patch` series applies with `git am --whitespace=error` after fwupd 2.0.16 + spec `Patch1–11` + `frontiers/fwupd-contrib-qubes-2.0.16-3.patch`.
- The resulting `contrib/qubes/` is **byte-identical** to the RPM `%prep` result, so the two artifacts agree.

---

## Defect in a fix A: client `DeviceInfo.subdevices` still crashes

- `DeviceInfo.deserialize()` stores the parent as a bare `Port` (`parent=Port(...)`). The patch compares `dev.parent_device.port`, and `Port` has no `.port`.
- Client result (`logs/client-subdevices.log`, real deserializer, USB stick `2-1` with child `sda`):

| Tree | Result |
|---|---|
| pre | `AttributeError: 'NoneType' object has no attribute 'port'` |
| post (s5b) | `AttributeError: 'Port' object has no attribute 'port'` |
| fix | `['sys-usb:sda']`; also works with a `VirtualDevice` parent; does not match the same ID in another device class |

- In qubesd, extension classes return `DeviceInfo`/`UnknownDevice` parents, so the core-admin version works there. The same fix keeps both repos consistent.
- **No caller of `.subdevices` exists in any repository under `/srv/qubes-lab/repos`**, so there is no user impact.

**Surgical fix** (both repos, same three lines):
```diff
             if dev.parent_device is not None
-            and dev.parent_device.port == self.port
+            and dev.parent_device.port_id == self.port_id
+            and dev.parent_device.devclass == self.devclass
```
Lane tests still pass with it (client 4/4, core-admin 16/16).

## Defect in a fix B: `DeviceCollection.assign()` duplicate check is no longer atomic

- s5b moves `self._set.add()` after `await fire_event_async("device-pre-assign:…")`.
- When any `async` pre-assign handler exists (usbproxy, mic and webcam all register one), `_get_async_effects()` yields to the event loop (`asyncio.wait(create_task…)`).
- Two concurrent identical `Assign` calls can then both pass the duplicate check. The second one hits `assert key not in self._dict` (`qubes/devices.py:508`).
- Test (`tests/devices_assign_race.py`, `logs/devices-assign-race.log`, main and r43):

| Tree | Second concurrent call |
|---|---|
| pre | `DeviceAssignment already assigned` (`DeviceAlreadyAssigned`) |
| post | `AssertionError` |
| fix | `DeviceAlreadyAssigned` |

  In all three cases the first assignment is kept.
- Impact: only the error type changes, under concurrent admin calls. qubesd runs without `-O`, so the assert fires and no state is corrupted.

**Surgical fix** (`fixes/qubes-core-admin-s5b-assign-recheck.patch`):
```diff
+        # re-check: handlers above may have yielded to the event loop
+        if assignment in self.get_assigned_devices():
+            raise DeviceAlreadyAssigned(
+                f"{self._bus} device {device!s} "
+                f"already assigned to {self._vm!s}"
+            )
         self._set.add(assignment)
```
Results with the fix: lane test 16/16. `qubes/tests/devices.py` + `api_admin.py` give 347 passed and 1 failed, the same as pristine (`test_notes_set` already fails before s5b).

---

## Per-claim verification (task 1)

### qubes-core-admin

**`permissive=False` / `no-strict-reset=False` (S5B-CA-02): PASS, end to end at source level** (`logs/e2e-pci-*.log`)

| Input | What reaches qubesd (captured from the real client) | Pre-patch `xen.xml` / live XML | Post-patch |
|---|---|---|---|
| `qvm-pci assign --required test-vm dom0:00_14.0 -o permissive=False -o no-strict-reset=False` | `_permissive='False' _no-strict-reset='False'`, stored as strings | `nostrictreset="yes"`, `writeFiltering="no"` | neither |
| same with `permissive=0`, `no-strict-reset=no` | `'0'`, `'no'` | both set | neither |
| **Salt** `qvm.prefs: pcidevs: [...]`, `pci_strictreset: true` (`qubes-mgmt-salt-dom0-qvm` `_modules/ext_module_qvm.py:969–971`) | `_no-strict-reset='False'` (Python `False` serialized) | `nostrictreset="yes"`: the admin asks for strict reset and gets the opposite | not set |
| live attach handler, `permissive='False'` (reachable on **r43**; main refuses manual PCI attach) | – | `writeFiltering="no"` | not set (`'True'` still sets it) |
| live detach (`unassign` then `detach` on a running qube, as the error message instructs) | – | `UndefinedError: 'options' is undefined`, **after** `qubes.DetachPciDevice` already ran in the guest | `detachDevice()` called |

- The old template has evaluated these strings as truthy since 2017 (`402afa19`). The detach render has lacked `options` since the same commit.
- **Wording correction:** `nostrictreset="yes"` only makes libvirt ignore a failed device reset (Qubes libvirt patch 0005: `if (!dev->strictreset) ret = 0;`). It does **not** relax RMRR, as `findings.md` says.
- **Reach:** Qubes' own states only use `pci_strictreset: false` (`qvm/sys-usb.sls:63,90`, `qvm/sys-audio.sls:24,70`), which renders the same before and after. The fail-open case needs an admin-written `true` or an explicit false CLI value. Non-QSB.
- **New behavior:** PCI options other than the two booleans, and non-boolean values, are now refused on assign, live attach and mode change.
  - VM start is unaffected: `xen.xml` renders stored options without the check, and `device-pre-attach:pci` only fires from the Admin API `attach()`.
  - A pre-existing assignment carrying a stray option can no longer have its mode changed without unassign/assign.

**`devices.py:282` (`_set.add` before `device-pre-assign`): PASS, plus defect B above**
- The real out-of-tree handlers reject options (usbproxy, mic) or validate them (webcam). Before the patch, a rejected assignment stayed in memory and was saved on the next `app.save()`.
- The lane test reproduces this (pre fail, post pass).

**`vm_config` / `custom_persist` pre-set (S5B-CA-01): PASS**
- `Features.__setitem__` fires `domain-feature-pre-set` with the already-normalized value before storing it (`qubes/features.py`).
- The new handlers run the same checks as the old set handlers, nothing stricter.
- Events are disabled while `qubes.xml` loads (`_enable_events=False`, `events.py:214`), so configs saved before the fix still load.
- The admin API mutates first, then raises, and skips `save()` for that call. `VMConfig.on_domain_qdb_create` never re-validates names.

**`_uuid_regex` (S5B-CA-03): PASS**
- `decode_vm` checks `len == 41` before the regex. The anchored `{12}\Z` only turns the unhandled `ValueError` for non-hex tails into `QubesVMInvalidUUIDError`.
- `_uuid_regex` has no other user.

**`lvm.py` / `zfs.py` `revert()` (S5B-CA-05): PASS, defense in depth only**
- `admin.vm.volume.Revert` already enforces the charset and `revision in volume.revisions` before calling `revert()` (raises `QubesVolumeRevisionNotFoundError`).
- In zfs, `snaps` is `self.revisions`, in scope.

**`DeviceInfo.subdevices` (S5B-CA-04): PASS in qubesd**; client defect A above.

### qubes-core-admin-client

**Backup restore (S5B-CAC-01): PASS, impact corrected** (`logs/e2e-restore-43-devices.log`, `logs/e2e-restore-43-missing-backend.log`)

What 4.3 really writes:
- `qubes.backup.Backup` copies the store, loads it with `qubes.Qubes(…, offline_mode=True)` and `save()`s it (`qubes/backup.py:847–871`).
- Run through the real `LocalVM.load_extras()` and `__xml__()`, 4.3 writes `<device backend-domain=… id=… mode=… identity=…>` with `<option>` children and **no `required=`**. Main and r43 output is byte-identical (`logs/backup-qubes-xml-43*.xml`).
- Two `id="*"` USB entries from the same backend coexist.

Real v4 archive, real `restore_do()`, main client:

| 4.3 backup entry | Sent by pre-patch restore | Sent by post-patch restore |
|---|---|---|
| block `sda`, `ask-to-attach`, pinned identity, `read-only=yes` | `mode='required'`, `device_id='*'` | `ask-to-attach`, identity kept, option kept |
| PCI `00_14.0`, `required`, pinned identity | `device_id='*'` | identity kept |
| USB `2-1`, `ask-to-attach` | `mode='required'`, `device_id='*'` | `ask-to-attach`, identity kept |
| USB `id="*"` YubiKey + USB `id="*"` Logitech, `auto-attach` | **one** request `sys-net+_+_` (any device, any port), `required` | two `auto-attach` requests, identities kept |
| backend qube missing on target (`sys-usb`) | `restore_do()` raises `KeyError('sys-usb')` and the restore aborts | error logged, restore continues |

What actually ends up stored on a real system:
- **Block:** escalated on both branches. Block supports `required` (`BlockDevice.SUPPORTED_ASSIGNMENT_MODES`). This is the real security-relevant effect: any USB stick that appears as `sda` in the USB qube is attached at qube start without a prompt.
- **PCI:** identity pinning is lost on both branches. A note for the release notes: after the fix, a restored qube on different hardware will *not* get a non-matching PCI device.
- **USB / mic:** `required` is refused on **both** branches, so pre-patch restores **drop** these assignments rather than escalate them.
  - r43 client: `Only pci and block devices can be assigned as required.` (`qubesadmin/devices.py:106`).
  - main client: `_validate_assignment_mode()` using `deviceclass_properties()`, and main qubesd plus usbproxy main (`SUPPORTED_ASSIGNMENT_MODES` = manual/ask/auto).
  - My harness only "sent" them because the mocked deviceclass info was unavailable.
  - `findings.md` says USB is escalated on r43. That is wrong.

Two more corrections:
- **Unreachable sub-claim:** `backend-domain="*"` entries are dropped by core-admin's own `load_extras()` (`app.domains["*"]` raises `KeyError`) before `save()`. They cannot appear in a real backup, so the `AnyPort` branch is dead (harmless).
- **Weak lane evidence:** the lane's pre-patch failure for this item is structural (`'BackupRestore' object has no attribute '_assign_restored_devices'`), not behavioral. Its "141 passed" ran without `ENABLE_SLOW_TESTS=1`, so the whole `TC_10_BackupCompatibility` class was skipped.

**`qvm-console` (S5B-CAC-02): PASS, Low** (`work/qvmconsole/`, `logs/qvm-console-socat-debian12.log`)

Real socat 1.8.0.0 (Ubuntu) and 1.7.4.4 (Debian 12), with a fake `qrexec-client-vm` printing its argv:

| Target | Pre-patch | Post-patch |
|---|---|---|
| `w$(touch …/PWNED)x` | **command substitution executed** (file created) | `Invalid target VM name` |
| `@dispvm:x` | socat error `wrong number of parameters` (broken today) | works |
| any target | – | `qrexec-client-vm -- <target> admin.vm.Console` |

- The real `qrexec-client-vm` uses `getopt_long(…, "+tTa:p:s:h")`, which consumes `--`.
- **Threat model:** only the invoking user's own argument is involved. qubesd-validated VM names cannot contain shell metacharacters. No boundary is crossed.

**`qvm-backup` profile mode (S5B-CAC-03): PASS, Low**
- Lane test: pre `expected 0600, got 0o644`, post pass. Upstream `qvm_backup` tests: 11/11 before and after.
- Upstream never checks `--save-profile` for `/` or `..`. The file is written first, and the name is rejected later by qubesd/qrexec.
- Only the dom0 user is involved.
- Edge case (previous session, source reading only): `fchmod()` fails with `EPERM` on an existing profile owned by another user.

### qubes-core-admin-linux

**Unpacker `atoi` → uid 0 (S5B-CAL-01): true but no privilege change. DOWNGRADE to Low (robustness)**
- The binary is `4750 root:qubes` (`rpm_spec/core-dom0-linux.spec.in:288`). `qubes` group members already have root through sudo.
- The only callers pass a numeric uid: `qubes-receive-updates` (`str(os.getuid())`) and `qvm-backup-restore` (`str(os.getuid())`).
- After the patch, explicit `root` or `0` still runs as uid 0; the lane's own test asserts `root` → `uid=0`.
- The negative-limit wrap is real but equally harmless: a caller can pass any large number.
- **Plus regression 1.**
- Strict build (`-Wall -Wextra -Werror -fsanitize=address,undefined`) is clean on pristine and stacked trees.
- Lane tests (run here on main): pristine 3 FAIL → s5b 3 PASS; stacked on the pciback patches, 3 PASS. For r43 see the lane's own logs and the updated test in regression 1.

**`zvol_is_qubes_volume` (S5B-CAL-02): PASS, defense in depth**
- The Qubes ZFS pool creates its container with `volmode=dev` (`qubes/storage/zfs.py:632,645`), so partition nodes normally never appear.
- The udev rule passes `$devnode` (`/dev/zdNpM`), which the new regex handles.
- The lane test uses mocked `zvol_id`/`zfs`.

**`cpu-microcode-info` (S5B-CAL-03): PASS, no security impact**
- The parser stores `'family'`; line 140 read `'cpu family'`. The `KeyError` only fires when `model < 5`.
- There is no vendor check, so it also fires on real AMD parts: Zen 1 (family 0x17, model 1) and EPYC Milan (0x19, model 1).
- After the fix, AMD proceeds to an Intel MSR read (not tested).

### qubes-rpm-oxide (S5B-RPMOXIDE-01/02): PASS, DOWNGRADE to Low

- **Composition:** clean on top of `frontiers/qubes-rpm-oxide-main.patch`.
- **Tests:** Fedora 41 container (rustc 1.91.1, rpm 4.20.1 + rpm-devel), `RUSTFLAGS="-D warnings" cargo test --all-features`:
  - stack: **rc 0, 72 passed, 0 failed**
  - base + lane test: rc 101; UTF-8 slice panic at `package.rs:70:31` and `/dev/null` `EACCES`
  - (previous session: s5b alone, 61 passed)
- **UTF-8 panic:** reachable with a crafted header before any signature check. The lead side cannot panic: lead names use an ASCII allowlist (`lead.rs:125–142`). A panic exits non-zero and `qubes-receive-updates` rejects the package, so this is fail-closed with no security impact.
- **`rpmcanon` to `/dev/null`, successful-verification path** (real Fedora-33-signed RPM, key imported, `--allow-old-pkgs`):

| Run as | Pre-patch | Post-patch |
|---|---|---|
| uid 65534 | `Permission denied` (rc 1) | rc 0 |
| root | `Device or resource busy` (rc 1) | rc 0, `/dev/null` still char 1:3 |

  The root `EBUSY` comes from `unlinkat("/dev","null")`: the old code **tries to delete `/dev/null`**, and only the container bind mount stopped it. The previous session showed real replacement by a 5,737-byte file on a tmpfs `/dev`.
  The lane's test stops at `No key available` before any write, so it never covered this path.
- **No in-tree caller** writes to `/dev/null`.
- **Decimal `0640`:** only in the `cfg(not(target_os = "linux"))` branch, so no effect on Qubes.
- **`rpmRC 1` arm:** no `RPMRC_NOTFOUND` path exists in current rpm keyring or rpm-sequoia signature verification. It is fail-closed before and after.

### qubes-fwupd + fwupd 2.0.16 contrib (S5B-FWUPD-01..03): PASS for code, DOWNGRADE to Low; packaging regression 3

- **Composition:** `git am --whitespace=error` rejects both the frontiers `qubes-fwupd-main.patch` and s5b. This is a false positive: the 3 flagged lines are blank context lines inside nested `.patch` files. With default whitespace handling, s5b applies **only after** the frontiers stack.
- **Heads matching:** the default device comes from `fwupdtool hwids` ThinkPad family (e.g. `x230`). The real-format ID `com.3mdeb.heads.x230.firmware` still matches; empty and prefix device names no longer do.
- **SHA-256 check:** the new 64-hex requirement matches the existing use of `Checksum[-1]` (SHA-256).
- **URL prefixes:** both prefixes are also accepted by the baseline's `FWUPD_DOWNLOAD_PREFIXES`.

### qubes-infrastructure (S5B-INFRA-01): PASS, DOWNGRADE Medium → Low

- **Keys:** the old key `SHA256:nThbg6kXUpJWGl7E1IGOCspRomTxdCARLviKw6E5SY8` (RSA 2048) is the revoked 2023 key. The new key `SHA256:uNiVztksCsDhcc0u9e8BujQXVUpKZIDTMczCvj3tD2s` is byte-identical to today's `ssh-keyscan -t rsa github.com` and `api.github.com/meta`.
- **Line numbers in `findings.md` are wrong:** the lines are `build2-vm.sls:223` and `logs-vm.sls:55`, not 177/53. `build-vm.sls:196` already had the new key (cited as 167).
- **Deployment:** both states are in use via `init.top` (builderv2 build VMs, log VMs pushing `git@github.com:QubesOS/build-logs`).
- **Impact:** with only the revoked RSA key pinned, OpenSSH refuses the real github.com (host key changed), so it fails closed. A MITM needs the briefly exposed 2023 private key plus a network position, and the pushed data is public build logs. "Publicly known key" overstates it.

### qubes-repo-templates (S5B-REPOTPL-01): PASS, Low

- **Packaging:**
  - The Arch `backup=` path matches the installed file.
  - The r43 patch carries `%config(noreplace)`. That is needed there, because `tracker/patches/qubes-repo-templates.patch` only applies to main.
- **Impact:** without it, user edits (uncommented onion `baseurl`, enabled repos, as with the GUI made possible by upstream `88053ea`) are lost on upgrade. Privacy only.

### qubes-builder-rpm (S5B-BLDRPM-01): PASS, no security change

| Package / keyring | Old check | New check |
|---|---|---|
| signed, trusted key | accept | accept |
| wrong key | reject | reject |
| empty keyring | reject | reject |
| unsigned (rpmbuild control, `digests SIGNATURES NOT OK`) | reject | reject |

- Tested with real `rpmkeys` 4.20.1 (Fedora 41) and 6.0.2 (Fedora 44), using the exact patched command lines (`LC_ALL=C rpmkeys --define … --checksig - < file`). Output is exactly `-: digests signatures OK`. Log: `logs/builder-rpm-rpmkeys-real.log`.
- The old checks were already fail-closed; the change only removes locale dependence.
- `$localdir` is defined as `$PWD` (line 9), so the output location does not change.
- `verifyPackages` has no caller in any repository.
- The lane's test used a **fake** `rpmkeys`.

### qubes-builder-debian (S5B-BLDDEB-01): see regression 2

---

## Task 2: series composition (`git am --whitespace=error`, pristine upstream; `logs/series-compose.log`)

| Repository / branch | Stack | Result |
|---|---|---|
| core-admin main | 11318 → 11319 → 11317a → 11317c → **s5b** | clean (9 commits) |
| core-admin main | **s5b** first, then the four | clean |
| core-admin main | four + `tracker/patches/qubes-core-admin.patch` (4 commits) + s5b | clean (13 commits) |
| core-admin r43 | 11318 → 11319 → 11317a → 11317c (r43) → **s5b-r43**, and reversed | clean |
| client main | 11317b → 11317d → h08-01 → **s5b**, and reversed | clean (7 commits) |
| client r43 | same with r43 patches, and reversed | clean |
| client main | + `tracker/patches/qubes-core-admin-client.patch` | that tracker patch conflicts with **11317b** (`backup/dispvm.py`), unrelated to s5b. s5b applies on top of it alone. |
| core-admin-linux main / r43 | `frontiers/…-pciback-{main,r43}` → **s5b** | clean |
| core-admin-linux main | + `tracker/patches/qubes-core-admin-linux.patch` | clean (8 commits). The tracker patch does not apply to r43 at all (pre-existing). |
| rpm-oxide | `frontiers/qubes-rpm-oxide-main.patch` → **s5b** | clean |
| fwupd contrib | 2.0.16 + Patch1–11 → `frontiers/fwupd-contrib-qubes-2.0.16-3.patch` → **s5b** | clean |
| qubes-fwupd | `frontiers/qubes-fwupd-main.patch` → **s5b** | needs default whitespace handling (nested-patch false positive); depends on the frontiers stack |
| repo-templates main | `tracker/patches/qubes-repo-templates.patch` → **s5b** | clean |
| infrastructure, builder-rpm, builder-debian | **s5b** alone | clean |

Upstream suites, before vs after (per-test diff; `logs/junit*`, `tests/junit_diff.py`):

| Suite | Tests | Result |
|---|---|---|
| core-admin, broad suite | main 974, r43 783 | 0 pass→fail |
| core-admin, re-run with `QUBES_TEST=1` metadata | main 481, r43 397 | 0 pass→fail. The first run lacked the `testclass` entry point, so `devices.py` failed equally before and after. |
| core-admin stacked with the four verified patches | – | 0 pass→fail on common tests. The 25 r43 tracker tests that fail in the big run pass in isolation both **with and without** s5b (108 passed, 2 failed in both): cross-module pollution. |
| client, `ENABLE_SLOW_TESTS=1` | main 328, r43 297 | 0 pass→fail, except `TC_11…test_300_r4_no_space` on main-s5b |
| client stacked (11317b + 11317d + h08-01 + s5b) | main 360 passed / 1 failed, r43 323 passed / 7 failed | the failures are the same ones that fail on pristine (environment `qrexec-client` `run_service` tests) |

The `test_300_r4_no_space` failure is a shared-path race (`$HOME/test-backup`; the previous session's concurrent restore run deleted it). Run alone it passes 2/2 on both s5b and pristine.

## Severity and threat-model placement

All items stay in `02-outside-threat-model-worth-fixing`. None reaches the QSB bar.

| Finding | Lane severity | Verdict |
|---|---|---|
| S5B-CA-02 | Medium | **keep Medium** (config fail-open reachable through the stock Salt module, plus the live-detach crash). Fix the RMRR wording. |
| S5B-CAC-01 | Medium | **keep Medium** (silent block escalation and identity stripping on trusted restore, restore abort). Correct the USB description. |
| S5B-INFRA-01 | Medium | **Low** (fails closed; needs the 2023 key and a MITM position; public logs) |
| S5B-CA-01 | Medium-Low | **Low** (the setter already controls the target qube) |
| S5B-RPMOXIDE-01/02 | Low-Medium | **Low** (panic is fail-closed; no caller writes to `/dev/null`) |
| S5B-FWUPD-01..03 | Low-Medium | **Low** for code, **plus packaging regression 3** |
| S5B-CAC-02/03 | Low-Medium | **Low** (only the invoking dom0 user's own input) |
| S5B-CAL-01..03 | Low-Medium | **Low**, **plus regression 1** |
| S5B-CA-03/04/05, CAC-04 | Low | **Low** (`subdevices` has no callers; client fix incomplete) |
| S5B-REPOTPL / BLDRPM / BLDDEB | Low | **Low**, **plus regression 2** |
| S5B-INFO-01 (core-libvirt XenGT) | no impact | not re-verified (no patch, no security claim). The `STREQ(nostrictreset, "yes")` fail-closed note matches patch 0005. |

## Corrections to `lane-s5b/findings.md` and `coverage-ledger.md`

1. **S5B-CAL-01:** the patch breaks `--ignore-size-limit` restores from a qube. Ship it with the zero-limit fix and the corrected test. It is not a privilege fix (`root`/`0` are still accepted).
2. **S5B-BLDDEB-01:** breaks pbuilder builds that need Qubes packages. Ship with `EXTRAPACKAGES="ca-certificates"` or drop the `https` hunk. `http` was already signature-protected.
3. **S5B-FWUPD:** the qubes-fwupd patch must add the three files to `debian-pkg/debian/patches/`. It only applies on top of the frontiers fwupd stack.
4. **S5B-CA-02:** `nostrictreset` is not an RMRR relaxation. The strongest real path is Salt `pci_strictreset: true`. Live attach is only reachable on r43.
5. **S5B-CAC-01:**
   - USB/mic assignments are **dropped** on both branches, not escalated.
   - The real escalation is block `ask-to-attach` → `required`/`*`, plus PCI identity loss.
   - `backend-domain="*"` cannot occur in a real backup.
6. **S5B-CA-04/CAC-04:** the client fix is incomplete (defect A).
7. **S5B-CA-02 `devices.py`:** add the re-check (defect B).
8. **S5B-INFRA-01:** wrong line numbers (223/55, not 177/53; 196, not 167). "Publicly known key" is overstated.
9. **S5B-RPMOXIDE:**
   - the `0640` bug is non-Linux only,
   - the `rpmRC 1` arm is not reachable with current librpm,
   - the lane's `/dev/null` test never reaches a write.
10. **Coverage ledger:**
    - `qubes-core-admin-client.patch` is listed as a stacked baseline but was **not** in the lane's client branch, and it cannot be applied on top of 11317b.
    - The lane's r43 branches carried no baseline patches. Composition is verified here instead.
    - The ledger names host `<aws-prev-lab-ip>`, but the work ran on `<aws-lab-ip>`.
11. **Tests:** the lane tests live outside the upstream trees. Upstream reviewers will expect in-tree tests.

## Reconciliation with the previous session's report (`report.prev-1714.md`)

**Agree, and re-verified here:**
- regression 1 (source + updated test on both branches),
- regression 2 (chroot `apt`, pbuilder source),
- r43 client refusing `required` USB (source),
- the `testclass` metadata gap in the earlier junit runs (re-run with `QUBES_TEST=1`).

**Taken from that report, not re-run here** (cited as theirs):
- the real pbuilder create/update/build run,
- the unpacker run on a real filecopy stream,
- `/dev/null` replaced on a tmpfs `/dev`,
- socat 1.8.0.3 on Fedora 41,
- rpm 4.18.2 `rpmkeys`,
- the fwupd tarball signature check,
- the `fchmod` `EPERM` edge case.

**Differences:**
- That report found qubes-fwupd fine. It misses the Debian quilt failure (regression 3 here).
- It says the main client "sends `required` + `*` USB requests". That only happens when deviceclass info is unavailable; on a real main system they are refused, so USB is dropped on both branches.
- It left the `assign()` race as "not tested". It is tested here (defect B).
- It does not cover the incomplete client `subdevices` fix (defect A).

## Disclosure (side effects)

- **Debootstrap chroot:** I ran `sudo debootstrap` into `V/work/dbs-trixie` (742 MB, root-owned). It has been **removed**.
- **Containers:** podman containers ran with `--rm` from existing images (`localhost/frontiers-fc41-rust`, `localhost/verify-opus-s6-fc44`). I pulled `docker.io/library/debian:12` and removed it afterwards. Cargo `target/` dirs and `cargo-home` (≈620 MB) were deleted.
- **Leftover directories in `/home/ubuntu`:** the upstream backup tests write `$HOME/home-restore-test-<timestamp>` directories during dom0-home restore. 258 such directories (3.0 MB in total) now exist there. They come from my suite runs, the previous session and possibly other lanes. I did not delete them, because ownership cannot be told apart and another lane may be using that path.
- **Shared `$HOME/test-backup`:** my suites used the default `HOME`, so they shared this path with other runs (see the `test_300` race above). Future runs should set a private `HOME`.
- **Read-only areas:** `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/` and `lane-s5b/` were only read. dom0 was not touched.

## Reproduce (all on `ssh aws`)

| Check | Command / file |
|---|---|
| composition | `bash V/tests/series_compose.sh` |
| PCI end to end | `PYTHONPATH=V/pymeta/qubes-core-admin-client:<client> python3 V/tests/e2e_pci_client.py V/logs/e2e-pci-client-calls.json`, then per core-admin tree `PYTHONPATH=V/pymeta/<meta>:<tree>:V/work/qubes-core-qrexec python3 V/tests/e2e_pci_server.py V/logs/e2e-pci-client-calls.json`; live attach handler: `V/tests/e2e_pci_r43_attach.py` |
| 4.3 backup XML | `V/tests/gen_43_backup_qubes_xml.py` (also `gen_43_missing_backend.py`, `gen_43_anybackend.py`) with usbproxy metadata in `V/pymeta/usbproxy` |
| restore end to end | copy `V/logs/backup-qubes-xml-43-pre.xml` over a scratch clone's `qubesadmin/tests/backup/v4-qubes.xml`, copy `V/tests/test_restore_43_devices.py` in, then run `HOME=<private> ENABLE_SLOW_TESTS=1 pytest -s -k s5b` |
| assign race | `QUBES_TEST=1 PYTHONPATH=V/pymeta/qubes-core-admin-t:<tree>:V/work/qubes-core-qrexec python3 V/tests/devices_assign_race.py` |
| client `subdevices` | `python3 V/tests/client_subdevices.py [fix]` |
| unpacker | `QCAL_REPO_DIR=<tree> pytest V/tests/lane_test_cal_updated.py` |
| pbuilder https | `bash V/tests/pbuilder_https_regression.sh` (uses sudo debootstrap; remove `V/work/dbs-trixie` afterwards) |
| fwupd Debian | `dpkg-source --before-build .` in fwupd 2.0.16 + `debian-pkg/debian` (`V/logs/fwupd-debian-quilt.log`) |
| rpm-oxide | `podman run --rm -v V/work:/w -v V/logs:/logs -v V/work/cargo-home:/cargo-home -v V/tests:/t:ro localhost/frontiers-fc41-rust bash /t/rpm_oxide_container.sh` |
| rpmkeys | `podman run --rm -v V/work:/w:ro -v V/tests:/t:ro <fc41/fc44 image> bash /t/rpmkeys_real.sh` |
| upstream suites | `V/tests/run_upstream_suites.sh`, `V/tests/run_client_suites.sh` (set a private `HOME`), `V/tests/junit_diff.py` |

## Files in `V/fixes/` (checksums in `fixes/SHA256SUMS.txt`)

| File | Applies after | Status |
|---|---|---|
| `qubes-core-admin-linux-s5b-unpacker-allow-zero-limits.diff` | `qubes-core-admin-linux-s5b-{main,r43}.patch` | required (regression 1); previous session, re-tested |
| `lane-tests-test_qubes_core_admin_linux_s5b.py.diff` | lane test | required with the above |
| `qubes-builder-debian-s5b-pbuilder-ca-certificates.diff` | `qubes-builder-debian-s5b-main.patch` | required (regression 2); previous session |
| `qubes-fwupd-s5b-debian-patches-fix.patch` | `qubes-fwupd-s5b-main.patch` | required (regression 3) |
| `qubes-core-admin-client-s5b-subdevices-fix.patch` | `qubes-core-admin-client-s5b-main.patch` (same hunk applies to r43) | recommended (defect A) |
| `qubes-core-admin-s5b-subdevices-fix.patch` | `qubes-core-admin-s5b-main.patch` | recommended (consistency) |
| `qubes-core-admin-s5b-assign-recheck.patch` | `qubes-core-admin-s5b-main.patch` | recommended (defect B) |
