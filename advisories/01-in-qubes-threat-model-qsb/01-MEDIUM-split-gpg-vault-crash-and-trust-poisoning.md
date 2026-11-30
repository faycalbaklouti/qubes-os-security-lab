# Split-GPG: Vault Stack Overflow and Permanent Trust Database Poisoning

- **Severity:** MEDIUM (Official Qubes Threat Model — untrusted client qube -> GPG vault)
- **Affected package:** `qubes-app-linux-split-gpg` (Split-GPG v1)
- **Adversarial verification:** Confirmed by both `anthropic/claude-fable-5-2` and `google/gemini-4-carbon`.
- **Verbatim trace & replay:** [`.txt`](../../traces/02-split-gpg-stack-oob-and-trustdb-poisoning.txt) · [`.cast`](../../traces/02-split-gpg-stack-oob-and-trustdb-poisoning.cast)
- **Verified patch:** [`patches/qubes-app-linux-split-gpg.patch`](../../patches/qubes-app-linux-split-gpg.patch) (ASan + real GnuPG `make check` 100% pass)

## What Goes Wrong in Plain English
1. **Stack buffer overflow in the GPG vault (`src/multiplex.c:91-92`):** When the vault reads an 8-byte message header in chunks, it adds the byte count to `&untrusted_hdr` (a pointer to an 8-byte struct instead of a byte pointer). C multiplies the offset by 8, writing up to 56 bytes past the end of the stack buffer. A compromised client qube with Split-GPG access can send a split header to crash or corrupt stack memory inside `gpg-server` in your vault.
2. **Permanent trust poisoning across all qubes (`src/gpg-common.h:209`, `src/gpg-common.c:436`):** The option allow-list lets an untrusted client pass `--trusted-key <KEYID>`, which permanently writes that key as `TRUST_ULTIMATE` into the vault's `trustdb.gpg`. It also allowed `--trust-model classic` and `--trust-model pgp`, which permanently overwrite the stored trust model in `trustdb.gpg` (verified live with GnuPG 2.4.4). Every other qube sharing the vault then trusts the attacker's signatures.

## How It Was Fixed & Verified
- Cast `&untrusted_hdr` to `unsigned char *` before adding the byte offset in `multiplex.c`, and added a C ASan/UBSan test (`src/test-multiplex.c`) splitting headers at every byte offset `k = 1..7`.
- Removed `--trusted-key` from the allow-list and restricted `--trust-model` to non-mutating modes (`always`, `direct`, `auto`), verified with real `gpg` (`src/test-trust-options.sh`).
- Full reproduction and mitigation instructions: [`advisories/WORKAROUNDS.md`](../WORKAROUNDS.md).
