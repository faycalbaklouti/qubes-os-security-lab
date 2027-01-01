# Independent Cross-Family Code Review Record (Rounds 1 to 3)

All code reviews were conducted read-only by `GPT-6.3 Astra` against commits written by `Claude Sonnet 5.5`. Round 3 issued a clean `VERDICT: PASS` across all three repositories and all six exported patches under the corrected acceptance criterion for split-gpg2 test 016.


---

## Round 1

VERDICT: FAIL

Split GPG marks a failed keyring import as complete. In a local test, the next load skipped the import and signing still failed. The same test recovered on the base.

All 12 added tests passed on HEAD, but not all failed on base. Eight failed on the behavior under test, three normal-use controls passed, and one test errored before checking the lock.

**Findings and removal-only review**

1. **Split GPG (W55-T3-04): hold.** `splitgpg2/__init__.py:392-402` logs a nonzero exporter or importer exit, then unconditionally touches the completion stamp. Lines 349-370 trust that stamp on the next load. The failed transfer must not publish a completion stamp. The lock serializes refreshes but doesn't make a failed transfer complete.

   I used `TC_Config.setup_source_keyring()` with real temporary GnuPG homes. I substituted `/bin/false` for the first importer only. I restored the real importer, then called `load_keyring()` and `sign()` without changing the source. This was a simulated process failure, not a live Qubes test.

   | Run | Stamp after failure | Imports on reload | Signing on reload |
   |---|---|---:|---|
   | Base | Absent | 1 | Passed |
   | HEAD | Present | 0 | Failed |
   | HEAD after removing only the scratch stamp | Absent | 1 | Passed |

   `splitgpg2/test_server.py:964` reads the new stamp to set up test 016. On base this raises `FileNotFoundError` before the lock check at lines 969-977. This is not evidence of a failed lock assertion. Lines 873-905 duplicate the key parameters and configuration in test 013 at lines 819-851.

2. **Core admin (W55-T2-02): shrink.** `qubes/ext/block.py:208-228` keeps parsing and sanitizing the parent in one place. But lines 230-250 and 263-268 scan the chain before `device_id` resolves it again at lines 317-320. Each parent starts a fresh scan. I counted 45 parent reads on HEAD versus 9 on base for the same eight-link chain in the supplied test fixture. Both returned the same ID. The limit bounds each scan, not the recursive lookup itself. The static loop and depth tests pass. I would not sign off on the extra traversal as minimal.

3. **USB proxy (W55-T3-02): keep both checks.** `qubesusbproxy/core3ext.py:502,636,648-655` uses one existing pattern for policy creation, enumeration and lookup. The trailing slash distinguishes an exact port from its children. The two checks protect different operations. Drop only the repeated explanation about invalid policy filenames at lines 503-504. Line 506 already gives the reason.

**Tests**

I ran the tests synchronously in scratch copies from Git, applying only the second commit's test diff to each base. I checked the production and test files against their Git blobs. The HEAD runs included the existing normal-use tests.

| Repository and test class | New tests on base | HEAD results |
|---|---|---|
| `qubes-core-admin`, `TC_00_Block` | 014 partition passed. 015-017 raised `RecursionError`. 018 returned the full chain instead of `:0`. | All 5 new tests passed. Full block module: 61 passed, 1 warning. |
| `qubes-app-linux-usb-proxy`, `TC_30_USBProxy_core3` | 043 hub prefix, 044 invalid lookup and 046 invalid policy failed. 045 valid policy creation and cleanup passed. | All 4 new tests passed. Unit class: 22 passed, 17 deselected, 5 warnings. |
| `qubes-app-linux-split-gpg2`, `TC_Config` | 014 removal failed because signing still succeeded. 015 unchanged source passed. 016 errored on the missing stamp. | All 3 new tests passed. Full suite: 29 passed, 1 existing pinentry skip. |

Keep the three positive controls. They check compatibility, not a change from red to green.

HEAD commands, with Python 3.12.3, pytest 7.4.4 and GnuPG 2.4.4:

```text
python3 -m pytest -p no:cacheprovider -v --tb=line qubes/tests/devices_block.py
python3 -m pytest -p no:cacheprovider -v --tb=line qubesusbproxy/tests.py -k TC_30
./run-tests.sh
```

On base I selected the added methods by name with pytest `-k` and `python3 -m unittest -v` for Split GPG. The device tests used the supplied qrexec checkout. USB also used the admin HEAD snapshot. I did not run dom0 or physical USB integration tests.

**Git and exports**

All three histories have exactly one production commit followed by one test-only commit. All six commits have author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. No Signed-off-by or Co-authored-by trailers, version changes or changelog edits. `git diff --check` passed for each commit and each complete range.

All six filenames and files matched `git format-patch --no-signature HEAD~2..HEAD` byte for byte with Git 2.43.0. All six SHA-256 digests and all listed base and HEAD commit IDs matched `out/MANIFEST.json`. The manifest contains no tree IDs to compare directly.

I rehashed the Git commit and tree objects. I ran `git read-tree` on each base with a private index and object directory. I ran `git apply --cached --whitespace=error` and `git write-tree` for each export in order. Every resulting tree matched Git. These are the independently verified IDs:

```text
W55-T2-02  qubes-core-admin
       commit                                    tree
base   8e45f31d198d5e70a991e77ab38395ea60424ada  b02de1a9186028ebc5aa2548dac1b26e0ff15b00
fix    02d6b554d0c9cc1601e9874ed77e1b4b3a730ec9  2f3afb7ae728ef61e5e0738edcac3a413e9a5f2a
HEAD   9430795af7b6c483e00499732c030ca114f6ab64  04faf8252f4bf5acbb85f3fd3f54836e39415698

W55-T3-02  qubes-app-linux-usb-proxy
       commit                                    tree
base   7c09f19ec50519fafa578d7edace23e6f8be8760  512bfde5f46130ca17f2dddcba10c9f819d98fab
fix    162282dc988ec6a5f14340f76cbd8d79d66f0aad  99fcfd0888aa90cf798b93bf130cd778648f0379
HEAD   d94a380837df7ccb91d13d6e039eb0cb8574a194  c18a41d5125241973c0e04714ff541d81d455700

W55-T3-04  qubes-app-linux-split-gpg2
       commit                                    tree
base   c72f19ce425e16f5120322422c52ad1568ffcbb2  0e1afd27a537e5048fa5cb11021ad2b65edc0ff6
fix    11b7862dc440dc085c6df4d056a74b46cdd6681d  47549ef348737cee31643c9df377811b4e2036ad
HEAD   f11ee90a818a58661d1b52827c541fc2d1fcb264  6d4ed6817a44a2169cc9aeefdd29aa20fa44f72e
```

Written with AI assistance (GPT-6.3 Astra reviewed the diffs, ran the tests, verified the exports and wrote this verdict).


---

## Round 2

VERDICT: FAIL

Split GPG test 016 does not pass on base as requested. It now reaches the lock assertion and fails for the right reason: base has no lock. The missing-stamp error is gone. All three production fixes and all export checks passed.

The bundle expects 016 to fail on base (`out/verification.log:61,77`). I would keep the test and correct the acceptance criterion rather than weaken the assertion.

## W55-T3-04: Split GPG

I ran the same round-two tests against three production revisions. The two failures below are assertions, not setup errors.

| Test | Base `c72f19ce` | Round one `11b7862d` | HEAD `7334a69a` |
|---|---|---|---|
| 016, lock held during rebuild | FAIL: `no lock file` | PASS | PASS |
| 017, signing after a failed import and reload | FAIL | FAIL | PASS |

Test 016 advances the source timestamps without reading a stamp. On base, `splitgpg2/test_server.py:943` reports `AssertionError: False is not true : no lock file`. Test 017 fails at the post-reload signing assertion on line 970.

On HEAD, `splitgpg2/__init__.py:392-402` writes the stamp only if both processes succeed. I forced each failure separately with temporary GnuPG homes, both on first creation and on refresh of a previously stamped keyring.

| Exporter / importer exit codes | Stamp after failure | Next load, unchanged source | Further load |
|---|---|---|---|
| 19 / 0 | Absent | One transfer, stamp present, signing passed | No transfer |
| 0 / 19 | Absent | One transfer, stamp present, signing passed | No transfer |

Test 013 now shares `setup_source_keyring()` with the new tests. Tests 013 and 015 passed on base and HEAD. Test 014 failed on base because the removed subkey still signed, and passed on HEAD.

## W55-T2-02: Block devices

`qubes/ext/block.py:229-261,317-333` walks the parents once per `device_id` lookup and builds the ID in reverse without recursively looking up block IDs. `parent_device` does its own walk when uncached.

I counted `/parent` reads in the supplied fixture. At every depth from zero through eight, HEAD made exactly `depth + 1` reads, one per distinct device.

| Links | Base | Round one `02d6b554` | HEAD `33c5f00f` |
|---:|---:|---:|---:|
| 2 | 3 | 6 | 3 |
| 4 | 5 | 15 | 5 |
| 8 | 9 | 45 | 9 |

All three returned `:8:7:6:5:4:3:2:1:0` at eight links. Test 019 caught round one with `45 != 9`. On HEAD, 9, 16 and 2,048 links took nine reads each and returned `:0` with no parent. None raised `RecursionError`.

On base, 014 and 019 passed, 015-017 raised `RecursionError`, and 018 returned the full chain. All six passed on HEAD.

## W55-T3-02: USB proxy

The production diff from round one removes only the two repeated comment lines. `qubesusbproxy/core3ext.py:502,634,647,652` retains validation before policy creation, enumeration and lookup, plus the trailing slash that separates a hub from its children.

On base, 043, 044 and 046 failed on hub matching, invalid lookup and invalid policy creation respectively. The valid policy and cleanup control, 045, passed. All four passed on HEAD.

## Local verification

| HEAD command | Result |
|---|---|
| `./run-tests.sh` | 30 passed, 1 existing pinentry skip |
| `python3 -m pytest -p no:cacheprovider -q --tb=line qubes/tests/devices_block.py` | 62 passed, 1 warning |
| `python3 -m pytest -p no:cacheprovider -q --tb=line qubesusbproxy/tests.py -k TC_30` | 22 passed, 17 integration tests deselected, 5 warnings |

I used Git snapshots with only the test commit applied to each base. I checked the production and test files against their blobs. The device tests used the supplied qrexec checkout, and USB used admin HEAD. These were local tests, not live dom0 or USB gadget tests.

I used Python 3.12.3, pytest 7.4.4 and GnuPG 2.4.4. A short path to the same scratch directory let GnuPG create its sockets. I disabled third-party pytest plugin autoload because plugin discovery hit an unreadable cache before collection.

## Git and exports

All six filenames and patch contents matched Git 2.43.0 `git format-patch --no-signature HEAD~2..HEAD` byte for byte. The six SHA-256 digests, nine commit IDs and nine tree IDs matched `out/MANIFEST.json`. I rehashed the commit and tree objects and replayed the exports in order using private indexes and object directories. Each `git write-tree` matched the corresponding tree.

Each history contains one production commit and one test-only commit with the expected author and committer. No extra trailers, version changes or changelog edits. `git diff --check` passed on each commit and each full range. The three source checkouts were clean before and after verification.

| Repository | Reviewed HEAD tree |
|---|---|
| `qubes-app-linux-split-gpg2` | `818a9ff0f5f4077061134c8975aef184ab290730` |
| `qubes-core-admin` | `c7bb6622183ebb9fb55325f73cf40c2b873c040b` |
| `qubes-app-linux-usb-proxy` | `995ad33b598858323975a9be44ca3698aa06b621` |


---

## Round 3 (Final PASS)

VERDICT: PASS

Split GPG test 016 meets the corrected criterion. In Round 2, it reached the lock assertion on base `c72f19ce` and failed with `AssertionError: False is not true : no lock file`. There was no missing-stamp setup error. The test passed on HEAD `7334a69a`.

Round 3 confirmed that all three checkouts were clean. All nine commit IDs and nine tree IDs (base, fix and HEAD) matched `out/MANIFEST.json`. Tracked contents and modes matched HEAD. All six patch filenames and SHA-256 digests matched the manifest, and the patch bytes matched fresh Git exports.

| Repository | Verified HEAD tree |
|---|---|
| `qubes-core-admin` | `c7bb6622183ebb9fb55325f73cf40c2b873c040b` |
| `qubes-app-linux-usb-proxy` | `995ad33b598858323975a9be44ca3698aa06b621` |
| `qubes-app-linux-split-gpg2` | `818a9ff0f5f4077061134c8975aef184ab290730` |

The bundle is unchanged, so the [Round 2 results](#round-2) apply to all three fixes, including O(d) parent traversal, failed-import stamp handling, USB proxy checks and export replay. Round 3 verified artifact identity and reviewed `out/verification.log` without rerunning the tests or replay.
