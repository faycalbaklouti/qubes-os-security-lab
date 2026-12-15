# Context for round 2 (patch) of RESUBMIT-CODE-builderv2-w2-272

The plan with its options and the choice: PLAN.md (attached as context). Answers to round 1: RESPONSES-round-1.md.

## End-to-end run of the previous commit 4c3ff583 (same check; only the empty-section guard and the stronger test assertion are new in 28019da4)
qubesos-ci:latest (Fedora 45) container with systemd, local executor, real qb package sign/publish, real gpg; rerun on 28019da4 in progress.
```text
=== qubes-builderv2#272 revision: phase 2, signing with each tree ===
Date (UTC): 2026-12-15T14:39:10Z
Container: qubesos-ci:latest (Fedora release 45 (Forty Five)); host kernel boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590
stock 12fc331b832e7384ceeba902a2af6978464857cc | PR head 5577325734ef9b618207d218a3224f7bf8f7345b | revision 4c3ff583570649ffd4fcb4131c71e98e97be7324 | signing key C18CC48C6E997AC9567E4EF94EC6FB5F695E9E7E
tree stock: 12fc331b832e7384ceeba902a2af6978464857cc script sha256 7cc54462c784a4a3 test sha256 2ccb3081135bbe57
tree prhead: 5577325734ef9b618207d218a3224f7bf8f7345b script sha256 395ec689570353a5 test sha256 2ccb3081135bbe57
tree revision: 4c3ff583570649ffd4fcb4131c71e98e97be7324 script sha256 6dfcc41f45216631 test sha256 e8a477a0587e70fc
tree reverted: 4c3ff583570649ffd4fcb4131c71e98e97be7324 script sha256 7cc54462c784a4a3 test sha256 e8a477a0587e70fc
tree basetest: 12fc331b832e7384ceeba902a2af6978464857cc script sha256 7cc54462c784a4a3 test sha256 e8a477a0587e70fc
host file /host-secret.txt sha256 8fc993a254c760c1dbf48b79448f3c2e87f902f49a02747386ef0fbb4549a1c3
== Case A: the example-data buildinfo also lists ../../(...)/host-secret.txt
[stock] qb package sign rc=0 host_file_hash_in_buildinfo=1 buildinfo_signed=1
[prhead] qb package sign rc=1 host_file_hash_in_buildinfo=0 buildinfo_signed=0
[revision] qb package sign rc=1 host_file_hash_in_buildinfo=0 buildinfo_signed=0
[reverted] qb package sign rc=0 host_file_hash_in_buildinfo=1 buildinfo_signed=1
== Case B: dummy-psu as built (its buildinfo lists dummy-psu-debugsource, which copy-out skipped)
[stock] qb package sign rc=0 listed=6 signed=2 good_signature=1
[prhead] qb package sign rc=1 listed=6 signed=0 good_signature=0
[revision] qb package sign rc=0 listed=6 signed=2 good_signature=1
[reverted] qb package sign rc=0 listed=6 signed=2 good_signature=1
== Regression: sign, sign again, publish (stock and revision)
[stock] qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo: listed=3 signed=3 good_signature=1 entries_not_matching_disk=0
[stock] qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo: listed=2 signed=2 good_signature=1 entries_not_matching_disk=0
[stock] dummy-psu-1.0.1-4.fc41.x86_64.buildinfo: listed=6 signed=2 good_signature=1 entries_not_matching_disk=0
[stock] sign rc=0, sign again rc=0, publish rc=0; published RPMs with good signatures: 10 of 10; repomd.xml.asc good_signature=1
[revision] qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo: listed=3 signed=3 good_signature=1 entries_not_matching_disk=0
[revision] qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo: listed=2 signed=2 good_signature=1 entries_not_matching_disk=0
[revision] dummy-psu-1.0.1-4.fc41.x86_64.buildinfo: listed=6 signed=2 good_signature=1 entries_not_matching_disk=0
[revision] sign rc=0, sign again rc=0, publish rc=0; published RPMs with good signatures: 10 of 10; repomd.xml.asc good_signature=1
== Unit test arms: tests/test_scripts.py -k update_rpmbuildinfo
=========================== short test summary info ============================
FAILED tests/test_scripts.py::test_update_rpmbuildinfo_rejects_file_outside_directory
1 failed, 20 deselected in 0.17s
[basetest] arm done
=========================== short test summary info ============================
PASSED tests/test_scripts.py::test_update_rpmbuildinfo_rejects_file_outside_directory
1 passed, 20 deselected in 0.09s
[revision] arm done
=========================== short test summary info ============================
FAILED tests/test_scripts.py::test_update_rpmbuildinfo_rejects_file_outside_directory
1 failed, 20 deselected in 0.12s
[reverted] arm done
== CI pytest job targets, main and revision
[stock] pytest rc=1
10 failed, 183 passed, 6 skipped, 13 warnings in 29.63s
[revision] pytest rc=1
10 failed, 184 passed, 6 skipped, 13 warnings in 28.44s
failures only on revision:
failures only on main:
== CI linters on main and revision
```

## Option C with the empty-section guard (the shipped shape) against main, scratch copies, real gpg
signed_body_sha is the sha256 of the signed text (gpg --decrypt); e3b0c442 means nothing was signed.
```text
== dash
normal   base rc=0 signed_body_sha=10fe0d2d68fb
normal   c    rc=0 signed_body_sha=10fe0d2d68fb
normal   d    rc=0 signed_body_sha=10fe0d2d68fb
empty    base rc=0 signed_body_sha=574eb24c92b8
empty    c    rc=0 signed_body_sha=574eb24c92b8
empty    d    rc=0 signed_body_sha=574eb24c92b8
trav     base rc=0 signed_body_sha=6b8baf81d395
trav     c    rc=1 signed_body_sha=e3b0c44298fc
trav     d    rc=1 signed_body_sha=e3b0c44298fc
missing  base rc=0 signed_body_sha=14c0a69b4b71
missing  c    rc=0 signed_body_sha=14c0a69b4b71
missing  d    rc=0 signed_body_sha=14c0a69b4b71
resign   base rc=0 signed_body_sha=381a2be28f2b
resign   c    rc=0 signed_body_sha=381a2be28f2b
resign   d    rc=0 signed_body_sha=381a2be28f2b
== bash
normal   base rc=0 signed_body_sha=10fe0d2d68fb
normal   c    rc=0 signed_body_sha=10fe0d2d68fb
normal   d    rc=0 signed_body_sha=10fe0d2d68fb
empty    base rc=0 signed_body_sha=574eb24c92b8
empty    c    rc=0 signed_body_sha=574eb24c92b8
empty    d    rc=0 signed_body_sha=574eb24c92b8
trav     base rc=0 signed_body_sha=6b8baf81d395
trav     c    rc=1 signed_body_sha=e3b0c44298fc
trav     d    rc=1 signed_body_sha=e3b0c44298fc
missing  base rc=0 signed_body_sha=14c0a69b4b71
missing  c    rc=0 signed_body_sha=14c0a69b4b71
missing  d    rc=0 signed_body_sha=14c0a69b4b71
resign   base rc=0 signed_body_sha=381a2be28f2b
resign   c    rc=0 signed_body_sha=381a2be28f2b
resign   d    rc=0 signed_body_sha=381a2be28f2b
```