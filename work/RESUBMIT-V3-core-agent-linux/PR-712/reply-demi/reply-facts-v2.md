# Facts for the reply to DemiMarie on QubesOS/qubes-core-agent-linux#712 (v2, after plan round 2)

Input for prose_writer.py, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the PR head (4545eea0),
pacman 7.1.0, gnupg 2.4 and qubes-builder-archlinux sources, and one container run. Full fact sheet with sources:
FACTS-revocation.md (sections 4-6).

## What we answer

DemiMarie, issue comment 7776308040 (16 Dec 15:34 UTC), verbatim: "Should this also import a revocation for the
published keys?"

Answer: not needed for pacman's default trust level, which the template uses; the PR doesn't change. A short reply
for DemiMarie, who knows OpenPGP and pacman. Direct answer first, then why, then where a revocation would differ and
what keeping the key revoked would take. No question back, no offer phrase ("happy to", "let me know"). The lane
adds the disclosure sentence at the end; don't write one.

## Facts

1. The PR deletes the template's published master key with `pacman-key --delete` (`gpg --delete-key`), after the
   installed keyrings are re-signed with a new master key that exists only in the ramfs. gpg clears the key's
   ownertrust when it deletes it.
2. If the public key is imported again later (keyserver, WKD, by hand), it has no ownertrust and no signature from a
   trusted key, so its validity is not full. pacman's default trust level, TrustedOnly, needs full validity, so pacman
   refuses packages signed with it.
3. Container test, with a keyring made the way the template builder makes it (pacman 7.1.0, gnupg 2.4.9): before the
   repair pacman installs a package signed with the published key; after the repair it refuses it, and it still
   refuses it after re-importing the public key, after `pacman-key --populate` and after `pacman-key --init`.
   The shipped keyrings don't contain the old master key, so `--populate` doesn't bring it back.
4. Every repository of the template uses TrustedOnly: the Qubes repository files set no SigLevel, and the builder adds
   `SigLevel = PackageRequired` for multilib.
5. A revocation would matter only under TrustAll, which accepts a key in the keyring without trust: there a
   re-imported copy would pass and a revoked one would be refused. TrustAll doesn't stop a mirror operator anyway:
   any key in the keyring passes, and pacman offers to import an unknown signing key from WKD or a keyserver, which
   `--noconfirm` accepts. Source reading, not tested; say so.
6. gpg applies a revocation only to a key in the keyring; after the delete it refuses it ("no public key - can't
   apply revocation certificate"). So importing a revocation means keeping the published key, revoked, instead of
   deleting it. The repair already knows which key it is, so that needs no list of fingerprints; it needs the
   revocation made and imported only after the re-signing succeeded, and the revoked key stays in the keyring.
7. Proof: section "If the published key comes back" on the proof page, PROOF_URL (container log and the
   trust-level paragraph).

## Leave out

Line numbers, run counts, the pacman-key --verify quirk, the PR's history, lab names, process, models, the
existing `qubesos-vm-revoked` list.
