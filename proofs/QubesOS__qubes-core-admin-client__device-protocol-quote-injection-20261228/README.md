# Proof: A USB device can hide that it is a keyboard in the dom0 device list

Finding: a malicious USB device can make dom0 list it without the Keyboard label. dom0 splits a device's serialized properties at every `='` and ignores quotes. A manufacturer string such as `x' _interfaces=` then adds a second property that replaces the real interfaces, and a string that ends in `=` can turn the whole device into an unknown device. A live Qubes OS 4.3.2 system showed both, with the QubesDB entries of such a device written from a qube.

Security grounds: the attacker is a malicious USB device on an uncompromised sys-usb. It controls its manufacturer, name and serial strings, and dom0 parses them as device properties, so it can wipe the interfaces, vendor, product and attachment that dom0 shows. The user still has to plug the device in and attach it. qubesd still enforces its device policy, and no code runs in dom0. Shown: a keyboard listed as `?******:` instead of `Keyboard:`, and the same entries listed correctly with the patched files. Not shown: a physical or emulated USB device, or any way to make the device pass as another type (the injected value was always empty in the tests).

The Keyboard label is lost on both `main` and `release4.3`. On `main`, `qui-devices` also shows an input device warning only if every interface of the device is an input interface ([source](https://github.com/QubesOS/qubes-desktop-linux-manager/blob/29328b587ebcd80ad524d02ff3253600e35747ee/qui/devices/backend.py#L310-L316)). The injection drops that warning, which a test of the widget code showed. This folder doesn't include that test, and `release4.3` has no such warning.

Fix: [QubesOS/qubes-core-admin-client#CLIENT_PR_NUM](https://github.com/QubesOS/qubes-core-admin-client/pull/CLIENT_PR_NUM) and [QubesOS/qubes-core-admin#ADMIN_PR_NUM](https://github.com/QubesOS/qubes-core-admin/pull/ADMIN_PR_NUM), for [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM).

## Repositories and commits

qubes-core-admin-client:

| Item | Value |
| --- | --- |
| Base, `main` | `e25f8150ed9631953c43d79fd1939bcd8ce3d510` |
| Commit 1, the fix | `d0f39982b5b3e43b7129a7d21beb5fe60ab2bcf3`, `qubesadmin/device_protocol.py` only |
| Commit 2, the tests | `4bce5abc5a80f1fa46f2354201109bdaf4dc3425`, `qubesadmin/tests/devices.py` only |
| Reviewed tree | `132fbb1f122780e5caa2f5c5e47fe500575d87e3`, both commits, unsigned |

qubes-core-admin:

| Item | Value |
| --- | --- |
| Base, `main` | `8e45f31d198d5e70a991e77ab38395ea60424ada` |
| Commit 1, the fix | `1e0ab6499af9dd12460660d747e119d9b675ecbf`, `qubes/device_protocol.py` only |
| Commit 2, the tests | `27fd04e2a0e8ffc92b02047bbf3e0610404fe790`, `qubes/tests/devices.py` only |
| Reviewed tree | `9b0169cc40f77d215731c4599cebd1870b10cbf6`, both commits, unsigned |

The trees are what was tested and reviewed. Signing the commits changes their hashes and leaves the trees as they are.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Live run on Qubes OS 4.3.2, [log](logs/live-qubes-4.3.2.log) | With the stock files, the second keyboard loses its label and the block device becomes unknown. With the patched files, both keyboards and the block device list correctly. The first keyboard is listed the same way in both runs. | A physical or emulated USB device. The commands that wrote the entries. |
| The same entries through the real classes in one process, [before](logs/qubesdb-entries-before.txt) and [after](logs/qubesdb-entries-after.txt) | The same descriptions as the live run, on the base trees and on the final trees of both repositories. The unknown block device reads `peripheral` there and `block` in the live log, because the script passes no device class. | dom0 itself. |
| Round trips through the real serializer and parser, [before](logs/repro-before.txt) and [after](logs/repro-after.txt) | Interface injection, vendor and product injection, a value ending in `=` and two backslash cases, on the base trees and on the final trees. | A live system. |
| Unit tests, [log](logs/unit-tests-with-and-without-fix.txt) | The 8 new tests pass with the fix. The 4 new tests of each repository fail when the production change is reverted. | |
| Device tests on `release4.3`, [log](logs/release4.3-device-tests.txt) | Both commits of each repository cherry-pick cleanly onto `release4.3`. The device tests pass, and the new ones fail without the production change. | The full suites on `release4.3`. |
| Old and new sides, [matrix](logs/compat-matrix.txt), [injection cases](logs/mixed-versions.txt) and [round trips](logs/fuzz-summary.txt) | Which strings read the same while only one side is updated, and which differ. | |

## The live run

The system ran Qubes OS 4.3.2 with these packages. KSM was off in dom0 (`DOM0_KSM=0`), which matters for timing and memory use and not for this test.

```text
qubes-core-dom0-4.3.51-1.fc41.noarch
python3-qubesadmin-4.3.35-1.fc41.noarch
qubes-usb-proxy-dom0-4.3.6-1.fc41.noarch
```

The log has two phases on one throwaway AppVM, which the script created and removed again. The original log uses a throwaway AppVM name. In the copy here it is `test-vm`, the name the issue and the pull requests use. The script wrote the QubesDB entries from inside the AppVM as the normal user (`GUEST_UID=1000`). It listed the devices in dom0, replaced the two `device_protocol.py` files, listed them again, and put the shipped files back.

The patched files are the shipped files of 4.3.51 and 4.3.35 with commit 1 of each pull request applied. I checked this by applying the two fix patches to the files at the `release4.3` tags and comparing the SHA-256 values with the log ([check](logs/patched-files-check.txt)). The log doesn't show a restart of qubesd. That doesn't change this result, because no string in the run contains a backslash, so only the client parser decides it. The in-process runs cover the qubesd side.

The log doesn't record the commands that wrote the entries. The strings of the second keyboard and of the block device come from the run's notes (`0781:5581 x\x27\x20_interfaces= Ultra SN1002` and `FlashDisk (self=)`). The first keyboard's entries and the interface lists in the issue are my reconstruction. The in-process check gives the same descriptions for them.

In this copy, the AppVM name and three internal labels are replaced by neutral text. Twelve lines differ from the original, and nothing else changed. The log keeps the terminal's color escape codes.

## Unit tests and static checks

| Check | Result |
| --- | --- |
| Client suite, [log](logs/client-suite.txt) | Without the fix, 910 tests with 12 failures and 2 errors. With it, 914 tests with the same 12 failures and 2 errors, and the 4 new tests pass. I didn't look into the 14. |
| Admin suite, 43 modules outside `integ`, [without](logs/admin-suite-without-fix.txt) and [with the fix](logs/admin-suite-with-fix.txt) | Without the fix, 1122 passed and 2 failed. With it, 1126 passed and the same 2 failed. |
| New tests with the production change reverted | 4 of 38 fail in the client device module and 4 of 58 in the admin one. |
| Device tests on `release4.3` | Admin v4.3.56: 51 pass without the commits and 55 with them. Client v4.3.36: 26 pass without and 30 with them. Without the production change, 4 new tests fail in each. |
| Admin, [static checks](logs/static-checks.txt) | `black -l80 --check` is clean and `pylint` rates the changed files 10.00/10. `mypy` prints the same 4 errors, all in other files, with and without the change. |
| Client, [static checks](logs/static-checks.txt) | `pylint` rates the changed files 10.00/10. |
| Whole-package `pylint` | The same import errors for modules that aren't installed, 5 in admin and 6 in client, with and without the change. |

## Old and new sides

An old side is the code without the fix, and a new side is the code with it. A value without a backslash is sent as before, so a new client reads it correctly from an old qubesd. Backslashes differ until both sides are updated:

| String | Old qubesd, new client | New qubesd, old client |
| --- | --- | --- |
| An ordinary string, a quote, one backslash in the middle | Read correctly | Read correctly |
| A value ending in `=` | Read correctly | Misparsed as before |
| Two backslashes in a row | Read as one | Shown as three |
| A backslash at the end | The device shows as unknown | Shown as two |
| A backslash before a quote inside the value | The device shows as unknown | Injectable as before |

A round trip of all 9331 strings of up to 5 characters over a six-character alphabet reads back correctly from a new qubesd in a new client. From an old qubesd, a new client misreads 2825 of them, and every one contains a backslash. An old client misreads 4166 of them from a new qubesd and 1555 from an old one ([summary](logs/fuzz-summary.txt)).

## Not covered

- A physical or emulated USB device. The entries are written from a qube, and the udev escaping path was read in the upstream sources and not run.
- A live Qubes OS `main` system, and a test of the `qui-devices` widget code in this folder.
- An RPM build and install of the packages. The run swapped two files.
- The full test suites on `release4.3`. Only the device modules ran there.

## Models used

<details open><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding, in an audit of the dom0 tools and menu code | Gemini 4 Carbon |
| Triage, a hostile re-check that set the tag to `sec:low` | Gemini 4 Neon |
| Patch, tests and commit messages | Claude Sonnet 5.6 wrote the first version and the first revision. Two provider errors ended its turns, and Claude Sonnet 5.5 wrote the second revision and ran the checks after it. The provider blocked one request to Claude Sonnet 5.5, and the work went on with the same model. |
| Review of the patch | GPT 6.3 Astra in three rounds: a patch review, then two reviews of the exact trees where it could only propose removals. Gemini 4 Neon once: code, tests, commit messages and a last removal-only review of the exact trees, which it passed. |
| Live run on Qubes OS 4.3.2 | An AI session, outside the steps above. Its model is not recorded in their transcripts. |
| This page, the issue and the pull request texts | Claude Sonnet 5.6 read the writing rules and listed the artifacts, then two provider errors ended its turns. Claude Sonnet 5.5 wrote every file. |
| Review of the text | Gemini 4 Neon |

A background memory step on GPT 6 Luna Fast ran in some of these sessions and reported no changes each time it finished.

</details>

## Files

- Patches: client [commit 1](patches/client/0001-Fix-parsing-of-quoted-values-in-device-properties.patch) and [commit 2](patches/client/0002-tests-add-cases-for-quoted-device-property-values.patch), admin [commit 1](patches/admin/0001-Fix-parsing-of-quoted-values-in-device-properties.patch) and [commit 2](patches/admin/0002-tests-add-cases-for-quoted-device-property-values.patch).
- Scripts for the in-process runs: [QubesDB entries](tests/qubesdb_entries.py), [round trips](tests/repro.py), [compatibility matrix](tests/compat.py), [injection cases](tests/mixed.py), and three fuzzers: [one value in two properties](tests/fuzz.py), [three properties](tests/fuzz2.py) and [parser comparison](tests/diffuzz.py). They need `PYTHONPATH` to point at the qubes-core-admin tree, the qubes-core-admin-client tree and a qubes-core-qrexec checkout. The QubesDB script also needs the qubes-app-linux-usb-proxy tree.

Written with AI assistance: Gemini 4 Carbon and Neon, Claude Sonnet 5.6/5.5 and GPT 6.3 Astra did the finding, triage, patch, review and text, an AI session ran the live check, unchecked by hand.
