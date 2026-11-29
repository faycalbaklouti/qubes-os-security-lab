# QSB-DRAFT-02: Stack buffer overflow in split-gpg multiplexer, cross-client trustdb pollution, and split-gpg2 filtering/framing bugs

- **Date:** 2026-11-29
- **Components:**
  - `QubesOS/qubes-app-linux-split-gpg` (base `36bffc2`, fixed in `6707eea`)
  - `QubesOS/qubes-app-linux-split-gpg2` (base `506ed5d`, fixed in `dcb9db5`)
  - `QubesOS/qubes-app-linux-gpg-sign` (base `22cf787`, fixed in `af069f3`)
- **Severity:** **MEDIUM** (vault-side stack OOB write & cross-client GPG trust database poisoning)
- **Audit Report:** [audit/phase2/split-gpg.md](../../audit/phase2/split-gpg.md)
- **Verified Patches & Evidence:**
  - [patches/qubes-app-linux-split-gpg.patch](../../patches/qubes-app-linux-split-gpg.patch)
  - [patches/qubes-app-linux-split-gpg2.patch](../../patches/qubes-app-linux-split-gpg2.patch)
  - [patches/qubes-app-linux-gpg-sign.patch](../../patches/qubes-app-linux-gpg-sign.patch)
  - [patches/split-gpg-evidence.md](../../patches/split-gpg-evidence.md)

## Summary

1. **Stack buffer overflow & framing desynchronization in `split-gpg` (`src/multiplex.c:91-92`) — MEDIUM (CWE-468 / CWE-787):**
   `read(fd_input, (&untrusted_hdr)+total_read_len, sizeof(struct header)-total_read_len)` performs pointer arithmetic on `struct header *` (8 bytes) instead of `char *`. When an 8-byte multiplexed frame header arrives across two `read()` calls (`k` bytes, then `8-k`), the second `read()` writes at byte offset `8*k` (8..56 bytes past the 8-byte `untrusted_hdr` stack variable), leaving bytes `k..7` stale/uninitialized and desynchronizing frame boundaries. Confirmed with AddressSanitizer (`stack-buffer-overflow WRITE of size 7 at offset 40 past [32, 40) untrusted_hdr`).
2. **Cross-client backend `trustdb.gpg` persistence via `--trusted-key` (`src/gpg-common.h:209`, `gpg-client-wrapper:275`) — MEDIUM:**
   `opt_trusted_key` was included in `gpg_allowed_options[]` under the assumption that it only affected a single invocation. In GnuPG, `--trusted-key <keyid>` permanently writes `TRUST_ULTIMATE` into the vault backend's `trustdb.gpg` (and `--trust-model tofu` creates `tofu.db`). Confirmed with real `gpg-client` -> `gpg-server`: a third-party signature changed permanently from `TRUST_UNDEFINED` to `TRUST_ULTIMATE` for subsequent unrelated callers.
3. **`split-gpg2` Assuan filter & state-machine defects (`splitgpg2/__init__.py`) — LOW:**
   - `:873` `estream_unescape()` slices `char[1:2]` instead of `char[1:3]`, corrupting `:` (`:`) and `\` (`\`) in key UIDs shown in pinentry.
   - `:1283-1285` `untrusted_flags == [b'nocomp']` returns early *before* checking `known_*_curves`, letting arbitrary curve names bypass the curve allow-list when `allow_keygen = yes`.
   - `:436-437` Command loop checks `not self.client_reader.at_eof()` without checking if `close()` was called after a `Filtered` error, allowing pipelined commands buffered behind a rejected command to trigger `request_timer` approval prompts and timestamp updates.
   - `:647-649` `client_write()` never calls `drain()`, allowing a client that stops reading to grow backend vault memory unboundedly.
   - `:849` Long non-ASCII UIDs trigger `AssertionError` against `MAX_LINE_LENGTH`, rendering valid keys unusable.
4. **`gpg-sign` post-policy fingerprint case folding (`qubes-gpg-signer.c:98-100`) — LOW:**
   qrexec policy evaluates `+argument` case-sensitively, but `qubes-gpg-signer` silently folded `a-f` to `A-F` afterwards, allowing lowercase/mixed-case arguments to evade a case-specific `deny` policy rule.

## Real-Life Impact

- **Vault process memory corruption & framing desync (`split-gpg`):** A compromised untrusted client qube (e.g., an email or work AppVM allowed to invoke `qubes.Gpg`) that segments an 8-byte frame header over qrexec triggers a stack-buffer-overflow in the backend vault's `gpg-server` process (aborting under `_FORTIFY_SOURCE` on Fedora or corrupting adjacent stack buffers and desynchronizing framing on unfortified builds).
- **Silent GPG trust subversion across security domains (`split-gpg`):** A single compromised client qube authorized to call `qubes.Gpg` can permanently mark an attacker-controlled key as `TRUST_ULTIMATE` in the shared vault's `trustdb.gpg`. Every other qube sharing that GPG vault (and the vault user directly) will subsequently verify signatures from that attacker key as ultimately trusted without any warning.
- **Pinentry/approval confusion and vault memory exhaustion (`split-gpg2`):** Pipelined commands after a filtered violation still fire approval prompts/timers; unread responses can exhaust vault RAM; and `allow_keygen=yes` configurations forward unvalidated curve names when `nocomp` is set.

## Affected Systems

All Qubes OS R4.2 and R4.3 systems using `qubes-gpg-split` (`<= 2.0.87`), `split-gpg2` (`<= 506ed5d`), or `qubes-app-linux-gpg-sign` (`<= 22cf787`).

## Patching & Verification

All three repositories have been patched and independently verified on AWS (`<redacted-ip>`):
- `qubes-app-linux-split-gpg` (`6707eea`): EINTR-safe byte-pointer `read_all()` in `src/multiplex.c`; removed `opt_trusted_key` and restricted `--trust-model` to `always|pgp|classic|direct|auto`. Verified: pre-fix ASan caught `stack-buffer-overflow` and `TRUST_ULTIMATE` persistence; post-fix `make -C src check` passed (`-Wall -Wextra -Werror -fsanitize=address,undefined`, 7 split-header frames `k=1..7` + 12/12 real GnuPG trustdb checks).
- `qubes-app-linux-split-gpg2` (`dcb9db5`): fixed `char[1:3]`, curve check before `nocomp`, `await drain()`, `self.closed` loop exit, and UTF-8 boundary UID truncation. Verified: 32 passed, 36 subtests passed (`pytest`).
- `qubes-app-linux-gpg-sign` (`af069f3`): rejects lowercase `a-f` fingerprints with exit 16. Verified: `make check` passed under ASan/UBSan.
