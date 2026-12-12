# Qubes core and dom0 tools: `qubes.GetDate` grant exhaustion, dom0 `gntalloc` limit, backup restore checks, device-name markup, `usb-proxy` and `qubes-video-companion` fixes, and the Anti Evil Maid label path

> **Upstream (checked 12 December 2026):** [`#11373`](https://github.com/QubesOS/qubes-issues/issues/11373) (open); [`QubesOS/qubes-core-admin#1016`](https://github.com/QubesOS/qubes-core-admin/pull/1016) (open); [`QubesOS/qubes-core-admin-linux#253`](https://github.com/QubesOS/qubes-core-admin-linux/pull/253) (open); [`#11383`](https://github.com/QubesOS/qubes-issues/issues/11383) (open); [`QubesOS/qubes-core-admin-client#545`](https://github.com/QubesOS/qubes-core-admin-client/pull/545) (open); [`#11384`](https://github.com/QubesOS/qubes-issues/issues/11384) (open); [`QubesOS/qubes-desktop-linux-manager#366`](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366) (open); [`#11379`](https://github.com/QubesOS/qubes-issues/issues/11379) (open); [`QubesOS/qubes-app-linux-usb-proxy#65`](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) (open); [`#11380`](https://github.com/QubesOS/qubes-issues/issues/11380) (open); [`QubesOS/qubes-video-companion#48`](https://github.com/QubesOS/qubes-video-companion/pull/48) (open); [`#11381`](https://github.com/QubesOS/qubes-issues/issues/11381) (open); [`QubesOS/qubes-video-companion#49`](https://github.com/QubesOS/qubes-video-companion/pull/49) (open); [`#11382`](https://github.com/QubesOS/qubes-issues/issues/11382) (open); [`QubesOS/qubes-antievilmaid#49`](https://github.com/QubesOS/qubes-antievilmaid/pull/49) (open); [`#11385`](https://github.com/QubesOS/qubes-issues/issues/11385) (open); [`QubesOS/qubes-builder-rpm#161`](https://github.com/QubesOS/qubes-builder-rpm/pull/161) (open); [`#11389`](https://github.com/QubesOS/qubes-issues/issues/11389) (open); [`QubesOS/qubes-mgmt-salt-dom0-virtual-machines#101`](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/pull/101) (open); [`#11390`](https://github.com/QubesOS/qubes-issues/issues/11390) (open); [`QubesOS/qubes-builderv2#272`](https://github.com/QubesOS/qubes-builderv2/pull/272) (open); [`QubesOS/qubes-core-qubesdb#89`](https://github.com/QubesOS/qubes-core-qubesdb/pull/89) (open); [`QubesOS/qubes-core-admin-addon-whonix#32`](https://github.com/QubesOS/qubes-core-admin-addon-whonix/pull/32) (open).

A compromised `sys-net` (the default clock qube) can stall `qubes.GetDate` calls until dom0 runs out of grant pages, after which new qubes and new dom0-to-qube qrexec calls fail. That is the most important item here, and it is availability only. The rest are reliability bugs, cosmetic spoofing, and two narrow path bugs in Anti Evil Maid and `qubes-builderv2`.

None of these reaches the Qubes security bulletin bar, so all of them sit in folder `02`. Several claims from the first audit pass were refuted or downgraded in review; they are listed at the end.

| | |
|---|---|
| **Classification** | Folder `02`. Highest item MEDIUM (availability, needs a compromised clock qube). |
| **Affected versions** | `qubes-core-admin` `main` `e27c86b604ad`, `qubes-core-admin-linux` `main` `f2120f69f8fa`, `qubes-core-qubesdb` `ec6e82998c4a`, `qubes-core-admin-client` `9bd168a0688e`, `qubes-desktop-linux-manager` `d5aefb9de99c`, `qubes-app-linux-usb-proxy` `main` `4591e95c053a`, `qubes-video-companion` `b9a06e94a758`, `qubes-builder-rpm` `0839bbf74a8a`, `qubes-antievilmaid` `c085d776c499`, `qubes-builderv2` `12fc331b`, `qubes-mgmt-salt-dom0-virtual-machines` `e0836d54`, `securedrop-workstation` `b7f8edbd`. All were still upstream `HEAD` on 11 December 2026. |
| **How it was proven** | Unit tests against the real upstream code (pre-fix fail, post-fix pass), container runs, a QEMU qtest build for the stubdomain log flood, and read-only checks on the live Qubes 4.3.2 dom0 (`gntalloc` limit, `/run/qubes` permissions, `qvm-sync-clock` with dom0 as clock qube). No exhaustion attack, restore, or AEM boot was run live. |
| **Verified fix** | Patches [`12`](../../patches/verified/ecosystem-xenstored-20261211/12-qubes-core-qubesdb-zero-freed-entries-and-slack.patch) to [`26`](../../patches/verified/ecosystem-xenstored-20261211/26-securedrop-workstation-usb-folder-v2.diff) in [`patches/verified/ecosystem-xenstored-20261211/`](../../patches/verified/ecosystem-xenstored-20261211/README.md). Where review found a bug in the first patch, only the revised `v2` is published. |

## Findings, most important first

| # | Component | What breaks | Verdict | Evidence | Patch |
|---|---|---|---|---|---|
| 1 | `qubes-core-admin` `qubes.GetDate`, `qvm-sync-clock` | dom0 waits forever on the clock qube. Each waiting call holds a `qrexec-client` with 33 dom0 grant pages, and the default pool is 1,024 pages, so about 31 stalled calls exhaust it. A compromised clock qube (`sys-net` by default) can cause this. An ordinary qube can't stall the call. | MEDIUM, availability | Source and unit tests. The live dom0 shows `/sys/module/xen_gntalloc/parameters/limit = 1024`. The exhaustion itself was not run live. | [`13`](../../patches/verified/ecosystem-xenstored-20261211/13-qubes-core-admin-getdate-timeout-and-singleflight-v2.patch) (v2) |
| 2 | `qubes-core-admin-linux` dom0 `xen_gntalloc` | dom0 keeps the 1,024-page default, which also caps running qubes (3 pages each for QubesDB) and parallel qrexec calls | Hardening for item 1 | `kmod` option-order test, unit tests | [`14`](../../patches/verified/ecosystem-xenstored-20261211/14-qubes-core-admin-linux-dom0-gntalloc-limit-v2.patch) (v2) |
| 3 | `qubes-antievilmaid` | An AEM stick relabelled `aem/../../../lib` makes dom0's sealing service write outside `/var/lib/anti-evil-maid` and mount the stick over `/usr/lib` during sealing. The user still sees the correct secret. Needs external-media AEM and access to the stick. | MEDIUM | Container simulation using the real `anti-evil-maid-lib` and the exact path lines of `anti-evil-maid-seal`. No TPM unseal, no dom0 code execution shown. | [`23`](../../patches/verified/ecosystem-xenstored-20261211/23-qubes-antievilmaid-label-v2.diff) (v2) |
| 4 | `qubes-core-admin-client` backup restore | Inner `tar` errors give exit 0, so a truncated restore looks clean. `--verify-only` doesn't notice missing archives (already public as qubes-issues#3498). A BackupVM can pick `scrypt` parameters before authentication and pin a dom0 core. | Reliability; the `scrypt` item is LOW (DoS during a user-started restore) | Full `qubes-core-admin-client` suite with `ENABLE_SLOW_TESTS=1` (892 tests) passes; 12 new tests | [`15`](../../patches/verified/ecosystem-xenstored-20261211/15-qubes-core-admin-client-backup-security-v2.diff) (v2) |
| 5 | `qubes-app-linux-usb-proxy` `main` | Since 10 December 2026 (unreleased, not in 4.3.8), attached devices are recorded with the frontend as backend. `qvm-usb detach` fails, and dom0 reads the device description from the frontend's QubesDB. | Functional regression, low security impact | 16 of 16 `TC_30_USBProxy_core3` tests; **corrected 12 Dec 2026:** also shown live on bare-metal Qubes OS 4.3.2 ([proof](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/380457208fb02256dd8d89a4223831e7483ef0f9/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md)) | [`17`](../../patches/verified/ecosystem-xenstored-20261211/17-qubes-app-linux-usb-proxy-attached-backend.diff) |
| 6 | `qubes-core-admin` `main` `CheckWithTemplate*` | A `+feature+anything` suffix is ignored and the call returns `feature`. Only custom deny-then-allow policies are affected; no shipped policy is. Unreleased (`main` only). | Downgraded | `test_313` fails before, passes after; same 35 environment-only failures before and after | [`18`](../../patches/verified/ecosystem-xenstored-20261211/18-qubes-core-admin-feature-options-validation-v2.diff) (v2) |
| 7 | `qubes-video-companion` sender | An unsupported webcam port id is logged but not refused, so the dom0 widget shows the camera as unattached. The dom0 `ask` prompt and the `sys-usb` tray icon still apply. | Downgraded | 5 of 5 tests after, 1 of 5 before | [`19`](../../patches/verified/ecosystem-xenstored-20261211/19-qubes-video-companion-reject-unsupported-port.diff) |
| 8 | `qubes-video-companion` dom0 extension | Malformed QubesDB entries from `sys-usb` raise exceptions that break webcam listing. `qubesd` keeps running. | Crash hardening | Unit tests | [`20`](../../patches/verified/ecosystem-xenstored-20261211/20-qubes-video-companion-core3ext-qdb-hardening-v2.diff) (v2) |
| 9 | `qubes-desktop-linux-manager` device widget | USB product names are shown as Pango markup, so a USB device can change colour, size or text of its own entry | Cosmetic spoofing | Chain test from raw QubesDB bytes to the GTK label | [`16`](../../patches/verified/ecosystem-xenstored-20261211/16-qubes-desktop-linux-manager-device-markup-v2.diff) (v2) |
| 10 | QEMU stubdomain GUI (`qubes-vmm-xen-stubdom-linux`) | A refused display size or a failed grant allocation is logged on every refresh: 42 identical lines in 1.8 s | Log flood in the qube's own stubdomain | QEMU 9.0.2 qtest with a grant shim; 8 of 8 VGA cases pass after | [`22`](../../patches/verified/ecosystem-xenstored-20261211/22-qubes-vmm-xen-stubdom-linux-0005-rate-limit-surface-allocation-failure-logs.patch) |
| 11 | `qubes-core-qubesdb` | Freed entries, watches and buffer slack keep their old bytes | Hygiene, no security impact shown | `make -C tests test SANITIZE=1` | [`12`](../../patches/verified/ecosystem-xenstored-20261211/12-qubes-core-qubesdb-zero-freed-entries-and-slack.patch) |
| 12 | `qubes-builderv2` `update-rpmbuildinfo` | A build cage can make the signing host hash and sign `../` paths | Hardening; the cage's packages are signed anyway | Container re-sign and traversal tests | [`24`](../../patches/verified/ecosystem-xenstored-20261211/24-qubes-builderv2-rpmbuildinfo-names-v2.diff) (v2) |
| 13 | `qubes-mgmt-salt-dom0-virtual-machines` `sys-gui` | With a passwordless dom0, the GUI qube's `user` gets password `123456`. A locked (`!!`) dom0 user breaks pillar rendering. | Hardening | PyYAML render test | [`25`](../../patches/verified/ecosystem-xenstored-20261211/25-qubes-mgmt-salt-dom0-virtual-machines-sys-gui-nopw-v2.diff) (v2) |
| 14 | `qubes-builder-rpm` Google Chrome repo | The template's `google-chrome.repo` uses `http://` and a stale key. It ships disabled, and with the old key installs fail closed. | Functional bug, no security impact shown | Real `dnf` in a Fedora 44 container, offline check of the official template image | [`21`](../../patches/verified/ecosystem-xenstored-20261211/21-qubes-builder-rpm-google-chrome-https-repogpg.diff) |
| 15 | `securedrop-workstation` | USB folder names with spaces are rejected | Functional bug only (security claim refuted, see below) | `ruff` clean, new test | [`26`](../../patches/verified/ecosystem-xenstored-20261211/26-securedrop-workstation-usb-folder-v2.diff) (v2) |

## What the revised patches fix compared with the first versions

| Patch | Problem found in the first version |
|---|---|
| `13` GetDate | `qvm-sync-clock` crashed with `TypeError` when dom0 is the clock qube, because the dom0-to-dom0 call passes extra arguments to `subprocess.Popen()`. Shown live in dom0 with a harmless call. |
| `14` gntalloc | The file sorted after admin files in `/etc/modprobe.d`, so it silently overrode them. v2 names it `00-qubes-xen-gntalloc.conf`, and `%post` only writes sysfs on a Xen dom0. |
| `15` backup | Dropping `scrypt -f` brought back qubes-issues#4683 ("would take too much CPU time" on normal laptops). The completeness check broke 6 R2/R3 restore tests. Raising on the first `tar` error skipped all later qubes. |
| `16` device widget | Missed the "Detach from ... with ..." label. |
| `18` feature options | Changed the feature-name character set, which was unrelated. |
| `20` QVC dom0 | Called a helper that only exists in `qubes-core-admin` 4.3.50 and later, without a version requirement. |
| `23` AEM | Narrowed to the label check, the symlink refusal, `nosuid,nodev,noexec` mounts and the slot glob. |
| `24` builderv2 | Broke re-signing of already signed `.buildinfo` and `.changes` files and needed a new Python dependency. |
| `25` Salt | An unquoted `!` rendered as `None`. |
| `26` SecureDrop | Failed the repository's `ruff` check and dropped `sudo=True`. |

## Am I affected?

In dom0:

```sh
cat /sys/module/xen_gntalloc/parameters/limit   # 1024 means the default small pool (items 1 and 2)
qubes-prefs clockvm                             # the clock qube that could stall GetDate
rpm -q anti-evil-maid 2>/dev/null && lsblk -o NAME,LABEL | grep -i aem   # item 3: AEM installed, check stick labels
```

Item 3 needs a stick label made only of `aem` plus letters, digits, `=`, `.` and `-`. Any `/` in the label is a sign of tampering.

## Workarounds

For items 1 and 2, raise the dom0 grant pool now and keep it across reboots. This was not run on the lab dom0.

```sh
echo 65536 | sudo tee /sys/module/xen_gntalloc/parameters/limit
echo 'options xen_gntalloc limit=65536' | sudo tee /etc/modprobe.d/qubes-gntalloc-local.conf
```

Check with `cat /sys/module/xen_gntalloc/parameters/limit`, which should print `65536`. This doesn't stop a stalled clock qube from piling up calls; it only raises the ceiling. If time sync stops working, restart the clock qube.

For item 3, keep the AEM stick in your possession and check its label before booting.

## Refuted and downgraded claims

| Claim from the first pass | Outcome |
|---|---|
| `securedrop-workstation` leaks the journalist key through a `0644` file in `/tmp` and lets a USB path cross a boundary | **Refuted.** Everything runs in single-user dom0, and the USB path comes from `vault` and only drives commands in `vault`. Only the space-in-label bug is real. |
| AEM: `synctpms` deletion through a stick symlink, missing mount flags, `0644` secrets | Downgraded to hardening or refuted. GNU `cp -r` does not follow symlinks, as the first pass assumed. |
| `qubes-builderv2` forged `InRelease` through the shared signing key | Downgraded. A compromised cage already gets its packages signed. |
| `sys-gui` `rc.local` password-hash leak | Refuted. The same hash is in the GUI qube's `/etc/shadow` by design, and `user` there has passwordless root. |
| QubesDB freed-memory residue leads to dom0 memory corruption | Not shown. Residue is real; no controlled pointer or corruption was demonstrated. |
| `qubes-core-admin-addon-whonix#32` broke CI | **Refuted.** The same four jobs fail on unmodified `main` (missing `qubes-core-dom0 >= 4.4.1` in the install environments and non-reproducible builds). Build and `pylint` pass. |
| Backup `scrypt` header exhausts dom0 memory | Downgraded. A huge allocation fails at once; the real effect is CPU time during a restore the user started and can cancel. |

## What was not tested

No live grant-pool exhaustion, no live backup restore with the v2 patch, no GUI test on a real dom0 display, no real TPM or AEM boot, and no live `sys-usb` webcam or USB detach run.
