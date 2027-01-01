# Wave 55 defensive fixes for three Qubes OS components (tracker only)

This bundle holds three small hardening fixes. Each closes a low-impact bug. None is a QSB candidate, and we rate all three `[sec:low]`. The `qubes-core-admin` and USB proxy bugs only affect availability, and the USB proxy one also needs a privileged `admin-local-rwx` caller whose stock policy is empty. The split GPG bug is in an opt-in service and needs a client qube that was already authorized, and by default the user confirms each signing request. They cover the block device code in `qubes-core-admin`, the USB proxy and the split GPG service.

## Why these stay in the tracker

We opened no upstream pull requests or issues for them. Each finding is outside QSB scope and rated `:low`, and the Qubes maintainers have asked for fewer minor submissions. The patches are published here so a maintainer can take them if they want them.

## The three fixes

### qubes-core-admin, `qubes/ext/block.py`

A guest publishes block devices in its own QubesDB tree, and dom0 reads the `parent` key of each one. If the parent keys form a loop, or the chain is very deep, `BlockDevice.device_id` recurses until Python raises `RecursionError`. Every step costs about three QubesDB calls, so one event costs thousands. The error also fires before the device cache is updated, so the next write to the tree repeats the whole cost. `qvm-device block list` fails while this persists.

The fix adds `MAX_PARENT_DEPTH = 8` and walks the chain once, in linear `O(d)` time. A loop, or a chain longer than 8 parents, counts as "no parent". An 8-link chain needs 9 reads and still returns `:8:7:6:5:4:3:2:1:0`.

Impact is availability only. `qubesd` stays alive, and nothing is disclosed or bypassed.

### qubes-app-linux-usb-proxy, `qubesusbproxy/core3ext.py`

The device lookup never checked the port id against the pattern that the device listing already uses. Its QubesDB prefix also lacked a trailing slash, so a lookup for one hub port matched every port below that hub. The policy helper also put an unchecked port id into a policy file name. An upper-case id makes qrexec reject the file, and qrexec then denies every call until the service ends.

The fix validates the id in the lookup and anchors the pattern with `\A` and `\Z`. The fix also adds the trailing `/` and makes the policy helper reject an unsafe id.

The caller needs the privileged `admin-local-rwx` include, and the stock policy for it is empty. The worst case is a denial of service. An upper-case id makes qrexec deny every call until the service ends. A hub prefix match makes `usb-export` unbind the hub driver without probing it again. The devices behind the hub then stay disconnected until it is re-probed or reset.

### qubes-app-linux-split-gpg2, `splitgpg2/__init__.py`

The `qubes-auto-keyring` refresh compared only the modification time of the source keyring directory. Deleting a secret subkey through the GnuPG agent changes `private-keys-v1.d` but not that directory. A new session then kept the stale keyring and could still sign with the deleted subkey.

The fix compares the newest change in the source, including `private-keys-v1.d`, with a stamp file kept in the auto keyring. The stamp is written only when both the exporter and the importer exit 0, so a failed import is retried on the next load. The rebuild runs under an exclusive `flock` lock file.

The service is opt-in. The attacker must already be an authorized client qube that had access to the subkey before it was deleted. By default every signing request also asks the user for confirmation.

## What was tested

Everything ran as local tests on source checkouts. Nothing ran on a live Qubes OS system.

| Component | Result on the fixed tree | Result before the fix |
|---|---|---|
| `qubes-core-admin`, `devices_block.py` | 62 passed | loop tests raise `RecursionError`, and the 16-link deep-chain test fails with `AssertionError` because the full chain is returned instead of `:0` |
| `qubes-app-linux-usb-proxy`, unit class | 22 passed | hub prefix, invalid lookup and invalid policy tests fail |
| `qubes-app-linux-split-gpg2`, full suite | 30 passed, 1 existing skip, run twice | removed-subkey, lock and failed-import tests fail |

The `RecursionError` in `qubes-core-admin` was reproduced on the unpatched source in those local tests. The fixed code was also run only in local unit tests. The usb-proxy tests use mocks, with no physical USB device and no dom0. The split-gpg2 tests use GnuPG 2.4.4 with temporary keyrings, and a failed import is simulated with `false`.

Not tested: any live dom0 run of the patched packages, real USB hardware, a real `qubes.Gpg2` client, and packaged builds. Tools: Python 3.12.3, pytest 7.4.4, GnuPG 2.4.4 and git 2.43.0. Linting ran on the changed files: pylint and black for `qubes-core-admin`, and pylint and mypy for `qubes-app-linux-split-gpg2`.

An independent code review found two real problems in the first version. The split-gpg2 fix wrote its stamp even after a failed import, and the core-admin fix read 45 parents for an 8-link chain, where 9 are needed. Both are fixed in the patches below. Rounds 2 and 3 confirmed the fixes, the tests and the exported patches. Round 2 opened with `VERDICT: FAIL` only because the brief asked split-gpg2 test 016 to pass on the base tree, where no lock file exists. Round 3 confirmed artifact identity under the corrected criterion and returned `VERDICT: PASS`.

## Commits, trees and checksums

All commits are authored and committed by `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Each repository has one fix commit followed by one tests-only commit. These values match `MANIFEST.json`.

| Repository | Base commit | Base tree | Fix commit | Fix tree | Head commit | Head tree |
|---|---|---|---|---|---|---|
| `qubes-core-admin` | `8e45f31d198d5e70a991e77ab38395ea60424ada` | `b02de1a9186028ebc5aa2548dac1b26e0ff15b00` | `896a8b0069b9211b287c0c932727857e60416b97` | `e3dea76321ca470fe6dfa5c85641a23f25fc2343` | `33c5f00f01f5d3a3af236d401d195150dd45a202` | `c7bb6622183ebb9fb55325f73cf40c2b873c040b` |
| `qubes-app-linux-usb-proxy` | `7c09f19ec50519fafa578d7edace23e6f8be8760` | `512bfde5f46130ca17f2dddcba10c9f819d98fab` | `fd8d268c82dce0b86863445606c2e439a62bac78` | `497a6f2d40cdd7396e5014ccb0793efa59a1f4de` | `c004c74318610a15ec2403e62145021065becdcb` | `995ad33b598858323975a9be44ca3698aa06b621` |
| `qubes-app-linux-split-gpg2` | `c72f19ce425e16f5120322422c52ad1568ffcbb2` | `0e1afd27a537e5048fa5cb11021ad2b65edc0ff6` | `6cab20afdb9ea0ebaf77fc77018a4ea0899c8fe8` | `aa0af3371d5066d200f62c0680eee7b24f91dc69` | `7334a69a4823a25c42a718950f737f17a8745992` | `818a9ff0f5f4077061134c8975aef184ab290730` |

| Patch | SHA-256 |
|---|---|
| `0001-ext-block-ignore-a-parent-loop-or-chain-that-never-e.patch` | `527d1df60809195689cb6972688815b91b47bb26152dc6d0b9afbfaae8d48317` |
| `0002-tests-block-device-with-a-looping-or-too-deep-parent.patch` | `e9ecfc340bd8be84daa1afbefbe67cd5b71e348b140fdcc2ef46680163b2a556` |
| `0001-usbproxy-validate-the-port-id-in-device-get-and-the-.patch` | `e02690d3971ae4213c191227c5feac3421d65fab1e6a37bf9ec86a087cfa78a1` |
| `0002-tests-USB-device-get-with-a-hub-or-an-invalid-port-i.patch` | `90b91a50876830b7000b454c017238decd8bafa0423f1eac569ea5a6fc33993f` |
| `0001-splitgpg2-refresh-the-subkey-keyring-when-a-secret-k.patch` | `1d505619586b1b341018278de601d0b88366b8bbb3bec1e354e779681f52b0b3` |
| `0002-tests-rebuild-of-the-subkey-keyring-after-a-secret-s.patch` | `03aa8d36fa3887cf25ae25b6d97f91ad80a4be7590c796f82b9d794c4804773e` |

## Files

- [`patches/qubes-core-admin/0001-ext-block-ignore-a-parent-loop-or-chain-that-never-e.patch`](patches/qubes-core-admin/0001-ext-block-ignore-a-parent-loop-or-chain-that-never-e.patch)
- [`patches/qubes-core-admin/0002-tests-block-device-with-a-looping-or-too-deep-parent.patch`](patches/qubes-core-admin/0002-tests-block-device-with-a-looping-or-too-deep-parent.patch)
- [`patches/qubes-app-linux-usb-proxy/0001-usbproxy-validate-the-port-id-in-device-get-and-the-.patch`](patches/qubes-app-linux-usb-proxy/0001-usbproxy-validate-the-port-id-in-device-get-and-the-.patch)
- [`patches/qubes-app-linux-usb-proxy/0002-tests-USB-device-get-with-a-hub-or-an-invalid-port-i.patch`](patches/qubes-app-linux-usb-proxy/0002-tests-USB-device-get-with-a-hub-or-an-invalid-port-i.patch)
- [`patches/qubes-app-linux-split-gpg2/0001-splitgpg2-refresh-the-subkey-keyring-when-a-secret-k.patch`](patches/qubes-app-linux-split-gpg2/0001-splitgpg2-refresh-the-subkey-keyring-when-a-secret-k.patch)
- [`patches/qubes-app-linux-split-gpg2/0002-tests-rebuild-of-the-subkey-keyring-after-a-secret-s.patch`](patches/qubes-app-linux-split-gpg2/0002-tests-rebuild-of-the-subkey-keyring-after-a-secret-s.patch)
- [`MANIFEST.json`](MANIFEST.json), the commit, tree and checksum record
- [`verification.log`](verification.log), the before and after test output
- [`code-review.md`](code-review.md), the independent code review record

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding hunt | Gemini 4 Neon and Gemini 4 Carbon |
| Verification and downgrade to `[sec:low]` | Gemini 4 Carbon |
| Fixes and tests | Claude Sonnet 5.5 |
| Code review of the diffs, tests and exports (Rounds 1 to 3) | GPT-6.3 Astra |
| Text of this page | Claude Sonnet 5.5 |
| Review of this text | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon and Carbon hunted, and Carbon verified. Claude Sonnet 5.5 wrote code, tests and text. GPT-6.3 Astra reviewed code and Neon reviewed text. No hand check.
