# Context for round 3 (patch on 76864cc2) of RESUBMIT-CODE-builderv2-w2-272

Round 2 (on 28019da4): Gemini 4 Neon blocked on `..` passing the check and on missing evidence; both are answered in RESPONSES-round-2.md (attached). This round reviews commit 76864cc2, tree 02489d356a5b8b83d60e70a7b597a241e9e5987c.

## End-to-end and CI run on 76864cc2 (qubesos-ci:latest, Fedora 45, systemd container, local executor, real qb sign/publish, real gpg)
Trees: stock = main 12fc331, prhead = earlier PR head 5577325, revision = 76864cc2, reverted = 76864cc2 with update-rpmbuildinfo from main, basetest = main with the new test file.
```text
=== qubes-builderv2#272 revision: phase 2, signing with each tree ===
Date (UTC): 2026-12-15T15:53:40Z
Container: qubesos-ci:latest (Fedora release 45 (Forty Five)); host kernel boot_id aa7db3f7-4731-4c94-a646-9ddcaf559590
stock 12fc331b832e7384ceeba902a2af6978464857cc | PR head 5577325734ef9b618207d218a3224f7bf8f7345b | revision 76864cc2376da1bc0602dc08eb2b3820a6e2f721 | signing key C18CC48C6E997AC9567E4EF94EC6FB5F695E9E7E
tree stock: 12fc331b832e7384ceeba902a2af6978464857cc script sha256 7cc54462c784a4a3 test sha256 2ccb3081135bbe57
tree prhead: 5577325734ef9b618207d218a3224f7bf8f7345b script sha256 395ec689570353a5 test sha256 2ccb3081135bbe57
tree revision: 76864cc2376da1bc0602dc08eb2b3820a6e2f721 script sha256 f7a42deecddd20e4 test sha256 5410c42c4910ae69
tree reverted: 76864cc2376da1bc0602dc08eb2b3820a6e2f721 script sha256 7cc54462c784a4a3 test sha256 5410c42c4910ae69
tree basetest: 12fc331b832e7384ceeba902a2af6978464857cc script sha256 7cc54462c784a4a3 test sha256 5410c42c4910ae69
host file /host-secret.txt sha256 914a1ad9fe02285eb194b9012227787c25ca2afe0e88a18dc0c89b45b6be46f7
== Case A: the example-data buildinfo also lists ../../(...)/host-secret.txt
[stock] qb package sign rc=0 host_file_hash_in_buildinfo=1 buildinfo_signed=1
[prhead] qb package sign rc=1 host_file_hash_in_buildinfo=0 buildinfo_signed=0
    15:54:34 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[revision] qb package sign rc=1 host_file_hash_in_buildinfo=0 buildinfo_signed=0
    15:55:03 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[reverted] qb package sign rc=0 host_file_hash_in_buildinfo=1 buildinfo_signed=1
== Case A2: the example-data buildinfo also lists '..'
[stock] qb package sign rc=0 buildinfo_signed=1 signed_entries_for_dotdot=1
[prhead] qb package sign rc=1 buildinfo_signed=0 signed_entries_for_dotdot=0
    15:56:27 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[revision] qb package sign rc=1 buildinfo_signed=0 signed_entries_for_dotdot=0
    15:56:58 [qb] An error occurred: example-advanced:host-fedora-41.x86_64:rpm_spec/example-data.spec: Failed to sign buildinfo file.
[reverted] qb package sign rc=0 buildinfo_signed=1 signed_entries_for_dotdot=1
== Case B: dummy-psu as built (its buildinfo lists dummy-psu-debugsource, which copy-out skipped)
[stock] qb package sign rc=0 listed=6 signed=2 good_signature=1
[prhead] qb package sign rc=1 listed=6 signed=0 good_signature=0
    15:58:22 [qb] An error occurred: dummy-psu:host-fedora-41.x86_64:dummy-psu.spec: Failed to sign buildinfo file.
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
Signed-Checksums names, stock vs revision (example-advanced and dummy-psu):
  same: qubes-example-data-1.0.4-1.fc41.x86_64.buildinfo: qubes-example-data-1.0.4-1.fc41.src.rpm qubes-example-data-extra-1.0.4-1.fc41.noarch.rpm qubes-example-data-1.0.4-1.fc41.noarch.rpm 
  same: qubes-example-dom0-1.0.4-1.fc41.x86_64.buildinfo: qubes-example-dom0-1.0.4-1.fc41.src.rpm qubes-example-dom0-1.0.4-1.fc41.noarch.rpm 
  same: dummy-psu-1.0.1-4.fc41.x86_64.buildinfo: dummy-psu-1.0.1-4.fc41.src.rpm dummy-psu-receiver-debuginfo-1.0.1-4.fc41.x86_64.rpm 
== Unit test arms: tests/test_scripts.py -k update_rpmbuildinfo
python3-pytest-9.1.1-1.fc45.noarch
ShellCheck-0.11.0-5.fc45.x86_64
=========================== short test summary info ============================
FAILED tests/test_scripts.py::test_update_rpmbuildinfo_rejects_file_outside_directory
1 failed, 20 deselected in 0.17s
[basetest] arm done
=========================== short test summary info ============================
PASSED tests/test_scripts.py::test_update_rpmbuildinfo_rejects_file_outside_directory
1 passed, 20 deselected in 0.10s
[revision] arm done
=========================== short test summary info ============================
FAILED tests/test_scripts.py::test_update_rpmbuildinfo_rejects_file_outside_directory
1 failed, 20 deselected in 0.13s
[reverted] arm done
== CI pytest job targets, main and revision
[stock] pytest rc=1
10 failed, 183 passed, 6 skipped, 13 warnings in 29.58s
[revision] pytest rc=1
10 failed, 184 passed, 6 skipped, 13 warnings in 28.07s
failures only on revision:
failures only on main:
== CI linters on main and revision
[stock] black qubesbuilder rc=0
[stock] black tests/test_scripts.py rc=1
[stock] shellcheck rc=1 lines=26
[stock] shellcheck update-rpmbuildinfo rc=0
[stock] mypy rc=1 Found 1 error in 1 file (checked 68 source files)
[revision] black qubesbuilder rc=0
[revision] black tests/test_scripts.py rc=1
[revision] shellcheck rc=1 lines=26
[revision] shellcheck update-rpmbuildinfo rc=0
[revision] mypy rc=1 Found 1 error in 1 file (checked 68 source files)
PHASE2_DONE
PHASE2_EXIT 0
```

`./run-tests.sh tests/test_scripts.py`: main 20 passed; 76864cc2 21 passed. black's complaints on tests/test_scripts.py are at lines 145, 171 and 600 on both trees (pre-existing; the new test starts at line 729; CI runs black only on qubesbuilder/). shellcheck and mypy logs are byte-identical on both trees.

## Edge cases on scratch copies of the script, real gpg (signed = first 8 hex of the sha256 of the signed text; e3b0c442 = nothing signed)
```text
== errexit on a failing pipeline whose last command is a while loop
dash rc=1
bash rc=1
bash --posix rc=1
== dash: rc and sha256 of the signed text (e3b0c442 = nothing signed)
normal        base rc=0 signed=10fe0d2d 
normal        new  rc=0 signed=10fe0d2d 
empty         base rc=0 signed=574eb24c 
empty         new  rc=0 signed=574eb24c 
resign        base rc=0 signed=381a2be2 
resign        new  rc=0 signed=381a2be2 
missing-first base rc=0 signed=14c0a69b 
missing-first new  rc=0 signed=14c0a69b 
missing-last  base rc=0 signed=fd3292f4 
missing-last  new  rc=0 signed=fd3292f4 
trav          base rc=0 signed=6b8baf81 
trav          new  rc=1 signed=e3b0c442 ERROR: invalid file name in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto3/trav-new-dash
dotdot        base rc=0 signed=ff47ce64 
dotdot        new  rc=1 signed=e3b0c442 ERROR: invalid file name in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto3/dotdot-new-da
abs           base rc=0 signed=6a6f90cf 
abs           new  rc=1 signed=e3b0c442 ERROR: invalid file name in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto3/abs-new-dash/
dot           base rc=0 signed=fe51cbf6 
dot           new  rc=0 signed=fe51cbf6 
emptyname     base rc=0 signed=d81022e8 
emptyname     new  rc=0 signed=d81022e8 
spaced        base rc=0 signed=96519121 
spaced        new  rc=0 signed=96519121 
tabdotdot     base rc=0 signed=f17902d9 
tabdotdot     new  rc=1 signed=e3b0c442 ERROR: invalid file name in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto3/tabdotdot-new
dotdotx       base rc=0 signed=30353a13 
dotdotx       new  rc=0 signed=30353a13 
== bash: rc and sha256 of the signed text (e3b0c442 = nothing signed)
normal        base rc=0 signed=10fe0d2d 
normal        new  rc=0 signed=10fe0d2d 
empty         base rc=0 signed=574eb24c 
empty         new  rc=0 signed=574eb24c 
resign        base rc=0 signed=381a2be2 
resign        new  rc=0 signed=381a2be2 
missing-first base rc=0 signed=14c0a69b 
missing-first new  rc=0 signed=14c0a69b 
missing-last  base rc=0 signed=fd3292f4 
missing-last  new  rc=0 signed=fd3292f4 
trav          base rc=0 signed=6b8baf81 
trav          new  rc=1 signed=e3b0c442 ERROR: invalid file name in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto3/trav-new-bash
dotdot        base rc=0 signed=ff47ce64 
dotdot        new  rc=1 signed=e3b0c442 ERROR: invalid file name in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto3/dotdot-new-ba
abs           base rc=0 signed=6a6f90cf 
abs           new  rc=1 signed=e3b0c442 ERROR: invalid file name in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto3/abs-new-bash/
dot           base rc=0 signed=fe51cbf6 
dot           new  rc=0 signed=fe51cbf6 
emptyname     base rc=0 signed=d81022e8 
emptyname     new  rc=0 signed=d81022e8 
spaced        base rc=0 signed=96519121 
spaced        new  rc=0 signed=96519121 
tabdotdot     base rc=0 signed=f17902d9 
tabdotdot     new  rc=1 signed=e3b0c442 ERROR: invalid file name in /srv/lanes/RESUBMIT-CODE-builderv2-w2/tmp/proto3/tabdotdot-new
dotdotx       base rc=0 signed=30353a13 
dotdotx       new  rc=0 signed=30353a13
```

## style-check --kind shape on 76864cc2
```text
INFO tree: 02489d356a5b8b83d60e70a7b597a241e9e5987c (record this hash with the shape review; push only this tree)
INFO size: 10 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 20 test code lines for 5 non-test lines
INFO review-gap: no review to wait for (pass --last-review or --pr for a revision)
result: 0 failures, 0 warnings
```

## Published R4.3 buildinfo files
```text
2026-12-15T14:52:57Z
https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/: 445 buildinfo files
https://yum.qubes-os.org/r4.3/current/vm/fc42/rpm/: 189 buildinfo files
https://yum.qubes-os.org/r4.3/current/vm/fc43/rpm/: 217 buildinfo files
https://yum.qubes-os.org/r4.3/current-testing/host/fc41/rpm/: 889 buildinfo files
checked 1740; 25 sign fewer entries than they list (16 distinct buildinfo names)
```