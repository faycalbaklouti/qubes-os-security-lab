# RESPONSES, 11366 prose round 2 (title.txt and body.md), RESULT: clean

- Title: the one cut was taken. Final title: "split-gpg2 lets a client qube sign with an RSA subkey by requesting decryption [sec:mid]".
- Body: all 8 cuts were taken (cut-body.md), with two restorations, because style-check failed the cut text on the security grounds ("missing: what they control, boundary, what was shown"):
  - "A compromised client qube with policy access to split-gpg2 can sign with the vault qube's RSA signing subkey without signing confirmation." goes back to the round-1 clean sentence "A compromised client qube allowed by policy to use split-gpg2 can get signatures from the RSA signing subkey in another qube, the vault, without signing confirmation." (what they control, and the boundary: another qube).
  - "On bare-metal Qubes OS 4.3.2, a decryption request returned a valid signature over an unapproved message." goes back to "Reproduced on bare-metal Qubes OS 4.3.2: a decryption request with the signing subkey returned a valid signature over a message nobody approved." (what was shown).
- Nothing else differs from cut-body.md. Round 3 was not needed: the restorations are round-1 clean text.
- Reader answer 6 quoted only the disclosure sentence (always stays).
- style-check on the final title and body: 0 failures, 2 warnings (S11, the gpg usage markers `[S]`/`[E]` the reader needs to make the key; W11, the four Assuan commands a reviewer looks for in the PR).
