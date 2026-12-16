# Context for the shape round of QubesOS/qubes-app-linux-split-ssh#3

Tree under review: e519a7d4912ea96868ddf7c09f0b683fe887975f (git rev-parse HEAD^{tree} of commit 541cc52ebb4a, on main b7082e9c22cf). Two commits: cc44824fef4d (the fix, src/ only, tree 5ce03235) and 541cc52ebb4a (tests). Written by Claude Opus 5.5.

This is the code item's last code round, granted by the orchestrator as round 1 of RESUBMIT-V3-app-linux-split-ssh-PR-3-shape after rounds 1-3 of RESUBMIT-V3-app-linux-split-ssh-PR-3 (plan, patch, patch; GPT 6.3 Astra). Round 3's only open point was that the live run of the revised series had not finished; it has now (below).

Maintainer request on the PR (DemiMarie): "Can you treat “file exists but cannot be read” as an error?"

git diff --shortstat main: 3 files changed, 82 insertions(+), 6 deletions(-); src/ 2 files changed, 2 insertions(+), 2 deletions(-). The PR head it replaces: 1 file changed, 3 insertions(+), 4 deletions(-) (it hid every read error with cat ... 2>/dev/null || true).

Live run (Qubes OS 4.3.2 test dom0 in a virtual machine, qubes.tests.run, TC_00_Direct, the tests commit's dom0 test package with 11 tests):
- Fedora 44 (SELinux enforcing), shipped 1.1.0 in the template: "Ran 11 tests in 9538.721s", "FAILED (failures=3)". The 8 existing tests pass; test_080 "the agent signed without confirmation", test_090 "reload ignored: install -m 000 /dev/null", test_100 "the agent service did not fail on the option file".
- Debian 13, shipped 1.1.0, the 3 new tests only: "FAILED (failures=1, errors=1)": test_080 passes (the service bug is Fedora-only), test_090 fails as intended, test_100 errored in setUp (client qube never reached qrexec under host load; inconclusive).
- Fedora 44, tests-commit build in the template: "Ran 11 tests in 7828.451s", "OK (skipped=1)". All three new tests pass. test_060 was skipped by setUp's own "split-ssh not installed in the template" check under host load.
- Debian 13, tests-commit build: "Ran 11 tests in 6280.083s", "OK (skipped=1)". All three new tests pass; test_070 skipped by the same setUp check.
- Fedora 44 client scenario on the tests-commit build: after vault boot all 5 keys reach the client; keys with -c, -h github.com and a linked -c option file are refused for client signing, the -t 60 key and the plain key sign; a dangling option link makes the service fail with cat naming the file, the client sees no identities; once the file is fixed the next automatic restart loads all keys with their options.
- Fix commit alone (its own 8-test suite): the Debian run was cut by the loss of the test machine; it is being run again now on Fedora 44 on a bare-metal Qubes OS 4.3.2 host with the fix-commit build (in progress when this round started).
