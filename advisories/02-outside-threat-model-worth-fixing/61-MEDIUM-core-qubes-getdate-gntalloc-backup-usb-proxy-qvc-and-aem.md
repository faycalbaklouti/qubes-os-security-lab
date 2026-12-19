# Qubes core and dom0 tools: a compromised clock qube can stall time sync and pile up dom0 grant pages, plus fixes for the `gntalloc` limit, backup restore checks, device-name markup, `usb-proxy`, `qubes-video-companion` and Anti Evil Maid labels

A compromised `sys-net`, the default clock qube, can stall the `qubes.GetDate` calls of dom0. Each stalled call holds 33 dom0 grant pages, so about 31 of them could use up the default pool, after which new qubes and new qrexec calls from dom0 would fail. Exhaustion was calculated from the limit, not tested live. Raising the dom0 grant pool is a workaround. The other items are reliability bugs, cosmetic spoofing, and two narrow path bugs in Anti Evil Maid and `qubes-builderv2`.

None of these is a security vulnerability under the Qubes OS threat model. The clock-qube item is denial of service only, and it needs a compromised clock qube; an ordinary qube can't stall the call. The rest are reliability bugs, a USB device restyling its own entry, a path bug that needs access to the Anti Evil Maid stick, or hardening of the build host. They are still worth fixing, because each one makes a dom0 tool fail, report the wrong result, or trust input it shouldn't. [Corrections](#corrections) lists the claims of the first audit pass that review refuted or downgraded.

| Status | 18 December 2026 |
|---|---|
| Rating | MEDIUM on this tracker's scale for the clock-qube item and the Anti Evil Maid label, LOW or lower for the rest |
| Threat model | Outside: availability only, or no boundary crossed |
| Shown by | Unit tests against the real upstream code, container runs, a QEMU `qtest` build, and read-only checks on a live Qubes 4.3.2 dom0. No exhaustion attack, restore or AEM boot was run live. |
| Fix | Patches `12` to `26` in [`ecosystem-xenstored-20261211`][eco] |
| Upstream | Issues and pull requests for most items; one merged ([details](#fix-and-upstream)) |
| Workaround | Raise the dom0 grant pool ([details](#workarounds)) |

## Am I affected?

Run this in dom0:

```sh
cat /sys/module/xen_gntalloc/parameters/limit   # 1024 means the default small pool (items 1 and 2)
qubes-prefs clockvm                             # the clock qube that could stall GetDate
rpm -q anti-evil-maid 2>/dev/null && lsblk -o NAME,LABEL | grep -i aem   # item 3: AEM installed, check stick labels
```

For item 3, the label of an AEM stick should consist only of `aem` plus letters, digits, `=`, `.` and `-`. Any `/` in the label is a sign of tampering.

## Workarounds

For items 1 and 2, raise the dom0 grant pool now and keep it across reboots. This wasn't run on the lab dom0.

```sh
echo 65536 | sudo tee /sys/module/xen_gntalloc/parameters/limit
echo 'options xen_gntalloc limit=65536' | sudo tee /etc/modprobe.d/qubes-gntalloc-local.conf
```

Check with `cat /sys/module/xen_gntalloc/parameters/limit`, which should print `65536`. This doesn't stop a stalled clock qube from piling up calls; it only raises the ceiling. If time sync stops working, restart the clock qube.

For item 3, keep the AEM stick in your possession and check its label before booting.

## Findings, most important first

The code audited was upstream `HEAD` on 11 December 2026: `qubes-core-admin` `main` `e27c86b604ad`, `qubes-core-admin-linux` `main` `f2120f69f8fa`, `qubes-core-qubesdb` `ec6e82998c4a`, `qubes-core-admin-client` `9bd168a0688e`, `qubes-desktop-linux-manager` `d5aefb9de99c`, `qubes-app-linux-usb-proxy` `main` `4591e95c053a`, `qubes-video-companion` `b9a06e94a758`, `qubes-builder-rpm` `0839bbf74a8a`, `qubes-antievilmaid` `c085d776c499`, `qubes-builderv2` `12fc331b`, `qubes-mgmt-salt-dom0-virtual-machines` `e0836d54` and `securedrop-workstation` `b7f8edbd`.

| Item | Component, what breaks, the verdict, the evidence and the patch |
|---|---|
| 1 | `qubes-core-admin`: `qubes.GetDate`, `qvm-sync-clock`. dom0 waits forever on the clock qube. Each waiting call holds a `qrexec-client` with 33 dom0 grant pages, and the default pool is 1,024 pages, so about 31 stalled calls exhaust it. A compromised clock qube (`sys-net` by default) can cause this, and an ordinary qube can't stall the call. MEDIUM, availability. Shown by source reading and unit tests; the live dom0 shows a `gntalloc` limit of 1024, and the exhaustion itself wasn't run live. Patch [`13`][p13] (v2). |
| 2 | `qubes-core-admin-linux`: dom0 `xen_gntalloc`. dom0 keeps the default of 1,024 pages, which also caps the number of running qubes (3 pages each for QubesDB) and of parallel qrexec calls. Hardening for item 1. Shown by an option-order test of `kmod` and unit tests. Patch [`14`][p14] (v2). |
| 3 | `qubes-antievilmaid`. An AEM stick relabelled `aem/../../../lib` makes the sealing service of dom0 write outside `/var/lib/anti-evil-maid`, and mount the stick over `/usr/lib` during sealing. The user still sees the correct secret. It needs AEM on external media and access to the stick. MEDIUM. Shown in a container simulation with the real `anti-evil-maid-lib` and the exact path lines of `anti-evil-maid-seal`; no TPM unseal and no code execution in dom0 were shown. Patch [`23`][p23] (v2). |
| 4 | `qubes-core-admin-client`: backup restore. Errors of the inner `tar` give exit 0, so a truncated restore looks clean. `--verify-only` doesn't notice missing archives, which is already public as qubes-issues#3498. A backup qube can pick `scrypt` parameters before authentication and pin a dom0 core. A reliability bug; the `scrypt` item is LOW, a denial of service during a restore the user started. The full `qubes-core-admin-client` suite with `ENABLE_SLOW_TESTS=1` (892 tests) passes, with 12 new tests. Patch [`15`][p15] (v2). |
| 5 | `qubes-app-linux-usb-proxy` `main`. A change on `main` of 10 December 2026, never released and not in 4.3.8, recorded attached devices with the frontend as the backend. `qvm-usb detach` then fails, and dom0 reads the device description from the QubesDB of the frontend. A functional regression with low security impact. Shown by 16 of 16 `TC_30_USBProxy_core3` tests, and live on bare-metal Qubes OS 4.3.2 ([proof][usb-proof]). marmarek reverted the change that caused it on 15 December 2026. Patch [`17`][p17]. |
| 6 | `qubes-core-admin` `main`: `CheckWithTemplate*`. A `+feature+anything` suffix is ignored, and the call returns `feature`. Only custom deny-then-allow policies are affected, no shipped one, and the code is on `main` only, unreleased. Downgraded. `test_313` fails before and passes after, with the same 35 environment-only failures before and after. Patch [`18`][p18] (v2). |
| 7 | `qubes-video-companion` sender. An unsupported webcam port id is logged but not refused, so the dom0 widget shows the camera as unattached. The dom0 `ask` prompt and the tray icon of `sys-usb` still apply. Downgraded. 5 of 5 tests pass after, 1 of 5 before. Patch [`19`][p19]. |
| 8 | `qubes-video-companion` dom0 extension. Malformed QubesDB entries from `sys-usb` raise exceptions that break the webcam listing; `qubesd` keeps running. Crash hardening, shown by unit tests. Patch [`20`][p20] (v2). |
| 9 | `qubes-desktop-linux-manager` device widget. USB product names are shown as Pango markup, so a USB device can change the colour, size or text of its own entry. Cosmetic spoofing, shown by a chain test from raw QubesDB bytes to the GTK label. Patch [`16`][p16] (v2). |
| 10 | QEMU stubdomain GUI (`qubes-vmm-xen-stubdom-linux`). A refused display size or a failed grant allocation is logged on every refresh: 42 identical lines in 1.8 s. A log flood in the qube's own stubdomain. Shown with a QEMU 9.0.2 `qtest` and a grant shim; 8 of 8 VGA cases pass after. Patch [`22`][p22]. |
| 11 | `qubes-core-qubesdb`. Freed entries, watches and buffer slack keep their old bytes. Hygiene, with no security impact shown. Shown by `make -C tests test SANITIZE=1`. Patch [`12`][p12]. |
| 12 | `qubes-builderv2` `update-rpmbuildinfo`. A build cage can make the signing host hash and sign `../` paths. Hardening: the packages of the cage are signed anyway. Shown by container tests of re-signing and traversal. Patch [`24`][p24] (v2). |
| 13 | `qubes-mgmt-salt-dom0-virtual-machines` `sys-gui`. With a dom0 user that has no password, the `user` of the GUI qube gets the password `123456`. A locked dom0 user (`!!`) breaks the rendering of the pillar. Hardening, shown by a PyYAML render test. Patch [`25`][p25] (v2). |
| 14 | `qubes-builder-rpm` Google Chrome repository. The `google-chrome.repo` of the template uses `http://` and a stale key. It ships disabled, and with the old key installs fail closed. A functional bug with no security impact shown, checked with real `dnf` in a Fedora 44 container and offline against the official template image. Patch [`21`][p21]. |
| 15 | `securedrop-workstation`. USB folder names with spaces are rejected. A functional bug only; the security claim is refuted ([Corrections](#corrections)). `ruff` is clean, with a new test. Patch [`26`][p26] (v2). |

## What the revised patches fix compared with the first versions

| Patch | Problem found in the first version |
|---|---|
| `13` GetDate | `qvm-sync-clock` crashed with `TypeError` when dom0 is the clock qube, because the call from dom0 to dom0 passes extra arguments to `subprocess.Popen()`. Shown live in dom0 with a harmless call. |
| `14` gntalloc | The file sorted after the files of the administrator in `/etc/modprobe.d`, so it silently overrode them. v2 names it `00-qubes-xen-gntalloc.conf`, and `%post` only writes sysfs on a Xen dom0. |
| `15` backup | Dropping `scrypt -f` brought back qubes-issues#4683 ("would take too much CPU time" on normal laptops). The completeness check broke 6 R2 and R3 restore tests, and raising on the first `tar` error skipped all later qubes. |
| `16` device widget | Missed the "Detach from ... with ..." label. |
| `18` feature options | Changed the set of characters allowed in feature names, which was unrelated. |
| `20` QVC dom0 | Called a helper that exists only in `qubes-core-admin` 4.3.50 and later, without a version requirement. |
| `23` AEM | Narrowed to the label check, the symlink refusal, `nosuid,nodev,noexec` mounts and the slot glob. |
| `24` builderv2 | Broke re-signing of already signed `.buildinfo` and `.changes` files, and needed a new Python dependency. |
| `25` Salt | An unquoted `!` rendered as `None`. |
| `26` SecureDrop | Failed the `ruff` check of the repository and dropped `sudo=True`. |

## How it was shown

Unit tests ran against the real upstream code, failing before the fix and passing after, together with container runs, a QEMU `qtest` build for the log flood of the stubdomain, and read-only checks on the live Qubes 4.3.2 dom0: the `gntalloc` limit, the permissions of `/run/qubes`, and `qvm-sync-clock` with dom0 as the clock qube.

Not tested: a live exhaustion of the grant pool, a live backup restore with the v2 patch, a GUI test on a real dom0 display, a real TPM or AEM boot, and a live webcam or USB detach run in `sys-usb`. The `usb-proxy` regression was later shown live on bare metal, as item 5 says.

## Fix and upstream

Patches [`12`][p12] to [`26`][p26] are in [`patches/verified/ecosystem-xenstored-20261211/`][eco]. Where review found a bug in the first patch, only the revised `v2` is published.

| Item | Upstream, as of 19 December 2026 |
|---|---|
| 1. GetDate | [#11373](https://github.com/QubesOS/qubes-issues/issues/11373) (`P: default`) and [`qubes-core-admin#1016`](https://github.com/QubesOS/qubes-core-admin/pull/1016), open |
| 2. gntalloc | [`qubes-core-admin-linux#253`](https://github.com/QubesOS/qubes-core-admin-linux/pull/253), closed by this audit without merge on 16 December |
| 3. AEM label | [#11382](https://github.com/QubesOS/qubes-issues/issues/11382) (`P: default`) and [`qubes-antievilmaid#49`](https://github.com/QubesOS/qubes-antievilmaid/pull/49), open |
| 4. Backup restore | The inner `tar` errors: [#11402][i11402], closed when marmarek merged [`qubes-core-admin-client#545`][pr545] on 19 December. The missing archives: [#11383][i11383] (`P: default`), open, since #545 no longer checks for them. The `scrypt` parameters: [#11401][i11401] (`P: minor`), open. |
| 5. usb-proxy | [#11379](https://github.com/QubesOS/qubes-issues/issues/11379), closed as completed on 16 December after marmarek's revert. [`qubes-app-linux-usb-proxy#65`](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65), now about listing attachments from the cache again, open and under review by ben-grande and marmarek. |
| 7 and 8. Video companion | [#11380](https://github.com/QubesOS/qubes-issues/issues/11380) and [#11381](https://github.com/QubesOS/qubes-issues/issues/11381) (`P: minor`), with [`qubes-video-companion#48`](https://github.com/QubesOS/qubes-video-companion/pull/48) and [`#49`](https://github.com/QubesOS/qubes-video-companion/pull/49), open |
| 9. Device widget | [#11384](https://github.com/QubesOS/qubes-issues/issues/11384) (`P: minor`) and [`qubes-desktop-linux-manager#366`](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366), open |
| 11. QubesDB | [`qubes-core-qubesdb#89`](https://github.com/QubesOS/qubes-core-qubesdb/pull/89), open |
| 12. builderv2 | [#11390](https://github.com/QubesOS/qubes-issues/issues/11390) (`P: minor`) and [`qubes-builderv2#272`](https://github.com/QubesOS/qubes-builderv2/pull/272), open |
| 13. sys-gui | [#11389](https://github.com/QubesOS/qubes-issues/issues/11389) (`P: minor`) and [`qubes-mgmt-salt-dom0-virtual-machines#101`][salt101], open |
| 14. Chrome repository | [#11385](https://github.com/QubesOS/qubes-issues/issues/11385), closed as completed, and [`qubes-builder-rpm#161`](https://github.com/QubesOS/qubes-builder-rpm/pull/161), merged on 14 December |
| Whonix time zone | [`qubes-core-admin-addon-whonix#32`](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32), open |

## Corrections

| Claim from the first pass | Outcome |
|---|---|
| `securedrop-workstation` leaks the journalist key through a `0644` file in `/tmp`, and lets a USB path cross a boundary | Refuted. Everything runs in single-user dom0, and the USB path comes from `vault` and only drives commands in `vault`. Only the bug with spaces in the label is real. |
| AEM: `synctpms` deletion through a symlink on the stick, missing mount flags, `0644` secrets | Downgraded to hardening, or refuted. GNU `cp -r` doesn't follow symlinks the way the first pass assumed. |
| `qubes-builderv2`: a forged `InRelease` through the shared signing key | Downgraded. A compromised cage already gets its packages signed. |
| `sys-gui`: a leak of the password hash through `rc.local` | Refuted. The same hash is in `/etc/shadow` of the GUI qube by design, and `user` there has root without a password. |
| Residue in freed QubesDB memory leads to memory corruption in dom0 | Not shown. The residue is real; no controlled pointer or corruption was demonstrated. |
| `qubes-core-admin-addon-whonix#32` broke CI | Refuted. The same four jobs fail on unmodified `main`, because the install environments lack `qubes-core-dom0 >= 4.4.1` and the builds aren't reproducible. Build and `pylint` pass. |
| The backup `scrypt` header exhausts dom0 memory | Downgraded. A huge allocation fails at once. The real effect is CPU time during a restore that the user started and can cancel. |

[eco]: ../../patches/verified/ecosystem-xenstored-20261211/README.md
[usb-proof]: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/380457208fb02256dd8d89a4223831e7483ef0f9/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md
[salt101]: https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101
[pr545]: https://github.com/QubesOS/qubes-core-admin-client/pull/545
[i11383]: https://github.com/QubesOS/qubes-issues/issues/11383
[i11401]: https://github.com/QubesOS/qubes-issues/issues/11401
[i11402]: https://github.com/QubesOS/qubes-issues/issues/11402
[p12]: ../../patches/verified/ecosystem-xenstored-20261211/12-qubes-core-qubesdb-zero-freed-entries-and-slack.patch
[p13]: ../../patches/verified/ecosystem-xenstored-20261211/13-qubes-core-admin-getdate-timeout-and-singleflight-v2.patch
[p14]: ../../patches/verified/ecosystem-xenstored-20261211/14-qubes-core-admin-linux-dom0-gntalloc-limit-v2.patch
[p15]: ../../patches/verified/ecosystem-xenstored-20261211/15-qubes-core-admin-client-backup-security-v2.diff
[p16]: ../../patches/verified/ecosystem-xenstored-20261211/16-qubes-desktop-linux-manager-device-markup-v2.diff
[p17]: ../../patches/verified/ecosystem-xenstored-20261211/17-qubes-app-linux-usb-proxy-attached-backend.diff
[p18]: ../../patches/verified/ecosystem-xenstored-20261211/18-qubes-core-admin-feature-options-validation-v2.diff
[p19]: ../../patches/verified/ecosystem-xenstored-20261211/19-qubes-video-companion-reject-unsupported-port.diff
[p20]: ../../patches/verified/ecosystem-xenstored-20261211/20-qubes-video-companion-core3ext-qdb-hardening-v2.diff
[p21]: ../../patches/verified/ecosystem-xenstored-20261211/21-qubes-builder-rpm-google-chrome-https-repogpg.diff
[p22]: ../../patches/verified/ecosystem-xenstored-20261211/22-qubes-vmm-xen-stubdom-linux-0005-rate-limit-surface-allocation-failure-logs.patch
[p23]: ../../patches/verified/ecosystem-xenstored-20261211/23-qubes-antievilmaid-label-v2.diff
[p24]: ../../patches/verified/ecosystem-xenstored-20261211/24-qubes-builderv2-rpmbuildinfo-names-v2.diff
[p25]: ../../patches/verified/ecosystem-xenstored-20261211/25-qubes-mgmt-salt-dom0-virtual-machines-sys-gui-nopw-v2.diff
[p26]: ../../patches/verified/ecosystem-xenstored-20261211/26-securedrop-workstation-usb-folder-v2.diff

Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5, the upstream update of 19 December reviewed by GPT 6.3 Astra.
