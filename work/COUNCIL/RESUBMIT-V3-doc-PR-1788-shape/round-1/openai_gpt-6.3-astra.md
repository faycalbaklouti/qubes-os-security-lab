BLOCKING: none

NON-BLOCKING:
- Smallest fix | Release each decrypted part to the extraction pipeline only after `scrypt` succeeds. Both hunks do only that.
- State ownership | `user/how-to-guides/backup-emergency-restore-v4.rst:144-148` owns the metadata file; lines 197-203 own the image parts. The gates at lines 146 and 200 handle distinct inputs. Step 8 reuses one temporary file across iterations.
- Existing idiom | Searched both page versions for `scrypt dec`, `mktemp`, `while read`, `tar -xv` and cleanup commands. Step 3 at lines 104-106 already uses an output file followed by `&&`. Both versions have three decryptions and one loop. No shared helper or test fixture applies.
- Deletions | None. Removing either gate restores premature extraction. Removing either cleanup leaves decrypted data behind. No branches or tests exercise only a guard.
- Behaviour beyond the fix | Temporary storage for one decrypted part is now required. Line 200 retains `|| break` and also stops on a failed `cat`. Part ordering, compression defaults and extraction targets stay unchanged. Earlier verified parts may still be extracted before a later part fails.

CHOICE: n/a
VERDICT: ship
