# SecureDrop Workstation, installed and checked from the inside (14 and 15 December 2026)

These logs back five findings without security impact and the clean results of one audit run. A qube outside SecureDrop could start an `sd-viewer` disposable and write from it to `sd-log`. `sd-gpg` could write to `sd-log`. Salt copied the Journalist Interface's client-auth key into management disposables. The updater crashed on malformed progress values. A source that a sync deleted could come back with a new key. The [audit notes][notes] explain the verdicts. The security finding of the same audit, a USB device with a keyboard function, has its [own proof page][usb].

## Setup

| | |
|---|---|
| System | Qubes OS 4.3.2 in a KVM virtual machine: Xen 4.19.6, dom0 kernel 6.18.64-1, `qubes-core-dom0` 4.3.53, `qubes-core-qrexec-dom0` 4.3.15, `qubes-mgmt-salt-dom0` 4.2.4 ([00-versions.log][versions], lines 10, 37 and 51 to 54) |
| SecureDrop in dom0 | `securedrop-workstation-dom0-config`, `securedrop-dom0-manager` and `securedrop-admin-dom0-config` 1.10.0~rc1-0.20261214061347, built from [`securedrop-workstation` at `b7f8edbd55`][sw], and the keyring 0.3.0 (lines 58 to 62) |
| SecureDrop in the templates | packages built from [`securedrop-client` at `72630be6f5`][sc], and the kernel 6.18.59-1-grsec-workstation (lines 474 to 534) |
| Install | the project's development target `make dev-all`, run as the dom0 user |
| Test data | a throwaway submission key and onion values, no SecureDrop server |
| KSM | on at the KVM host, off in dom0 |
| Re-runs on 16 December | the verifier's scripts for findings 05 and 06, run again against the same commits on an Ubuntu analysis host, with Python 3.12.3 and SQLite 3.45.1 |

Both commits were the heads of `main` on 14 December 2026. No result here depends on timing or memory.

## A qube outside SecureDrop starts an `sd-viewer` disposable (finding 01)

SecureDrop sets `sd-viewer` as the default disposable template of the system ([default-dispvm-listing.log][listing], lines 2 to 3). So qubes without their own setting get such a disposable when they ask for `@dispvm`.

| Check | Result | Log and lines |
|---|---|---|
| The test qube calls `sd-log` directly | `Request refused` | [03-attacker-non-sdw-dispvm.log][f01a], 5 |
| The test qube calls `@dispvm` | allowed; the disposable `disp1217` reports `VM_CONFIG_MIME=sd-viewer`, and its `securedrop.Log` call returns 0. The read-back from `sd-log` timed out. | [03-attacker-non-sdw-dispvm.log][f01a], 7 to 17 |
| The same call repeated | the marker arrives in `sd-log` under `QubesIncomingLogs/disp8544/` | [verify-finding-01.log][f01b], 2 to 8 |
| With the test change | `Request refused`, and no marker | [verify-finding-01.log][f01b], 11 to 17 |
| SecureDrop's own call with the test change | `sd-app` to `@dispvm:sd-viewer` is accepted; the viewer didn't open within the timeout (`OPEN_RC=124`) | [verify-finding-01.log][f01b], 20 |
| Policy matrix | a simulated `sd-viewer` disposable has 10 grants, and the only one that `sys-net` lacks is `securedrop.Log` to `sd-log` | [matrix-diff.txt][mdiff], 1 to 3 |

The arm with the test change undone didn't run here. The verifier repeated this finding with all three arms and with `sys-net` as the caller, but those logs were lost before publication. Only its [final.log][final01] survives, which shows `sys-net` refused under the test change (lines 9 to 15). The test change is [01-dispvm-tag-policy-denies.patch][p01].

## The Journalist Interface key in the Salt tree (finding 02)

| Check | Result | Log and lines |
|---|---|---|
| dom0's Salt tree | `/srv/salt/securedrop_salt/config.json` holds the onion address and the client-auth key | [04-salt-config-leak.log][f02a], 2 to 18 |
| The function that stages Salt files for a management disposable | the staged copy has the key for each target it was called with: `sys-usb`, two SecureDrop templates and `untrusted` | [04-salt-config-leak.log][f02a], 22 to 27 |
| The target qubes afterwards | no copy of the file is left in them | [04-salt-config-leak.log][f02a], 30 to 36 |
| Three arms | key staged, then not staged with the test change (`keys=['environment']`), then staged again | [verify-finding-02.log][f02b], 2 to 21, 24 to 31 and 54 to 73 |
| Values that `sd-proxy` and `sd-app` need, with the test change | both still set | [verify-finding-02.log][f02b], 51 to 52 |

`untrusted` was a test target: SecureDrop itself stages files for its own qubes and `sys-usb`. The script's check of four Salt states didn't run, because `qubesctl` rejected one of its options (lines 35 to 50). The verifier ran a real Salt state for `sd-log` and found the key rendered inside the management disposable `disp-mgmt-sd-log`. That log was lost before publication, and the result comes from the verifier's notes. The test change is [02-no-hidserv-secret-in-salt-tree.patch][p02].

## `sd-gpg` writes to `sd-log` (finding 03)

| Arm | Result | Lines of [verify-finding-03.log][f03] |
|---|---|---|
| As installed | `sd-gpg -> sd-log rc=0`, and the marker is stored under `QubesIncomingLogs/sd-gpg/` | 2 to 4 |
| Test change | `Request refused`, and no marker | 7 to 9 |
| Must keep working, with the test change | `sd-app` still logs, and `sd-gpg` still gets its key from dom0 | 12 to 14 |
| Test change undone | allowed and stored again | 16 to 18 |

The test change is [03-deny-sd-gpg-to-sd-log.patch][p03].

## The updater on malformed progress values (finding 05)

| Check | Result | Log and lines |
|---|---|---|
| Progress `inf`, progress `nan`, a line for an unknown qube | `OverflowError`, `ValueError`, `KeyError` | [10-sdw-updater.log][f05a], 4 to 6, and [verify-finding-05.log][f05b], 3 to 5 |
| A network check returning invalid UTF-8 | `UnicodeDecodeError` | [10-sdw-updater.log][f05a], 7, and [verify-finding-05.log][f05b], 7 |
| Test change, then undone | each call returns, then each crashes again | [verify-finding-05.log][f05b], 11 to 20 and 23 to 29 |
| Re-run of the whole template update with a stand-in `qubes-vm-update` | normal progress returns `UPDATES_OK`; `inf` with no later output returns `UPDATES_FAILED`; `inf` followed by 200,000 bytes of output was still running after 45 seconds | [f05-check.log][f05c], 30 to 33 |

The first run called the updater's functions in dom0 on the installed module, not through its window. The re-run used the module from the audited commit, with stand-in `qubes-vm-update` and `qvm-run` programs, and no Qubes system. The test change is [05-sdw-updater-defensive-parsing.patch][p05].

## A source deleted by a sync comes back with a new key (finding 06)

| Check | Result | Log and lines |
|---|---|---|
| In `sd-app`, with the shipped migrations and a scratch database | changing a key in place is blocked; deleting and re-adding the source with a new key is accepted | [verify-finding-06.log][f06a], 1 to 8 |
| Test change, then undone | blocked, then accepted again | [verify-finding-06.log][f06a], 9 to 18 |
| The client's real schema in SQLite | the stored key after the re-add is the new one | [verify-finding-06-sqlite-harness.log][f06b], 4 to 9 |
| Re-run with the client's statements in sync order | a reply would be encrypted to the new key | [f06-check.log][f06c], 1 to 9 |

Line 7 of [verify-finding-06.log][f06a] also reports a re-added item as a bypass. The verifier found no effect there: a sync that deletes an item removes its row, its text and its files, so a re-added item starts empty, like a new one. The test change is [06-securedrop-client-pin-source-keys-and-items.patch][p06]. The same issue is open upstream as [securedrop-client#3776][3776].

## Checked and found clean

| Area | Result | Log and lines |
|---|---|---|
| Installed policy | 3003 allow, 4883 ask and 474562 deny decisions over every service, source and target | [01-policy-matrix.log][matrix], 2 to 5, and [matrix-u37.json][matrixjson] |
| Root in a copy of `sd-proxy` | 28 calls; only `securedrop.Log` to `sd-log` and stock dom0 services allowed | [06-attacker-sd-proxy.log][proxy] |
| Root in a copy of `sd-devices` | the same 28 calls, the same result | [07-attacker-sd-devices.log][devices] |
| Root in an `sd-viewer` disposable | the same 28 calls, the same result; AppArmor enforces 26 profiles | [05-attacker-sd-viewer.log][viewer], 44 to 46 |
| `sd-log` storage | a forged syslog line lands in the sender's own folder, escape bytes are stored as `.`, and a 1,200-byte line is stored as lines of 1,000 and 217 bytes | [05-attacker-sd-viewer.log][viewer], 84 to 90 and 104 |
| Preloaded viewer disposables | each served one call; a new one was preloaded after each use | [05-attacker-sd-viewer.log][viewer], 114 to 126, and [verify-finding-01.log][f01b], 2 and 11 |
| Root in `sd-gpg` | 28 calls; allowed were fetching its key from dom0 (`securedrop.GetSecretKeys`, by design), `securedrop.Log` (finding 03) and stock dom0 services | [08-sd-gpg-and-vaults.log][gpg], 5 and 21 |
| vm-config values | only `sd-proxy` sees the origin and its key; `sd-app` sees the key fingerprint, not the key | [02b-vm-config-multiread.log][vmc2], and [02-vm-config-dump.log][vmc] |
| dom0 package files | owned by root, none writable by others | [pkg-repo-audit.log][pkgs], from lines 109 and 166 |
| After the tests | `rpm -V` clean for all five SecureDrop packages in dom0 | [12-final-rpm-verify.log][rpmv] |

## Not completed in this run

- A sync of the client against a stand-in server: the export of the public key from `sd-gpg` timed out ([11-e2e-lifecycle.log][e2e], line 3).
- An export of a real file to a USB drive, and probes from `sd-admin`, which didn't start in the remaining memory.
- A check that opened two submissions and compared which disposable got which.
- The updater through its window. See the later audit's [live checks][u58].

## Files

| Folder | What it holds |
|---|---|
| `logs/` | the run's logs, named by step, linked from the sections above; `rerun-2026-12-16/` holds the two re-runs |
| `scripts/` | the policy-matrix scripts ([u37_policy_matrix.py][s1], [u37_matrix_report.py][s2]) and the SQLite harness of the first run ([f06_sqlite_harness.py][s3]), by the finder, and the two check scripts of the verifier ([f05_check.py][scripts], [f06_check.py][s4]) |
| `test-changes/` | the finder's prototype changes used in the "test change" arms, linked from the sections above; they are test material, not proposed fixes |

The two check scripts need only a checkout of the project and touch no Qubes system. The policy-matrix scripts read the policy in dom0.

## How the logs were prepared

The logs retain the original output except for these changes:

| In the run | Here |
|---|---|
| five qube names and one policy filename from other tests on the same system | `other-test-1` to `other-test-6`; some columns of `00-versions.log` shift because the new names are longer |
| the build folder on the analysis host | `<build dir>` |
| the name and boot ID of the analysis host | `<analysis host>`, `<removed>` |
| the checkout path in the tracebacks of the re-run | `<checkout dir>` |
| an internal lane name at the start of the docstring of `f05_check.py` | removed |

Names containing `u37` or `U37` retain the audit's internal name.

[notes]: ../../docs/audits/exp-u37-2026-12-14.md
[usb]: ../freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/README.md
[u58]: ../freedomofpress__securedrop-workstation__live-checks-2026-12-15/README.md#the-updater-window
[final01]: ../freedomofpress__securedrop-workstation__usb-attach-composite-keyboard/logs/final.log
[versions]: logs/00-versions.log
[listing]: logs/default-dispvm-listing.log
[f01a]: logs/03-attacker-non-sdw-dispvm.log
[f01b]: logs/verify-finding-01.log
[mdiff]: logs/matrix-diff.txt
[f02a]: logs/04-salt-config-leak.log
[f02b]: logs/verify-finding-02.log
[f03]: logs/verify-finding-03.log
[f05a]: logs/10-sdw-updater.log
[f05b]: logs/verify-finding-05.log
[f05c]: logs/rerun-2026-12-16/f05-check.log
[f06a]: logs/verify-finding-06.log
[f06b]: logs/verify-finding-06-sqlite-harness.log
[f06c]: logs/rerun-2026-12-16/f06-check.log
[matrix]: logs/01-policy-matrix.log
[matrixjson]: logs/matrix-u37.json
[proxy]: logs/06-attacker-sd-proxy.log
[devices]: logs/07-attacker-sd-devices.log
[viewer]: logs/05-attacker-sd-viewer.log
[gpg]: logs/08-sd-gpg-and-vaults.log
[vmc]: logs/02-vm-config-dump.log
[vmc2]: logs/02b-vm-config-multiread.log
[pkgs]: logs/pkg-repo-audit.log
[rpmv]: logs/12-final-rpm-verify.log
[e2e]: logs/11-e2e-lifecycle.log
[scripts]: scripts/f05_check.py
[s1]: scripts/u37_policy_matrix.py
[s2]: scripts/u37_matrix_report.py
[s3]: scripts/f06_sqlite_harness.py
[s4]: scripts/f06_check.py
[p01]: test-changes/01-dispvm-tag-policy-denies.patch
[p02]: test-changes/02-no-hidserv-secret-in-salt-tree.patch
[p03]: test-changes/03-deny-sd-gpg-to-sd-log.patch
[p05]: test-changes/05-sdw-updater-defensive-parsing.patch
[p06]: test-changes/06-securedrop-client-pin-source-keys-and-items.patch
[3776]: https://github.com/freedomofpress/securedrop-client/issues/3776
[sw]: https://github.com/freedomofpress/securedrop-workstation/tree/b7f8edbd553f5f133546ec22c94fc290dfacb87e
[sc]: https://github.com/freedomofpress/securedrop-client/tree/72630be6f5c6b82df7a14c21273e08b33e7db009

Models used: finding, live runs and test changes by Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, verification and the two check scripts by Claude Opus 5.5, re-runs and this page by Claude Opus 5.5, text review and cuts by GPT 6.3 Astra and Gemini 4 Neon.

Written with AI assistance.
