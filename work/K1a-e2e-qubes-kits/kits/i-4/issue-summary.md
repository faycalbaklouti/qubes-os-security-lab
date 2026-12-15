Title: [low priority] split-gpg: a client can make the backend trust any key in its keyring, for all clients

### Qubes OS release

Qubes OS 4.3.2, qubes-gpg-split 2.0.87 (fedora-44-xfce template, GnuPG 2.4.9). Also reproduced with a build of main (7cf7339, 2.0.89).

### Brief summary

Classic Split GPG (`qubes.Gpg`) lets a client pass `--trusted-key KEYID`. GnuPG then stores that key as ultimately trusted in the backend's `trustdb.gpg`, and it stays there. Every later `--verify` from any client of that backend reports `TRUST_ULTIMATE` for signatures made with that key.

So a compromised client can make the backend vouch for a key towards other clients of the same backend. The key must already be in the backend's keyring. Only setups that added a `qubes.Gpg` policy are affected; `qubes.Gpg2` is not.

### Steps to reproduce

1. Backend qube `vault` with its own key and a third party's public key imported, no trust set. dom0 policy: `qubes.Gpg * client-a @default allow target=vault` and the same for `client-b`.
2. In `client-b`: `qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc` prints `TRUST_UNDEFINED`.
3. In `client-a`: `qubes-gpg-client --trusted-key <third-party-fpr> -k`
4. In `client-b`, run step 2 again.

### Expected behavior

`TRUST_UNDEFINED` in step 4, as in step 2.

### Actual behavior

`TRUST_ULTIMATE` in step 4. It survives `gpg --update-trustdb` and `gpg --check-trustdb` in the backend, and the key is missing from `gpg --export-ownertrust`. It goes away only when the owner resets that key's ownertrust, for example `echo <fpr>:2: | gpg --import-ownertrust`.

### Additional information

I ran these steps between real qubes on Qubes OS 4.3.2. Logs: <PROOF_URL>

sops gets `--trusted-key` through `qubes-gpg-client-wrapper`, which is why the option was allowed (d1b3dff, #5595). As a side effect, every sops run through the wrapper also leaves its recipients ultimately trusted in the backend.

A tested patch is here: <PATCH_URL>. It removes `--trusted-key` from the allowed options, and the wrapper sends `--always-trust` in its place. With it, the request above is refused even from an unpatched client, and sops 3.13.3 still encrypts and decrypts through the wrapper without leaving trust behind. I can open it as a PR if you want this approach.

Written with AI assistance.
