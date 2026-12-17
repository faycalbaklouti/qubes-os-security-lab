# Round 4 (shape) responses, SPLIT-GPG-11398-PR

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (the only critique; actual model gpt-6.3-astra). Verdict: shrink.
Reviewed tree: `dc7edf09085887e75792ad200c5e80270d8785ce` (head 591be64, fix a325bb7, base 7cf7339), the same tree as in
round 3. `git diff --shortstat 7cf7339 591be64` is "3 files changed, 121 insertions(+), 2 deletions(-)" before and after
this round (no edit). The critic also got `council-context-r4.md` (the answers to round 3, with the live sops failure
under the shrink and the maintainers' merged code) and `logs/20-mixed.log`.

The orchestrator granted this round on 17 Dec, 14:36 UTC (GRANT-ROUND-4), for one more shape round on the same tree, and
asked to stop and write STATUS with the open points if it still blocks. It still blocks, so no PR text, prose round or
queue item was written.

## Blocking

B1. "Remove the mapping and restore the original pass-through arm" (gpg-client-wrapper lines 9-10, 103-128, 302-303 and
362-365). OPEN, held for the orchestrator.
The critic accepts that the shrink breaks sops: "The sops regression is real (`20-mixed.log:12-16`)" and "The smaller
fix breaks sops encryption, as the supplied log demonstrates." It still asks for it, because the mapping "silently
expands trust beyond the requested key". It reproduced that on GnuPG 2.4.4 with two unrelated keys: encrypting to B with
`--trusted-key A` failed (exit 2, no ciphertext), and with `--always-trust` it worked (exit 0). This matches our own check
of 17 Dec, 01:30 UTC (NOTES.md: batch encryption to a key that isn't valid fails with exit 2 "Unusable public key" and
works with `--always-trust`) and what the fix's commit message says. On #31 the critic says the merged sops support
"establishes the compatibility requirement, not permission to change other callers' trust decisions".
I have no maintainer evidence that answers this point. No maintainer has commented on the design: the issue asks "Would
you accept this approach as a PR?", and its only comment (DemiMarie, 14 Dec) takes no side. marmarek's position on #61
(map an option only where it means the same, otherwise refuse) supports the critic for callers that name more than one
recipient. So the choice is between keeping sops working (this tree) and changing no caller's trust decision (the shrink),
or a third design that does both with more wrapper code. The options and my recommendation are in the lane's SUMMARY.md.

B2. "Remove `test_091_trusted_key_wrapper` with the mapping" (tests/splitgpg/tests.py lines 651-682). Follows B1: the
test goes if the mapping goes.

## Non-blocking

N1. Ownership: agreed, as in round 3. `parse_options()` enforces the shared allow-list for the client and the server.
N2. Existing helpers and fixtures: agreed. The enum and the long-option entry stay for the "Forbidden option" diagnostic.
`test_080_option_parser` skips forbidden options and the import tests don't check ownertrust, which is why test_090 has
its own trust-state helper.
N3. Scope: agreed with the facts as stated. Neither test only exercises a guard. The mapping changes recipient validation
for callers that name another recipient (B1), and it refuses grouped flags such as `-ea` together with `--trusted-key`.
No existing test or default changes. The mixed-version log shows that the backend refuses the option on its own.
