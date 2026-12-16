# RV3CAL-712 round 1 (shape, tree a65edfa3e1f2797cc69a39ff010731d0e4d99625): answers

Author of the answers and of this rework's commit message change: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026.
Critic: GPT 6.3 Astra (another family than the code's authors, Claude Fable 5.2 and Claude Opus 5.5). Result: clean, verdict ship.
`git diff --shortstat` against main before and after the round: 1 file changed, 27 insertions(+). The tree is unchanged.

- NON-BLOCKING 1, the diff does only the repair, keep it in `post_upgrade()`: agreed, no change.
- NON-BLOCKING 2, one owner, one loop; the key listing and keyring setup run once per matching key file: agreed, no change.
  The published templates carry one such file, so the loop runs once in practice.
- NON-BLOCKING 3, nothing in the repository does part of this (`PKGBUILD-keyring.install` populates only `qubesos-vm`,
  `PKGBUILD.in` holds the ramfs line): agreed, no change.
- NON-BLOCKING 4, no branch or test to delete; no tests added: agreed, no change.
- NON-BLOCKING 5, the commit message's "Keys added by hand stay valid." is wider than the evidence, which covers keys
  added while the ramfs is mounted (signed by another master key): accepted, fixed in the message only. The sentence now
  reads "Keys added by hand in a running template stay valid." The tree does not change, so the shape verdict still
  applies to it; the new commit is recorded in PR-712/COMMIT.
