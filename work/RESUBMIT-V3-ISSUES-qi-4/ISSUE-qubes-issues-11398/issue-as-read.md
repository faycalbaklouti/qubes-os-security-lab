# A Split GPG client can make the backend trust any key in its keyring for all clients [sec:low]

### Qubes OS release

4.3.2, with qubes-gpg-split 2.0.87 (fedora-44-xfce template, GnuPG 2.4.9). Also reproduced on main (7cf7339, 2.0.89).

### Brief summary

A compromised classic Split GPG client can make the backend mark any key in its keyring as ultimately trusted with `--trusted-key KEYID`. GnuPG records that trust in the backend's trust database, affecting all clients of that backend. I reproduced this between real qubes on Qubes OS 4.3.2: after client A's request, verifying a third-party signature in client B went from `TRUST_UNDEFINED` to `TRUST_ULTIMATE`. This requires a user-added `qubes.Gpg` policy, a shared backend and a key already in its keyring. `qubes.Gpg2` is not affected.

### Steps to reproduce

1. Use a backend `vault` with its own key and an imported third-party public key with no trust set. In dom0, allow both clients in the policy:
   ```
   qubes.Gpg * client-a @default allow target=vault
   qubes.Gpg * client-b @default allow target=vault
   ```
2. In `client-b`, run `qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc`. It prints `TRUST_UNDEFINED`.
3. In `client-a`, run `qubes-gpg-client --trusted-key <third-party-fpr> -k`.
4. Repeat step 2.

### Expected behavior

Step 4 prints `TRUST_UNDEFINED`.

### Actual behavior

Step 4 prints `TRUST_ULTIMATE`:
```
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
$ [client A] qubes-gpg-client --trusted-key 4235EAD2B9603E826202F6EC69352036C6DF41CB -k >/dev/null; echo $?
gpg: key 69352036C6DF41CB marked as ultimately trusted
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
```

### Additional information

- Cause: `--trusted-key` is on the allowed list so that sops can use it through `qubes-gpg-client-wrapper` (d1b3dff, #5595). Each sops run through the wrapper leaves its recipients ultimately trusted in the backend.
- Persistence: the trust survives `gpg --update-trustdb` and `gpg --check-trustdb` in the backend. `gpg --export-ownertrust` omits the key.
- Workaround: in the backend, reset that key's ownertrust, for example with `echo <fpr>:2: | gpg --import-ownertrust`.
- Patch: [0001-Disallow-trusted-key.patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d2d04ed392a8d3df8d9d85b4969076a5cfca147/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/patch/0001-Disallow-trusted-key.patch). It disallows `--trusted-key` and makes the wrapper send `--always-trust` instead. The patched backend rejects the request (`Forbidden option: --trusted-key`) even from an unpatched client. sops 3.13.3 still encrypts and decrypts through the wrapper, and no trust is left behind.
- Logs, scripts and the same run on main: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d2d04ed392a8d3df8d9d85b4969076a5cfca147/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)

Would you accept this approach as a PR?

Written with AI assistance: an AI agent ran the test between real qubes and wrote this text, and no person checked them by hand.
