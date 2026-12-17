BLOCKING:
- `gpg-client-wrapper:9-10,103-128,302-303,362-365` | Remove the mapping and restore the original pass-through arm. The sops regression is real (`20-mixed.log:12-16`), but the replacement silently expands trust beyond the requested key. I tested GnuPG 2.4.4 locally with two unrelated keys. Encrypting to B with `--trusted-key A` failed with exit 2 and no ciphertext. With `--always-trust`, it succeeded with exit 0 and 305 bytes of ciphertext. The wrapper discards A without checking the recipient. The [merged sops support](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/31) establishes the compatibility requirement, not permission to change other callers' trust decisions. | Removing `opt_trusted_key` from `src/gpg-common.h:209` fixes persistent backend trust. The smaller fix breaks sops encryption, as the supplied log demonstrates.
- `tests/splitgpg/tests.py:651-682` | Remove `test_091_trusted_key_wrapper` with the mapping. Its encryption and decryption checks exercise real behaviour, but only with matching keys. Its second half checks the wrapper-specific rejection. | Keep `test_090_trusted_key` and its trust-state helpers at lines 596-649.

NON-BLOCKING:
- Ownership | `parse_options()` at `src/gpg-common.c:373-387` enforces the shared allow-list for `src/gpg-client.c:39` and `src/gpg-server.c:64`. The wrapper separately translates both option forms at lines 110-123, records encryption at 124-128 and filters commands at 362-365.
- Existing helpers and fixtures | I searched the option tables, parser, wrapper and `TC_00_Direct`. Keep the enum and long-option entry at `src/gpg-common.h:102,356` for the existing forbidden-option diagnostic. `test_080_option_parser` skips forbidden options; it cannot replace `test_090`. The existing import tests do not check ownertrust.
- Scope | Neither new test merely exercises a guard. The mapping changes recipient validation and rejects grouped encryption flags such as `-ea`. No existing test or default changes. The mixed-version log confirms backend rejection independently of the patched client's earlier refusal.

CHOICE: n/a
VERDICT: shrink
