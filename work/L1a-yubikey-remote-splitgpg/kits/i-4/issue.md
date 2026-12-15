Title: split-gpg: a client can make the backend trust any key in its keyring, for all clients

### Qubes OS release

Qubes OS 4.3 (qubes-gpg-split 2.0.89, qubes-app-linux-split-gpg main 7cf7339)

### Brief summary

Classic Split GPG (`qubes.Gpg`) lets a client pass `--trusted-key KEYID`. When the request checks the trustdb (for example `--verify` or `-k`), GnuPG stores that key as ultimately trusted in the backend's `trustdb.gpg`. The change outlasts the request.

After that, `--verify` from every client of the same backend reports `TRUST_ULTIMATE` for signatures made with that key. It stays until the trustdb is rebuilt (`gpg --update-trustdb`). The key does not show up in `gpg --export-ownertrust`.

So a compromised client can make the backend vouch for a key towards other, more trusted clients of the same backend. The key has to be in the backend's keyring already. If dom0 policy also lets that client call `qubes.GpgImportKey`, it can add the key itself.

### Steps to reproduce

1. Backend `vault` with its own key and a third party's public key imported, no trust set. `qubes.Gpg` allowed from `client-a` and `client-b`.
2. In `client-a`: `qubes-gpg-client --trusted-key <third-party-fpr> -k`
3. In `client-b`: `qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc`

### Expected behavior

`TRUST_UNDEFINED` in step 3, as before step 2.

### Actual behavior

`TRUST_ULTIMATE` in step 3.

### Additional information

Tested with gpg-server/gpg-client built from main, real GnuPG 2.4.5 (Fedora 41) and 2.4.7 (Debian 13), and a temporary GNUPGHOME. Not tested between real qubes.

`--trusted-key` was allowed for sops (d1b3dff, #5595). The PR #<PR> removes it from the allowed options, and `qubes-gpg-client-wrapper` passes `--always-trust` in its place, so sops keeps working without storing anything.

Split GPG 2 (`qubes.Gpg2`) is a different code base and is not affected. Qubes 4.3 ships no `qubes.Gpg` policy, so only setups that added one are affected.

Written with AI assistance.
