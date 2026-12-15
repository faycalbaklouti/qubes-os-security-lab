# PATCH-SPEC for EXP-U58-02 (for Claude Fable 5.2 writer)

Target repository: `freedomofpress/securedrop-client` (`main` head checked: `72630be6f5c6b82df7a14c21273e08b33e7db009`).
Target file: `app/src/main/crypto.ts` (`decryptMessage` around line 326, `decryptFile` around line 464).

## Problem

Both `decryptMessage` (outer layer) and `decryptFile` guard stderr validation with `errorMessage.trim() && !isExpectedGpgStderr(errorMessage)`. An unencrypted OpenPGP Literal Data packet (`gpg --store`) makes `gpg --decrypt` exit 0 with empty stderr, skipping the check.

## Required fix

1. Remove the `errorMessage.trim() &&` short-circuit on the outer-layer validation in `decryptMessage` and `decryptFile`, so empty stderr is rejected by `!isExpectedGpgStderr(errorMessage)` (requiring GPG to report public-key decryption to the submission key).
2. Alternatively (stronger), pass `--status-fd 3` in `decryptFile` as well and verify `DECRYPTION_OKAY` / `DECRYPTION_KEY` against `submissionKeyFingerprint`, matching the inner-layer check.
3. Add unit tests with `gpg --store` payloads for both `decryptMessage` and `decryptFile`, asserting `CryptoError` is thrown.
