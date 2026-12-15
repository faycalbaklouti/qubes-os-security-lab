# QubesOS-contrib/securedrop-workstation-keyring: VERDICT

Recommendation: DO_NOT_SEND (reason: no user impact; wrong target; parts already tracked upstream).
`[low priority]`: would be yes if ever sent.

- `QubesOS-contrib/securedrop-workstation-keyring` `main` HEAD `2652d2fc9b2999c8efebcff2c18707fe9f55f1b9`
  (2026-02-23) is a GitHub fork of `freedomofpress/securedrop-workstation-keyring`
  (`main` HEAD `d842b5b2f13301dafd3d9ff4760b6c7e5485fc4b`, 2026-04-01). Development and CI happen at FPF;
  the QubesOS-contrib copy only receives release merges (PR #1 by FPF staff). A PR to the fork is the
  wrong target.
- The findings are still present at FPF `d842b5b`: CI step "Test Correct repo version" indexes
  `matrix.qubes_version` (undefined; the matrix key is `qubes_release`), so `expected_dom0_fedora` is empty
  and `grep "baseurl=.*"` always passes; `make prereqs` misses `[ ]` around `"${BUILD_OS}" != "qubes"`;
  `make rpmlint` uses a fixed `/tmp/rpmlint-target.spec`; `scripts/build-rpm.sh` breaks on branch names
  with `/`.
- All of these only affect FPF developers and CI, not users of the keyring package. The branch-name
  problem is already FPF issue #52 (open), and FPF plans to move the builder/CI code to a separate repo
  (#54, open), so a CI PR now would likely be wasted. The vacuous CI check is also stale in intent: since
  PR #38 the `baseurl` uses `r$releasever`, not the Fedora tag.
- Tracker note: "Not sent upstream: developer-only CI/Makefile issues in a fork; FPF already tracks the
  branch-name bug (#52) and is moving CI (#54)."
