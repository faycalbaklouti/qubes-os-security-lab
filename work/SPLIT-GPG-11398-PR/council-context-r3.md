# Context for the shape round (SPLIT-GPG-11398-PR, round 3)

Tree that will ship: `dc7edf09085887e75792ad200c5e80270d8785ce` (`git rev-parse HEAD^{tree}` of 591be64).
Base: QubesOS/qubes-app-linux-split-gpg main 7cf7339 (2.0.89). Commits: a325bb7 "Disallow --trusted-key" (fix),
591be64 "tests: add tests for --trusted-key" (tests, after the fix because they fail without it).

What changed after round 2 (RESPONSES.md of round 2): the short-option regex is gone (`-e` and `--encrypt` are
exact arms now); the tests compare validity and ownertrust and check the starting state and the listing's exit
status; the sops test uses `-r <fingerprint> --trusted-key <last 16 hex digits>`; both commit messages were
rewritten. Round 2's B1 (match recipients to the trusted key) was answered as rejected: it needs a second
recipient parser in bash, sops names one recipient per call, and marmarek settled the same kind of case
pragmatically on #61.

`git diff --numstat 7cf7339 591be64`: gpg-client-wrapper 33+/1-, src/gpg-common.h 0+/1-,
tests/splitgpg/tests.py 88+/0-. style-check `--kind shape`: 0 failures (WARN size, reason in the lane notes).

Evidence so far (bare-metal Qubes OS 4.3.2, RPMs built with rpm_spec/gpg-split.spec.in from main, from this tree,
and from this tree with the fix reverted):
- main and reverted: client A's `qubes-gpg-client --trusted-key <fpr> -k` exits 0 and client B's check of a
  signature by that key goes from TRUST_UNDEFINED to TRUST_ULTIMATE; backend validity/ownertrust `-`,`-` -> `u`,`u`.
- this tree: "Forbidden option: --trusted-key", exit 1, also from main's client binary (backend check); client B
  stays TRUST_UNDEFINED.
- normal use through the wrapper with this tree: clearsign/verify, detached sign/verify, encrypt/decrypt,
  git commit -S / verify-commit, sops 3.13.3 round trip to two recipients (one without trust): all work; the
  recipient stays TRUST_UNDEFINED after sops (TRUST_ULTIMATE with main).
- mixed: backend this tree + client main: sops encryption fails "Forbidden option: --trusted-key"; backend main +
  client this tree: sops works, no trust left behind.
- repository tests, through scripts/integ-adapter.py (the unchanged TC_00_Direct methods against qubes made with
  qvm-create and driven with qvm-run; qubes.tests' own runner needs qubesd stopped, which on a shared host served other
  lanes' qubes from a copy of qubes.xml, so it was stopped after one window): the two new tests fail on main (both:
  "Tuples differ: ('u', 'u') != ('-', '-') : the backend trusts the key"), pass with this tree, and fail again with the
  fix reverted (same message); the whole TC_00_Direct class, test_080_option_parser included, passes with this tree
  (16 tests, OK). One run of test_090 with this tree failed in the backend's key listing ("No public key") while another
  lane had set dom0's clock 7200 s ahead: the test backdates its key from dom0's clock, like setUp, test_040 and
  test_041 do, so the key looked created in the future to the backend. Eight repeats with stable clocks passed; a
  clean rerun on a second bare-metal host is running.
- The proof README, logs and scripts: proof-for-publish/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/.
