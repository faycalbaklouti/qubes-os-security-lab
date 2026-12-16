# QubesOS/qubes-core-admin#1017: facts for the PR text

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-6) on 16 Dec 2026 from the final branch, the live run
of 14 Dec and this lane's unit and CI runs. PROOF_URL stands for the tracker permalink of the new proof page
(proof-for-publish/QubesOS__qubes-core-admin__1017-r2/README.md).

## Security grounds (first, the PR is [sec:low])

- Attacker: a qube that a qrexec policy allows to call admin.vm.feature.CheckWithTemplate or
  admin.vm.feature.CheckWithTemplateAndAdminVM on a target qube.
- What it gets: the value of a feature that a deny rule in dom0's policy withholds from it by argument. With a
  rule that denies "+NAME" followed by an allow rule for the rest, the argument "+NAME+x" returns the feature.
- Boundary: dom0's qrexec policy for the Admin API.
- Precondition: a policy that denies single features of these methods by argument; no shipped policy has such
  a rule. Only the 4.4 development branch (main) is affected: the option parser came with c62902d2 (15 Oct 2026)
  and release4.3 doesn't have it.
- Shown: on a main build installed in a Qubes OS 4.3.2 dom0, "+test-secret" was refused by policy while
  "+test-secret+x", "+test-secret+" and "+test-secret+deferred+x" returned the secret value; with this commit
  those three calls end with ProtocolError.

## The change

- Symptom: a policy rule that denies one feature of these two methods by argument can be bypassed by adding
  any text after a second "+".
- Cause: both methods accept "+deferred" after the feature name, and the shared parser
  (_get_template_feature_options) ignores any other text there, so it looks the feature up as if no option
  was given.
- Fix: an option other than "deferred" ends the call with ProtocolError ("Option must match: deferred"),
  through self.enforce() in that parser, as vm_shutdown already does for its options. 7 changed lines in
  qubes/api/admin.py.
- Limit that a policy author needs: the methods still accept "+NAME+deferred" (the feature from the template
  the qube will use after its next start), so a policy that denies a feature has to name both "+NAME" and
  "+NAME+deferred". That is how the option is designed.
- Commits: the fix, then "tests: check the CheckWithTemplate option suffix" (one test, 20 lines, beside the
  other CheckWithTemplate tests). The test fails without the fix, so it comes second.
- 4.3: not affected, nothing to backport.

## Verification (for the Testing and verification fold)

- Live, 14 Dec 2026, Qubes OS 4.3.2 dom0 in a nested KVM lab: the qubes-core-dom0 package built from main
  d6f47cb4 without the fix, the same with the fix, without it again. The installed qubes/api/admin.py with the
  fix has sha256 4042e0e4..., the same file as in the fix commit of this branch. A management qube called both
  methods on an app qube with qrexec-client-vm under a policy that denies "+test-secret" and
  "+test-secret+deferred" and allows the rest.
- Decisive lines, without the fix (run 1, the same in run 3):
    admin.vm.feature.CheckWithTemplate+test-secret
        -> Request refused
    admin.vm.feature.CheckWithTemplate+test-secret+x
        -> 0|secret-from-active-template [exit 0]
- With the fix (run 2):
    admin.vm.feature.CheckWithTemplate+test-secret+x
        -> 2|ProtocolError||Option must match: deferred| [exit 0]
- Both methods answered alike. "+test-public" and "+test-public+deferred" returned the active and the deferred
  template's value in all three runs; a missing feature still answers QubesFeatureNotFoundError.
- Normal use, same in all three runs: qubesd-query from dom0 with and without +deferred, qvm-features,
  qvm-ls, the management qube shut down, started and ran a command; no "unhandled exception" in the qubesd
  journal.
- Unit test, this lane, 16 Dec, CI's own commands in a Fedora 41 container: test_313 fails on the base
  (ProtocolError not raised), passes with the fix, fails again with the fix reverted; it also passes on the
  merge into today's main fb2b66d8. black, pylint and mypy pass on both commits. The full suite fails in the
  same 50 tests on the base and on both commits (storage tests that need loop devices and sudo in the
  container).
- Not covered: today's main as a whole wasn't installed (it is 12 commits ahead of the tested base, none
  touches qubes/api/admin.py), and the client code that asks for deferred features wasn't run.
- Proof: PROOF_URL

## References

- Fixes QubesOS/qubes-issues#11374
- Introduced by c62902d2 (main only). Evidence for c62902d2, release4.3 and vm_shutdown: PROOF_URL, section "Which branches have the bug", and raw/upstream-refs-16dec.txt.

## Disclosure facts (the sentence is added by the lane, not the writer)

The bug was found by an AI model during the audit; Claude Fable 5.2 wrote the fix and the test, Claude Opus 5.5
split them into two commits; an AI model ran the live test on a Qubes OS 4.3.2 lab and the unit and CI runs.
