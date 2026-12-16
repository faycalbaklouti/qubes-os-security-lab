# Responses, RESUBMIT-V3-core-agent-linux-712-reply-demi round 2 (plan)

Author of these responses and of PLAN.md: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux). Critic: GPT 6.3 Astra.
The critic's choice is A, narrowed to the default trust policy; the decline stands, its claims are narrowed.

## Blocking

1. "A revocation adds nothing here" is too broad: TrustAll treats untrusted and revoked keys differently.
   Accepted, fixed in the fact sheet (FACTS-revocation.md section 5 and new section 6) and in the reply facts.
   Checked in pacman 7.1.0: TrustAll passes a valid signature of unknown validity (`signing.c` 826-861), so a
   re-imported published key would be accepted there; only NO_ERROR and KEY_EXPIRED count as good (676-697), so a
   revoked key is expected to be refused (gpgme status not read here; labelled untested). Also checked: every
   repository of the template uses the default TrustedOnly (Qubes drop-ins carry no SigLevel, qubes-builder-archlinux
   02f6d3b; multilib gets PackageRequired). The reply now says the answer holds for TrustedOnly, which the template
   uses, and that a revocation would matter only under TrustAll; it adds that TrustAll doesn't stop a mirror operator
   anyway, because any key in the keyring passes and pacman offers to import an unknown signing key, which
   `--noconfirm` accepts (`signing.c` 942-954, `util.c` question() preset). Nothing under TrustAll is claimed as tested.

2. Section 5 wrongly tied option B to a fingerprint list. Accepted, fixed: section 5 now says only C needs the
   inventory; B needs the revocation made or taken from `openpgp-revocs.d`, imported only after the re-signing
   succeeded and checked, and keeps the revoked key in the keyring. The reply no longer says keeping the key means a
   list; it names B as the alternative and its cost.

## Non-blocking

- Ownertrust vs validity: accepted. Reply facts say the delete clears ownertrust and a re-imported copy has no
  ownertrust and no trusted signature, so its validity is not full, which TrustedOnly needs.
- "--populate never re-adds it": accepted, worded as "the shipped keyrings don't contain it".
- Structure and evidence: accepted. Direct answer first, one permalink to the reimport log, called a container test
  with a keyring made the builder's way; no run count, no pacman-key --verify side note, no PR history.
- B versus C: accepted as written; C also notes the repository's existing `PKGBUILD-keyring-revoked` (one entry).
- "+27 lines" and "median 13 words": accepted, dropped from PLAN.md as arguments.
- D and the revision trigger: accepted. The reply answers now and names B as the alternative, so DemiMarie can ask for
  it; if she does, B becomes a pr-revision with its own plan, test commit, shape round and Arch check.
- Disclosure: accepted. The reply ends with the parenthesized disclosure naming source reading and container check
  (Claude Opus 5.5), text (Claude Fable 5.1), and review and cuts (GPT 6.3 Astra).

## Next

No new plan round: both blocking points were factual corrections that the critic's own choice (A, narrowed)
prescribes, and the round cap leaves one round for the text. The reply is rewritten by prose_writer.py from the
corrected facts and goes through one cut-only round (round 3, --kind reply).
