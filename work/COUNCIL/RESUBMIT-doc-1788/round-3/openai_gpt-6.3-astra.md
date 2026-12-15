BLOCKING: none

NON-BLOCKING:
- Smallest fix | Pass each decrypted part to the extractor only after `scrypt` succeeds. Both hunks do only that.
- Ownership | In `user/how-to-guides/backup-emergency-restore-v4.rst:144-148`, step 6 owns the metadata file. At lines 197-203, step 8 owns the data file and reuses it across iterations. Lines 146 and 200 check separate inputs. Neither repeats a verification or adds a loop.
- Existing helpers | Searched for `scrypt dec`, `mktemp`, `private.img.*.enc`, HMAC checks and test fixtures. Lines 105-106 already use the same success check for the header. The v2 and v3 pages use OpenSSL. No shared restore helper or fixture exists.
- Deletions | None. Both steps need their own temporary file and cleanup because readers repeat steps 7-9 independently (line 226). Removing `|| break` would let the loop continue after a failed part. No tests were added or changed; none exercise only a guard.
- Behaviour beyond the fix | Each step now requires temporary space for one decrypted part. At line 200, `|| break` also covers a failed `cat`. A later failure can leave a shortened image containing verified data. The supplied evidence also shows that a failed final part containing no file data can still leave `tar` returning zero. Keep the claim limited to which bytes reach extraction. No compression defaults or ordering changed.

CHOICE: n/a

VERDICT: ship
