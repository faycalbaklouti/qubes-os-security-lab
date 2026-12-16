# RESPONSES, 11366 prose round 1 (RESULT: clean)

- All 6 cuts taken (cut-body.md), with two security-grounds facts restored. style-check on the cut text failed with "security-grounds ... missing: boundary, what was shown".
  - "the vault qube's RSA signing subkey" goes back to "the RSA signing subkey in another qube, the vault" (the boundary).
  - "On bare-metal Qubes OS 4.3.2, the signing subkey produced ..." goes back to "Reproduced on bare-metal Qubes OS 4.3.2: a decryption request with the signing subkey returned ...". The cut removed both the word for what was shown and the path, a decryption request, which is the finding itself. Without it the vault's log line in the next sentence doesn't follow.
- Nothing else changed. The reader restated the lead and had no open points.
