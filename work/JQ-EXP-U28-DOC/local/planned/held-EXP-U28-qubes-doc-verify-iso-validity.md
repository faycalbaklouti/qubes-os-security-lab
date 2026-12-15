# Held: EXP-U28-qubes-doc-verify-iso-validity

Not submitted. Kept in the tracker only.

## Why

The second-model-family review (EXP-U28-DOC-GEMINI-REVIEW/VERDICT.md, 14 Dec 2026) downgraded this item from `[sec:low]` to `[bug:low]`. Its reasons, checked against the logs it cites:

- `gpg2 -v --verify` is read-only and prints `[unknown]` together with its explicit warning ("This key is not certified with a trusted signature! There is no indication that the signature belongs to the owner.") for a look-alike key. No tool or protocol bypass was shown.
- The page already spends most of its length on authenticating the Qubes Master Signing Key and the release key out of band. In the strengthened scenario (a key file holding the published key plus a second key with the same user ID), a reader is misled only after ignoring four separate GnuPG outputs: `imported: 2`, a second `[ unknown]` key in `--check-signatures`, the same in `gpg2 -k`, and the warning in `--verify`. The verifier's own README concedes that a reader who heeds the warning, or notices the second key, is not misled.
- So this is documentation hardening and clarity, not a demonstrated security issue under the Qubes threat model.

As a `[bug:low]` item it falls under the user's 14 Dec 2026 decision to stop new non-security submissions ("stop non security only"). No user has reported the problem, so marmarek's qubes-devel request (user-reported issues first) also applies.

## What would unblock it

A user report or a maintainer asking for it. Before any submission, the patch (`EXP-U28-ver/patches-v2/v2-verify-iso-validity.patch`) needs the three gaps the review lists:

1. Add the forged-key cause to the Troubleshooting entry for gpg's "not certified with a trusted signature" warning (`project-security/verifying-signatures.rst`, lines 510-521 at `43dfee9c`), which today lists only harmless causes.
2. Word the check as "does not end with `[full]` or `[ultimate]`" instead of naming only `[unknown]`, so `[marginal]` and `[ undef ]` are covered.
3. Say at the `--check-signatures` / `gpg2 -k` steps that only one release key should appear, and align the re-verify section's wording with its own `[full]` sample output.

The planned body `EXP-U28-ver/planned/06-pr.md` claims a security impact and must not be used as written. The finding, proof and patch stay public in the tracker: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f2f893d38cbd2b561af612a7868c52667d34a5ff/proofs/QubesOS__qubes-doc__security-pages-4.3.2/06-verify-iso-validity/README.md

## Duplicate check (14 Dec 2026, 11:34 UTC)

No PR or issue by us or anyone else changes this paragraph. Open PR QubesOS/qubes-doc#1761 adds a paragraph right after it (a textual neighbour, different content).
