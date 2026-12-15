# EXP-U58-02: securedrop-client accepts unencrypted OpenPGP Literal Data packets because empty GPG stderr skips validation

In `securedrop-client`, both outer message decryption and outer file decryption skip `isExpectedGpgStderr()` whenever `qubes-gpg-client --decrypt` exits 0 with empty stderr. If a compromised server or proxy supplies an unencrypted OpenPGP Literal Data packet (`gpg --store`, tag 11), `sd-app` accepts it as a valid decrypted message or file.

## Root cause

In `freedomofpress/securedrop-client` (`72630be6f5`), `app/src/main/crypto.ts:326` (`decryptMessage`) and `app/src/main/crypto.ts:464` (`decryptFile`) check:

```ts
} else if (errorMessage.trim() && !isExpectedGpgStderr(errorMessage)) {
```

When `gpg --decrypt` processes an unencrypted Literal Data packet created with `gpg --store`, it writes the literal payload to stdout, writes nothing to stderr, and exits 0. Because `errorMessage.trim()` is empty (falsy), `isExpectedGpgStderr()` is never called, even though the file was never encrypted to the submission key.

## Threat model and priority

Proposed tag: `[bug:low]`.

This is a hardening defect, not a security boundary break. Any compromised server or `sd-proxy` already has the public submission key and can encrypt forged messages or files to the journalist. The check only fails to enforce the code's own documented strict GPG stderr validation (`crypto.ts` comment referencing gpg.fail).

## Live verification

Tested end to end in nested lab `u58` (`dom0` `boot_id` `0d7a7263-cea7-42e8-817b-716e9a0669dd`, KSM on at L0, KSM off in dom0, `securedrop-app=1.9.0~alpha.dev20261214061615+trixie`, `qubes-gpg-split=2.0.87-1+deb13u1`) across `sd-app -> sd-proxy -> stand-in API -> sd-gpg` (`poc/01-client-sync-hostile-api.log`):

1. Unencrypted `gpg --store` message (`22222222-2222-4222-8222-222222222204`) completed with `status: 3` (`FetchStatus.Complete`) and stored `plaintext: "U58_UNENCRYPTED_LITERAL_MESSAGE_PACKET"`.
2. Unencrypted `gpg --store` gzipped file (`22222222-2222-4222-8222-222222222205`) completed with `status: 3` and wrote `literal_unencrypted.txt` (`36` bytes) under `~/.config/SecureDrop/files/<src>/<item>/`.

## Duplicates and routing

No existing upstream issue was found. Tracker-only note with `PATCH-SPEC.md` for a Claude Fable 5.2 writer.
