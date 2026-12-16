# Plan: answer DemiMarie's revocation question on QubesOS/qubes-core-agent-linux#712

Author: Claude Opus 5.5 (lane RESUBMIT-V3-core-agent-linux), 16 Dec 2026. Facts and sources: FACTS-revocation.md
(given as context); container log `revocation/reimport-run{1,2,3}.txt`.

## Problem

DemiMarie (Qubes team) asked on our [sec:high] PR: "Should this also import a revocation for the published keys?"
The PR's `post_upgrade()` re-signs the installed keyrings with a new master key held only in the ramfs, then
deletes the published master key with `pacman-key --delete` (`gpg --delete-key`, which also clears its ownertrust).
We must decide whether to add a revocation to the PR, and answer her.

## Options

A. No change; reply that a revocation adds nothing here, with the reasons and the container log.
   - For: the deleted key has no ownertrust; a copy that comes back (keyserver, WKD, by hand) is untrusted, and
     pacman's default TrustedOnly refuses its signatures. Shown in a container after re-import, `--populate` and
     `--init` (3 runs). `--populate` never re-adds it: it is in no shipped keyring file.
   - Against: a revoked key would stay invalid even if someone later gave a re-imported copy a local signature or
     ownertrust by hand; a deleted one would not. That takes root and a deliberate act on the template, which
     already lets them add any key, so it gives no protection against the attacker in the PR (a mirror operator).

B. Revoke instead of delete: after the re-signing, make a revocation with the old secret key (still on the root
   volume below the ramfs) or use gpg's `openpgp-revocs.d/<fpr>.rev`, import it, keep the revoked key.
   - For: gpg merges a later re-import with the stored revocation, so the key stays invalid even after a manual lsign.
   - Against: more code in the scriptlet (making and importing the revocation, checking it applied); the revoked key
     stays listed in every template's keyring; revoking before the re-signing finished would drop every Arch and
     Qubes key's validity, so the order must be guarded. Same protection against the PR's attacker as A.

C. Ship revocations or a `<keyring>-revoked` list for all published keys (in a keyring package or this repo).
   - For: also covers systems that copied a published key elsewhere.
   - Against: each template build has its own master key, so it needs every build's fingerprint since January 2021;
     that list is the shape of the PR's first version, removed in the rework. A `-revoked` list only disables keys
     still in the keyring (pacman-key 7.1.0 `--populate`), so after the delete it does nothing.

D. Reply with a question back (what threat she has in mind) and change nothing yet.
   - Against: she asked a yes/no design question; the facts answer it, and a question back adds a round trip.

## Maintainers' preference (evidence)

- The repository guide (qubes-code-quality references/repos/qubes-core-agent-linux.md): smallest change, reuse the
  existing helpers; the PR reuses `populate_keyring()`'s pacman-key calls from qubes-meta-packages.
- Maintainers objected to "the amount of duplication" in one of our PRs (qubes-core-admin#999) and to "unfiltered
  LLM output"; the rework of #712 cut the posted head (740 lines with a fingerprint list) to 27 lines under that
  standard. Option C brings that list back; B grows the scriptlet.
- DemiMarie asks a question, not for a change; a short, sourced direct answer fits.

## Choice

A, if the critic finds no case where the PR's attacker (a mirror operator, or a qube reading the root volume) is
stopped by a revocation but not by the delete. The reply states the no first, then why: ownertrust is cleared with
the delete; re-import stays untrusted (container log); a revocation can't apply to a deleted key, so it would mean
keeping the key revoked (B) or a fingerprint list (C). If the critic shows such a case, switch to B and queue a
pr-revision item instead.

## Decision after plan round 2 (GPT 6.3 Astra; answers in COUNCIL/.../round-2/RESPONSES.md)

A, narrowed. The critic found no case where a revocation stops the PR's attacker under the template's policy, and
chose A too, with two corrections now made: (1) the claim holds for TrustedOnly, the default every repository of
the template uses; under TrustAll an untrusted re-imported key passes, so a revocation would matter there, but
TrustAll lets any key in the keyring through and pacman offers to import unknown signing keys, so it doesn't stop a
mirror operator either way (pacman 7.1.0 source; not tested); (2) only C needs a fingerprint list, B doesn't. The
reply answers no for the default policy, says where a revocation would differ, and names B and its cost so the
maintainers can ask for it. FACTS-revocation.md sections 5 and 6 carry the corrected facts.
