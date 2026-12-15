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

`TRUST_ULTIMATE` in step 4. From the run with the shipped 2.0.87:

```
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
$ [client A] qubes-gpg-client --trusted-key 4235EAD2B9603E826202F6EC69352036C6DF41CB -k >/dev/null; echo $?
gpg: key 69352036C6DF41CB marked as ultimately trusted
...
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
```

It survives `gpg --update-trustdb` and `gpg --check-trustdb` in the backend, and the key is missing from `gpg --export-ownertrust`. It goes away only when the owner resets that key's ownertrust, for example `echo <fpr>:2: | gpg --import-ownertrust`.

### Additional information

I ran these steps between real qubes on Qubes OS 4.3.2 (real hardware). Logs and scripts, including the same run on a build of main: [proof README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d2d04ed392a8d3df8d9d85b4969076a5cfca147/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/README.md)

sops gets `--trusted-key` through `qubes-gpg-client-wrapper`, which is why the option was allowed (d1b3dff, #5595). As a side effect, every sops run through the wrapper also leaves its recipients ultimately trusted in the backend.

A tested patch is here: [0001-Disallow-trusted-key.patch](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/4d2d04ed392a8d3df8d9d85b4969076a5cfca147/proofs/QubesOS__qubes-app-linux-split-gpg__trusted-key/patch/0001-Disallow-trusted-key.patch). It removes `--trusted-key` from the allowed options, and the wrapper sends `--always-trust` in its place. With it, the request above is refused even from an unpatched client, and sops 3.13.3 still encrypts and decrypts through the wrapper without leaving trust behind. I can open it as a PR if you want this approach.

<details><summary>Before: qubes-gpg-split 2.0.87 as shipped (reproduction, clean-up attempts, normal use)</summary>

(The output of my own trust self-check script is left out here; it is in the raw log.)

````text

### PHASE shipped-2.0.87: versions
Sat Dec 12 09:03:20 AM UTC 2026
e2e-k1a-vault: qubes-gpg-split-2.0.87-1.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 02e4d7632f20106e c6fb055e4b9fb4c4 
e2e-k1a-gpga: qubes-gpg-split-2.0.87-1.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 02e4d7632f20106e c6fb055e4b9fb4c4 
e2e-k1a-gpgb: qubes-gpg-split-2.0.87-1.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 02e4d7632f20106e c6fb055e4b9fb4c4 

### 1. fresh backend keyring (own key + third party's public key, no trust set)
gpg: Total number processed: 1
gpg:               imported: 1
pub:u:u:
uid:u::Vault Owner <vault@e2e.test>
pub:-:-:
uid:-::Third Party <third@e2e.test>
own key: 32624BE76595FCBAF1D99A0D1294A75BEE9CC384   third party key: 4235EAD2B9603E826202F6EC69352036C6DF41CB

### 2. client B verifies the third party's signature
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
(exit 0)

### 3. client A sends --trusted-key with a key listing
$ [client A] qubes-gpg-client --trusted-key 4235EAD2B9603E826202F6EC69352036C6DF41CB -k >/dev/null; echo $?
gpg: key 69352036C6DF41CB marked as ultimately trusted
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u
exit 0

### 4. client B verifies the same signature again
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
(exit 0)
$ [vault] gpg --with-colons --list-keys 4235EAD2B9603E826202F6EC69352036C6DF41CB | grep ^pub   (field 2 = validity, field 9 = ownertrust)
pub:u:255:22:69352036C6DF41CB:1797066199:::u:::scESC:::::ed25519:::0:
$ [vault] gpg --export-ownertrust | grep -v '^#'
32624BE76595FCBAF1D99A0D1294A75BEE9CC384:6:

### 6. clean-up attempts in the backend
$ gpg --batch --update-trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
(exit 0)
$ gpg --batch --check-trustdb
gpg: no need for a trustdb check
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
(exit 0)
$ <selfcheck> | sed "s/$/:2:/" | gpg --batch --import-ownertrust
gpg: changing ownertrust from 6 to 2
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
(exit 0)

### 7. regression: normal use through split-gpg (fresh backend keyring)
--- sign in A, verify in A
sign exit 0
[GNUPG:] GOODSIG 5972C54B0C89DE95 Vault Owner <vault@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
--- encrypt to own key, decrypt
encrypt exit 0
secret text
decrypt exit 0
--- git commit -S / verify-commit through qubes-gpg-client-wrapper
commit -S exit 0
gpg: Good signature from "Vault Owner <vault@e2e.test>" [ultimate]
verify-commit exit 0
--- sops 3.13.3 through the wrapper, recipients: own key + third party key (not trusted)
sops encrypt exit 0
2
password: <redacted>
sops decrypt exit 0

### 8. after the sops run: did the backend keep trust in the third party key?
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
(exit 0)

### 9. sops calling qubes-gpg-client directly (not the wrapper)
sops encrypt exit 1
Could not generate data key: [failed to encrypt new data key with master key "588EFF1957A60C6BBA45AA2B5972C54B0C89DE95": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '588EFF1957A60C6BBA45AA2B5972C54B0C89DE95' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes' failed to encrypt new data key with master key "4235EAD2B9603E826202F6EC69352036C6DF41CB": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '4235EAD2B9603E826202F6EC69352036C6DF41CB' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes']
````

</details>
<details><summary>With the patch (reproduction and normal use)</summary>

(The output of my own trust self-check script is left out here; it is in the raw log.)

````text

### PHASE patched-2.0.89: versions
Sat Dec 12 09:05:28 AM UTC 2026
e2e-k1a-vault: qubes-gpg-split-2.0.89-1.e2epatched.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 54c3b301675d4a8f b0d5efe09755f15a 
e2e-k1a-gpga: qubes-gpg-split-2.0.89-1.e2epatched.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 54c3b301675d4a8f b0d5efe09755f15a 
e2e-k1a-gpgb: qubes-gpg-split-2.0.89-1.e2epatched.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 54c3b301675d4a8f b0d5efe09755f15a 

### 1. fresh backend keyring (own key + third party's public key, no trust set)
gpg: Total number processed: 1
gpg:               imported: 1
pub:-:-:
uid:-::Third Party <third@e2e.test>
pub:u:u:
uid:u::Vault Owner <vault@e2e.test>
own key: F053C257E13CE0B6A520F0320E6FFA10670863C5   third party key: 4235EAD2B9603E826202F6EC69352036C6DF41CB

### 2. client B verifies the third party's signature
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
(exit 0)

### 3. client A sends --trusted-key with a key listing
$ [client A] qubes-gpg-client --trusted-key 4235EAD2B9603E826202F6EC69352036C6DF41CB -k >/dev/null; echo $?
Forbidden option: --trusted-key
exit 1

### 4. client B verifies the same signature again
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
(exit 0)
$ [vault] gpg --with-colons --list-keys 4235EAD2B9603E826202F6EC69352036C6DF41CB | grep ^pub   (field 2 = validity, field 9 = ownertrust)
pub:-:255:22:69352036C6DF41CB:1797066199:::-:::scESC:::::ed25519:::0:
$ [vault] gpg --export-ownertrust | grep -v '^#'
F053C257E13CE0B6A520F0320E6FFA10670863C5:6:

### 7. regression: normal use through split-gpg (fresh backend keyring)
--- sign in A, verify in A
sign exit 0
[GNUPG:] GOODSIG CF709527746A6840 Vault Owner <vault@e2e.test>
[GNUPG:] TRUST_ULTIMATE 0 pgp
--- encrypt to own key, decrypt
encrypt exit 0
secret text
decrypt exit 0
--- git commit -S / verify-commit through qubes-gpg-client-wrapper
commit -S exit 0
gpg: Good signature from "Vault Owner <vault@e2e.test>" [ultimate]
verify-commit exit 0
--- sops 3.13.3 through the wrapper, recipients: own key + third party key (not trusted)
sops encrypt exit 0
2
password: <redacted>
sops decrypt exit 0

### 8. after the sops run: did the backend keep trust in the third party key?
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
(exit 0)

### 9. sops calling qubes-gpg-client directly (not the wrapper)
sops encrypt exit 1
Could not generate data key: [failed to encrypt new data key with master key "21B1013CCD413CC8ABCFE2C8CF709527746A6840": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '21B1013CCD413CC8ABCFE2C8CF709527746A6840' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes' failed to encrypt new data key with master key "4235EAD2B9603E826202F6EC69352036C6DF41CB": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '4235EAD2B9603E826202F6EC69352036C6DF41CB' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes']
````

</details>
<details><summary>With the patch in the backend, client A using an unpatched client binary</summary>

(The output of my own trust self-check script is left out here; it is in the raw log.)

````text

### PHASE patched backend, client A uses an unpatched client binary
qubes-gpg-split-2.0.89-1.e2epatched.fc44.x86_64
41c8db33a345c746
25f4ba1664871b6f
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
(exit 0)
$ [client A] qubes-gpg-client-unpatched --trusted-key 4235EAD2B9603E826202F6EC69352036C6DF41CB -k >/dev/null; echo $?
EOF
Forbidden option: --trusted-key
exit 1
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
(exit 0)
````

</details>

Written with AI assistance.
