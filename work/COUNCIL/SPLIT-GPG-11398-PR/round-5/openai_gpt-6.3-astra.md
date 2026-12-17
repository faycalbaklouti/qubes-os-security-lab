BLOCKING: none

NON-BLOCKING:
- Smallest fix | Removing `opt_trusted_key` from `gpg_allowed_options[]` at `src/gpg-common.h:209` (base) fixes the reported symptom, and the production diff does only that.
- Ownership | `parse_options()` at `src/gpg-common.c:373-387` enforces the shared allow-list for `src/gpg-client.c:39` and `src/gpg-server.c:64`. The diff introduces no second filter. This follows the approach in [#107](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/107) and [#108](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/108).
- Reuse | I searched the parser, option tables, wrapper and integration tests for trust handling, key generation, imports and fingerprint lookups. `SplitGPGBase.setUp()` supplies both qubes and their policies. `get_key_fpr()` at `tests/splitgpg/tests.py:738-746` returns a shortened secret-key identifier, not the imported public key's fingerprint and trust values.
- Deletions | None. `backend_trust()` at `tests/splitgpg/tests.py:596-608` reads the same state before and after the request at lines 630 and 639. `test_090_trusted_key` checks observable backend state and client rejection. It does not merely exercise a guard. `test_080_option_parser` accepts forbidden options without checking their effect on backend trust.
- Compatibility | The unchanged wrapper forwards `--trusted-key`, so sops encryption through Split GPG fails when either endpoint is updated. Decryption remains supported. The fix commit names this consequence. No other operators, defaults or existing tests change.
- Verification | Confirmed tree `2919a1896baed2c8636239e1e5f5332fb5069e8c` and both changed file hashes. This was a source review; I did not run the integration suite.

CHOICE: n/a

VERDICT: ship
