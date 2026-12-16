# Context for the shape round of QubesOS/qubes-app-linux-split-ssh#3

Tree under review: e519a7d4912ea96868ddf7c09f0b683fe887975f (git rev-parse HEAD^{tree} of commit 541cc52ebb4a, on main b7082e9c22cf). Two commits: cc44824fef4d (the fix, src/ only, tree 5ce03235) and 541cc52ebb4a (tests). Written by Claude Opus 5.5.

Maintainer request on the PR (DemiMarie): "Can you treat “file exists but cannot be read” as an error?"

git diff --shortstat main: 3 files changed, 82 insertions(+), 6 deletions(-); src/ 2 files changed, 2 insertions(+), 2 deletions(-). The PR head it replaces: 1 file changed, 3 insertions(+), 4 deletions(-) (it hid every read error with cat ... 2>/dev/null || true).

Live run so far (private Qubes OS 4.3.2 test dom0, qubes.tests.run, TC_00_Direct): Fedora 44 enforcing with the shipped 1.1.0 and the tests commit's dom0 test package: Ran 11 tests, FAILED (failures=3): the 8 existing tests pass; test_080 "the agent signed without confirmation", test_090 "reload ignored: install -m 000 /dev/null", test_100 "the agent service did not fail on the option file". The arms with the built packages are still running.

Council rounds 1-3 (GPT 6.3 Astra) are answered in their RESPONSES.md; round 3 left only the live run open.
