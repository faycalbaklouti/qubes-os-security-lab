BLOCKING: none

NON-BLOCKING:
- Reject a missing YubiKey digest before comparison and an incomplete NitroKey3 digest before deriving the OTP. The diff does only that. | Keep both checks.
- The top-level `bin/yk-auth` script owns both decisions. Lines 62-68 compute the two YubiKey digests, line 71 checks the primary digest, and line 72 compares both. Lines 88-89 compute the NitroKey3 digest, and line 91 checks its length before line 92 uses it. | No duplicated check or scheduling logic to remove.
- I searched `bin/yk-auth` for digest calculations, response comparisons, nonempty checks and length checks, and checked the repository guide for fixtures. Line 28 already uses `-n` for a computed hash. There is no shared validator, digest-length constant or test fixture. | Keep the checks local.
- `bin/yk-auth:90` suggests the check validates the secret itself. It checks the resulting digest length. | Drop the comment. No branch or test needs removal, and no test merely exercises a guard.
- `bin/yk-auth:71` checks only the primary digest. Both calculations use the same key, so this covers the reported key errors. It does not establish that the alternate calculation succeeded independently. | Keep the claim limited to the reported failure. The existing comparison operators, configuration defaults, successful authentication paths and counter update are unchanged. No tests were modified or run in this review.

CHOICE: n/a

VERDICT: ship
