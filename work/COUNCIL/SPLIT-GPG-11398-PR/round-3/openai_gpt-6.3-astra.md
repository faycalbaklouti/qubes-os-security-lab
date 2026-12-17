BLOCKING:
- `gpg-client-wrapper:9-10,103-128,362-365` and the removal at base line 275 | Both option forms discard the supplied key ID and substitute `--always-trust` for every recipient. A caller asking to trust key A while encrypting to A and B now gets that treatment for B too. The recorded sops round trip uses separate calls and doesn't establish equivalent behavior for this case. [PR #61](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/61) doesn't establish approval for broadening recipient trust. | Keep the one-line removal from `gpg_allowed_options[]` in `src/gpg-common.h:209` (base). This fixes persistent backend trust, at the cost of rejecting sops calls that pass `--trusted-key`.
- `tests/splitgpg/tests.py:651-683` | The encryption test requires the broader substitution above. Lines 672-682 exercise the new wrapper guard and its exact diagnostic. Neither belongs to the remaining change. | Keep `test_090_trusted_key` and its setup and trust checks at lines 596-649.

NON-BLOCKING:
- Ownership | `parse_options()` in `src/gpg-common.c:373-387` enforces the shared allow-list for `src/gpg-client.c:39` and `src/gpg-server.c:64`. GnuPG owns the persistent trust database. The wrapper duplicates the substitution at lines 111-112 and 120-121, tracks encryption at 124-127 and filters again at 362-365. No scheduling changes.
- Existing helpers and fixtures | I searched both option tables, `parse_options()`, the wrapper's option handlers, `SplitGPGBase.setUp()`, the import tests, `test_080_option_parser` and `get_key_fpr()`. Keep the existing option enum and long-option entry so the parser reports a forbidden option. The existing fingerprint helper reads a secret key and returns only its abbreviated ID. It cannot replace the new backend validity and ownertrust check.
- Test coverage | `test_090` checks observable trust state and rejection, although the updated client rejects the request before it reaches the backend. The supplied old-client/new-backend result separately demonstrates server enforcement. `test_080` already accepts forbidden options. No existing test needs changing.
- Public behavior | The wrapper also treats standalone `-e` differently from grouped short options such as `-ae`. Removing the translation avoids that distinction and the new `trusted_key && !encrypt` condition. No global defaults or existing tests change. The compatibility loss must remain explicit, particularly given the mixed-version concern in [PR #90](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/90).

CHOICE: n/a

VERDICT: shrink
