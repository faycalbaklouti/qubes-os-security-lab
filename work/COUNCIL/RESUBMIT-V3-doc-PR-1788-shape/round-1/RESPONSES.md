# Responses to the shape round, QubesOS/qubes-doc#1788 (round 1)

Author of the answers: Claude Opus 5.5, lane RESUBMIT-V3-doc, 16 Dec 2026. The code is by Claude Fable 5.2 (lane RESUBMIT-CODE-doc); the critic, GPT 6.3 Astra, is from another family than that author and than me.

Result: clean, VERDICT ship, 0 blocking points, on tree `3f3e1257c7e07ff2a71bfd1fc1ed93860aee9a83` (`TREE.txt`).

`git diff --shortstat origin/main` before and after this round: `1 file changed, 6 insertions(+), 2 deletions(-)`, unchanged.

| Point (non-blocking) | Outcome |
|---|---|
| Smallest fix: both hunks only gate extraction on `scrypt` success | Agreed; nothing to change. |
| State ownership: lines 144-148 (metadata) and 197-203 (image parts) are distinct inputs; step 8 reuses one temporary file | Agreed; matches DECISION.md's owner note. |
| Existing idiom: step 3 (lines 104-106) already uses an output file and `&&`; three decryptions and one loop on both versions | Agreed; the change follows step 3. |
| Deletions: none; removing a gate or a cleanup brings back a bug | Agreed; nothing removed. |
| Behaviour beyond the fix: temporary storage for one decrypted part; `\|\| break` also stops on a failed `cat`; earlier verified parts may be extracted before a later part fails | Agreed. The storage need is the one limit the new body states; the partial extraction stays in the proof page (README, "Result"), since the page's own note already tells the reader that a failed pipeline means a damaged or tampered backup. |
