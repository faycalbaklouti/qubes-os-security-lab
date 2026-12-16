# Facts for the reply to DemiMarie on QubesOS/qubes-core-agent-linux#712

Input for prose_writer.py, not a text to post. Written 16 Dec 2026 by Claude Opus 5.5 from the PR head (4545eea0,
same diff as our b073a3fa), pacman 7.1.0 and gnupg 2.4 sources, and one container run. Full fact sheet with every
source: FACTS-revocation.md.

## What we answer

DemiMarie, issue comment 7776308040 (16 Dec 15:34 UTC), verbatim: "Should this also import a revocation for the
published keys?"

The answer is no: it adds no protection beyond what the PR does, and the PR doesn't change. A reply of a few
sentences for DemiMarie, who knows OpenPGP and pacman. Direct answer first, then why. No offer, no question back.
The lane adds the disclosure sentence at the end; don't write one.

## Facts

1. The published keys are each template build's own pacman master key ("Pacman Keyring Master Key
   <pacman@localhost>"), made by `pacman-key --init` when the template image was built. Each build has a different one.
2. The PR deletes that key with `pacman-key --delete`, which runs `gpg --delete-key`. gpg clears the key's ownertrust
   when it deletes a public key (gnupg g10/delkey.c, `clear_ownertrusts`). After the repair the key is not in the
   keyring and has no ownertrust entry (proof page, container cases).
3. If the public key is imported again later, from a keyserver, WKD or by hand, it has no ownertrust and no signature
   from a trusted key. pacman's default SigLevel (TrustedOnly) requires a fully trusted key, so pacman refuses
   packages signed with it. Shown in a container run (pacman 7.1.0, gnupg 2.4.9, the PR's scriptlet, a keyring made
   the way the builder makes it): before the repair pacman installs a package signed with the published key; after
   the repair it refuses it; after re-importing the public key it still refuses it ("invalid or corrupted package
   (PGP signature)"), and also after `pacman-key --populate` and `pacman-key --init`.
4. `pacman-key --populate` never re-adds the published key: it imports only the shipped
   `/usr/share/pacman/keyrings/<keyring>.gpg` files, and the published key is in none of them.
5. gpg applies a revocation certificate only to a key in the keyring. After the repair gpg refuses it: "no public
   key - can't apply revocation certificate". So importing a revocation would mean keeping the published key in the
   keyring, revoked, instead of deleting it.
6. A `<keyring>-revoked` list (read by `pacman-key --populate`) only disables keys that are already in the keyring; it
   doesn't stop a later import either.
7. Shipping revocations would need the fingerprint of every published template build since January 2021. The PR
   instead finds the key from its key file on the template's own root volume, so it needs no list.
8. Proof: the section "If the published key comes back" on the proof page, PROOF_URL, with the log
   `logs/container/reimport-after-repair.txt`.

## Leave out

The pacman-key --verify trust-check quirk (side observation, tracker only). Line numbers. The history of the PR
(that an earlier version carried a fingerprint list). Lab names, process, models. Fact 6 is optional if the text is
clearer without it.
