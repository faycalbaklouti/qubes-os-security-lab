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

### Traces

Between real qubes on Qubes OS 4.3.2 (real hardware). Scripts: `setup-once.sh`, `lib.sh`, `phase.sh`, `bypass.sh`. Raw logs: <PROOF_URL>

<details><summary>Before: qubes-gpg-split 2.0.87 as shipped in the fedora-44 template (reproduction, clean-up attempts, regression)</summary>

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

### 5. self-checks in the backend
published check (tracker WORKAROUNDS.md section 11):
(end of output)
corrected check (selfcheck.sh):
4235EAD2B9603E826202F6EC69352036C6DF41CB
(end of output)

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
corrected check after clean-up:
(end of output)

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
corrected check:
4235EAD2B9603E826202F6EC69352036C6DF41CB
(end of output)

### 9. sops calling qubes-gpg-client directly (not the wrapper)
sops encrypt exit 1
Could not generate data key: [failed to encrypt new data key with master key "588EFF1957A60C6BBA45AA2B5972C54B0C89DE95": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '588EFF1957A60C6BBA45AA2B5972C54B0C89DE95' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes' failed to encrypt new data key with master key "4235EAD2B9603E826202F6EC69352036C6DF41CB": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '4235EAD2B9603E826202F6EC69352036C6DF41CB' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes']
````
</details>
<details><summary>Before: build of main 7cf7339 (2.0.89)</summary>

````text

### PHASE main-2.0.89: versions
Sat Dec 12 09:04:25 AM UTC 2026
e2e-k1a-vault: qubes-gpg-split-2.0.89-1.e2estock.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 21e7ca2b4ecda36e c6fb055e4b9fb4c4 
e2e-k1a-gpga: qubes-gpg-split-2.0.89-1.e2estock.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 21e7ca2b4ecda36e c6fb055e4b9fb4c4 
e2e-k1a-gpgb: qubes-gpg-split-2.0.89-1.e2estock.fc44.x86_64 gnupg2-2.4.9-16.fc44.x86_64 21e7ca2b4ecda36e c6fb055e4b9fb4c4 

### 1. fresh backend keyring (own key + third party's public key, no trust set)
gpg: Total number processed: 1
gpg:               imported: 1
pub:-:-:
uid:-::Third Party <third@e2e.test>
pub:u:u:
uid:u::Vault Owner <vault@e2e.test>
own key: 8A69F00C1EE4A1328B1F4E3692974F199728A98F   third party key: 4235EAD2B9603E826202F6EC69352036C6DF41CB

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
8A69F00C1EE4A1328B1F4E3692974F199728A98F:6:

### 5. self-checks in the backend
published check (tracker WORKAROUNDS.md section 11):
(end of output)
corrected check (selfcheck.sh):
4235EAD2B9603E826202F6EC69352036C6DF41CB
(end of output)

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
exit 0
gpg: changing ownertrust from 6 to 2
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'
[GNUPG:] GOODSIG 69352036C6DF41CB Third Party <third@e2e.test>
[GNUPG:] TRUST_UNDEFINED 0 pgp
(exit 0)
corrected check after clean-up:
(end of output)

### 7. regression: normal use through split-gpg (fresh backend keyring)
--- sign in A, verify in A
sign exit 0
[GNUPG:] GOODSIG 56860526E067BB4F Vault Owner <vault@e2e.test>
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
corrected check:
4235EAD2B9603E826202F6EC69352036C6DF41CB
(end of output)

### 9. sops calling qubes-gpg-client directly (not the wrapper)
sops encrypt exit 1
Could not generate data key: [failed to encrypt new data key with master key "1CE960970DDB45898047697B56860526E067BB4F": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '1CE960970DDB45898047697B56860526E067BB4F' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes' failed to encrypt new data key with master key "4235EAD2B9603E826202F6EC69352036C6DF41CB": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '4235EAD2B9603E826202F6EC69352036C6DF41CB' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes']
````
</details>
<details><summary>After: build of the patch (reproduction and regression)</summary>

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

### 5. self-checks in the backend
published check (tracker WORKAROUNDS.md section 11):
(end of output)
corrected check (selfcheck.sh):
(end of output)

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
corrected check:
(end of output)

### 9. sops calling qubes-gpg-client directly (not the wrapper)
sops encrypt exit 1
Could not generate data key: [failed to encrypt new data key with master key "21B1013CCD413CC8ABCFE2C8CF709527746A6840": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '21B1013CCD413CC8ABCFE2C8CF709527746A6840' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes' failed to encrypt new data key with master key "4235EAD2B9603E826202F6EC69352036C6DF41CB": could not encrypt data key with PGP key: github.com/ProtonMail/go-crypto/openpgp error: key with fingerprint '4235EAD2B9603E826202F6EC69352036C6DF41CB' is not available in keyring; GnuPG binary error: failed to encrypt sops data key with pgp: qubes-gpg-client: unrecognized option '--yes']
````
</details>
<details><summary>After: patched backend, client A uses an unpatched client binary</summary>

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
corrected check:
(end of output)
````
</details>
<details><summary>Scripts (lib.sh, phase.sh, bypass.sh, selfcheck.sh)</summary>

````bash
==> setup-once.sh <==
#!/bin/bash
# One-time setup in dom0 for the split-gpg end-to-end test (throwaway qubes).
set -eu
D=/root/e2e/K1a; V=e2e-k1a-vault; A=e2e-k1a-gpga; B=e2e-k1a-gpgb
cat > /etc/qubes/policy.d/29-e2e-k1a.policy <<P
# K1a end-to-end tests (throwaway qubes); removed after the test
qubes.Gpg * $A @default allow target=$V
qubes.Gpg * $B @default allow target=$V
qubes.Gpg * $A $V allow
qubes.Gpg * $B $V allow
P
for q in $V $A $B; do qvm-start -q --skip-if-running $q; done
for q in $A $B; do qvm-run -q -u root -p $q "echo $V > /rw/config/gpg-split-domain"; done
# third party key lives only in client B's own local keyring (~/tp); it signs a message
qvm-run -q -p $B 'bash -s' <<'S'
set -e
rm -rf ~/tp; mkdir -m 700 ~/tp
gpg --homedir ~/tp --batch --passphrase '' --quick-gen-key 'Third Party <third@e2e.test>' default default never 2>/dev/null
echo "release v1.0 is good" | gpg --homedir ~/tp --batch --clearsign > ~/signed-by-third-party.asc
gpg --homedir ~/tp --armor --export third@e2e.test > ~/third-party.pub
gpg --homedir ~/tp --with-colons --list-keys third@e2e.test | awk -F: '$1=="fpr"{print $10; exit}' > ~/third-party.fpr
cat ~/third-party.fpr
S
qvm-run -q -u root -p $A 'cat > /usr/local/bin/sops && chmod 755 /usr/local/bin/sops' < $D/sops
qvm-run -q -p $A 'sops --version 2>&1 | head -1'

==> lib.sh <==
# sourced by the phase scripts (dom0)
D=/root/e2e/K1a; V=e2e-k1a-vault; A=e2e-k1a-gpga; B=e2e-k1a-gpgb; T=e2e-k1a-tpl
say() { echo; echo "### $*"; }
TP=$(qvm-run -q -p $B 'cat ~/third-party.fpr')
vault_reset() { # fresh backend keyring: own key + third party public key, no trust set
  qvm-run -q -p $B 'cat ~/third-party.pub' > $D/sg/third-party.pub
  qvm-run -q -p $V 'gpgconf --kill all; rm -rf ~/.gnupg; gpg --batch --passphrase "" --quick-gen-key "Vault Owner <vault@e2e.test>" default default never 2>/dev/null; gpg --batch --import 2>&1 | grep -v "^gpg: key .*: public key"' < $D/sg/third-party.pub
  qvm-run -q -p $V 'gpg --batch --with-colons -k 2>/dev/null | grep -E "^(pub|uid)" | cut -d: -f1,2,9,10'
}
autoaccept() { qvm-run -q -u root -p $V "mkdir -p /run/qubes-gpg-split; for c in $A $B; do touch -d '+1 day' /run/qubes-gpg-split/stat.\$c; done; chown -R user: /run/qubes-gpg-split"; }
verify_b() { # client B verifies the third party's signature through split-gpg
  echo "\$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E 'GOODSIG|TRUST_'"
  qvm-run -q -p $B 'qubes-gpg-client --status-fd 1 --verify < ~/signed-by-third-party.asc 2>/dev/null | grep -E "GOODSIG|TRUST_"; echo "(exit ${PIPESTATUS[0]})"'
}
vault_trust() { # backend's own view of the third party key
  echo "\$ [vault] gpg --with-colons --list-keys $TP | grep ^pub   (field 2 = validity, field 9 = ownertrust)"
  qvm-run -q -p $V "gpg --batch --with-colons --list-keys $TP 2>/dev/null | grep ^pub"
  echo "\$ [vault] gpg --export-ownertrust | grep -v '^#'"
  qvm-run -q -p $V "gpg --batch --export-ownertrust 2>/dev/null | grep -v '^#'"
}

==> phase.sh <==
#!/bin/bash
# K1a split-gpg end-to-end phase. Usage: bash phase.sh <label>
# Runs in dom0; drives throwaway qubes: backend e2e-k1a-vault, clients e2e-k1a-gpga / e2e-k1a-gpgb.
set -u
cd /root/e2e/K1a/sg; . ./lib.sh
LABEL=$1
say "PHASE $LABEL: versions"
date -u
for q in $V $A $B; do echo "$q: $(qvm-run -q -p $q 'rpm -q qubes-gpg-split gnupg2 | tr "\n" " "; sha256sum /usr/lib/qubes-gpg-split/gpg-server /usr/bin/qubes-gpg-client-wrapper | cut -c1-16 | tr "\n" " "')"; done

say "1. fresh backend keyring (own key + third party's public key, no trust set)"
vault_reset; autoaccept
OWN=$(qvm-run -q -p $V 'gpg --with-colons -k vault@e2e.test | awk -F: "\$1==\"fpr\"{print \$10; exit}"')
echo "own key: $OWN   third party key: $TP"
say "2. client B verifies the third party's signature"
verify_b
say "3. client A sends --trusted-key with a key listing"
echo "\$ [client A] qubes-gpg-client --trusted-key $TP -k >/dev/null; echo \$?"
qvm-run -q -p $A "qubes-gpg-client --trusted-key $TP -k >/dev/null; echo \"exit \$?\""
say "4. client B verifies the same signature again"
verify_b
vault_trust
say "5. self-checks in the backend"
echo "published check (tracker WORKAROUNDS.md section 11):"; qvm-run -q -p $V 'bash -s' < oldcheck.sh; echo "(end of output)"
echo "corrected check (selfcheck.sh):"; qvm-run -q -p $V 'bash -s' < selfcheck.sh; echo "(end of output)"
if [ -n "$(qvm-run -q -p $V 'bash -s' < selfcheck.sh)" ]; then
  say "6. clean-up attempts in the backend"
  echo '$ gpg --batch --update-trustdb'; qvm-run -q -p $V 'gpg --batch --update-trustdb 2>&1; echo "exit $?"'; verify_b
  echo '$ gpg --batch --check-trustdb'; qvm-run -q -p $V 'gpg --batch --check-trustdb 2>&1; echo "exit $?"'; verify_b
  echo '$ <selfcheck> | sed "s/$/:2:/" | gpg --batch --import-ownertrust'
  qvm-run -q -p $V 'bash -s' <<'S'
bash /dev/stdin <<'C' | sed 's/$/:2:/' | gpg --batch --import-ownertrust; echo "exit $?"
# Am I affected? Run as the backend's user in the Split GPG backend qube.
# Prints the fingerprint of every key that GnuPG treats as ultimately
# trusted although the owner never set that trust (no ":6:" entry in
# --export-ownertrust). No output means nothing was planted.
comm -23 \
  <(gpg --batch --with-colons --list-keys 2>/dev/null |
      awk -F: '$1=="pub"{u=($9=="u")} $1=="fpr"&&u{print $10; u=0}' | sort) \
  <(gpg --batch --export-ownertrust 2>/dev/null | awk -F: '$2==6{print $1}' | sort)
C
S
  verify_b
  echo "corrected check after clean-up:"; qvm-run -q -p $V 'bash -s' < selfcheck.sh; echo "(end of output)"
fi

say "7. regression: normal use through split-gpg (fresh backend keyring)"
vault_reset >/dev/null 2>&1; autoaccept
OWN=$(qvm-run -q -p $V 'gpg --with-colons -k vault@e2e.test | awk -F: "\$1==\"fpr\"{print \$10; exit}"')
qvm-run -q -p $A "bash -s" <<S
set -u
cd ~; rm -rf k1a; mkdir k1a; cd k1a
echo "--- sign in A, verify in A"
echo hello | qubes-gpg-client --clearsign -u $OWN > msg.asc; echo "sign exit \$?"
qubes-gpg-client --status-fd 1 --verify < msg.asc 2>/dev/null | grep -E 'GOODSIG|TRUST_'
echo "--- encrypt to own key, decrypt"
echo "secret text" | qubes-gpg-client --armor -e -r $OWN > c.asc; echo "encrypt exit \$?"
qubes-gpg-client -d < c.asc 2>/dev/null; echo "decrypt exit \$?"
echo "--- git commit -S / verify-commit through qubes-gpg-client-wrapper"
git init -q r && cd r && git config user.name t && git config user.email vault@e2e.test
git config gpg.program qubes-gpg-client-wrapper; git config user.signingkey $OWN
echo a > a && git add a && git commit -q -S -m signed && echo "commit -S exit 0"
git verify-commit HEAD 2>&1 | grep -E 'Good signature|BAD|error' ; echo "verify-commit exit \${PIPESTATUS[0]}"
cd ..
echo "--- sops \$(sops --version 2>/dev/null | head -1 | cut -d" " -f2) through the wrapper, recipients: own key + third party key (not trusted)"
printf 'password: <redacted>' > s.yaml
SOPS_GPG_EXEC=qubes-gpg-client-wrapper sops encrypt --pgp $OWN,$TP s.yaml > s.enc.yaml 2> sops.err; echo "sops encrypt exit \$?"; tail -2 sops.err
grep -c 'BEGIN PGP MESSAGE' s.enc.yaml
SOPS_GPG_EXEC=qubes-gpg-client-wrapper sops decrypt s.enc.yaml 2>&1; echo "sops decrypt exit \$?"
S
say "8. after the sops run: did the backend keep trust in the third party key?"
verify_b
echo "corrected check:"; qvm-run -q -p $V 'bash -s' < selfcheck.sh; echo "(end of output)"
say "9. sops calling qubes-gpg-client directly (not the wrapper)"
qvm-run -q -p $A "cd ~/k1a; SOPS_GPG_EXEC=qubes-gpg-client sops encrypt --pgp $OWN,$TP s.yaml > s2.enc.yaml 2> sops2.err; echo \"sops encrypt exit \$?\"; grep -m2 -i -E 'forbidden|error' sops2.err"

==> bypass.sh <==
#!/bin/bash
# Patched backend: a compromised client does not have to use the patched
# qubes-gpg-client. Client A runs the unpatched 2.0.89 client binary (taken
# from the main build) so only the backend's check stands in the way.
set -u
cd /root/e2e/K1a/sg; . ./lib.sh
say "PHASE patched backend, client A uses an unpatched client binary"
qvm-run -q -p $V 'rpm -q qubes-gpg-split'
vault_reset >/dev/null 2>&1; autoaccept
qvm-run -q -u root -p $A 'cd /tmp && rm -rf stockrpm && mkdir stockrpm && cd stockrpm && rpm2cpio /root/k1a/out44/qubes-gpg-split-2.0.89-1.e2estock.fc44.x86_64.rpm | cpio -idm 2>/dev/null && install -m755 usr/bin/qubes-gpg-client /usr/local/bin/qubes-gpg-client-unpatched && sha256sum /usr/bin/qubes-gpg-client /usr/local/bin/qubes-gpg-client-unpatched | cut -c1-16'
verify_b
echo "\$ [client A] qubes-gpg-client-unpatched --trusted-key $TP -k >/dev/null; echo \$?"
qvm-run -q -p $A "qubes-gpg-client-unpatched --trusted-key $TP -k >/dev/null; echo \"exit \$?\""
verify_b
echo "corrected check:"; qvm-run -q -p $V 'bash -s' < selfcheck.sh; echo "(end of output)"
qvm-run -q -u root -p $A 'rm -f /usr/local/bin/qubes-gpg-client-unpatched'

==> selfcheck.sh <==
# Am I affected? Run as the backend's user in the Split GPG backend qube.
# Prints the fingerprint of every key that GnuPG treats as ultimately
# trusted although the owner never set that trust (no ":6:" entry in
# --export-ownertrust). No output means nothing was planted.
comm -23 \
  <(gpg --batch --with-colons --list-keys 2>/dev/null |
      awk -F: '$1=="pub"{u=($9=="u")} $1=="fpr"&&u{print $10; u=0}' | sort) \
  <(gpg --batch --export-ownertrust 2>/dev/null | awk -F: '$2==6{print $1}' | sort)
````
</details>
<details><summary>Supporting: src/test_trust_options.py on main and with the patch (GnuPG 2.4.5 Fedora 41, 2.4.7 Debian 13)</summary>

````text
=== base (upstream 7cf7339 code + new test)
gpg (GnuPG) 2.4.5
    ...<5 lines>...
         "later request without --trusted-key": "refused"},
         ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        err + later_err)
        ^^^^^^^^^^^^^^^^
AssertionError: {'exi[21 chars]ted': True, 'later request without --trusted-key': 'encrypted'} != {'exi[21 chars]ted': True, 'later request without --trusted-key': 'refused'}
  {'encrypted': True,
   'exit status': 0,
-  'later request without --trusted-key': 'encrypted'}
?                                           ^^^^^^

+  'later request without --trusted-key': 'refused'}
?                                          + ^^^
 : /src/src/../gpg-client-wrapper: line 335: /etc/profile.d/qubes-gpg.sh: No such file or directory
gpg: key DBA9BCE65FC59747 marked as ultimately trusted
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u


----------------------------------------------------------------------
Ran 5 tests in 0.614s

FAILED (failures=4)
make: *** [Makefile:19: check] Error 1
=== work (patched)
gpg (GnuPG) 2.4.5
test_000_verify (__main__.TC_TrustOptions.test_000_verify)
the third-party signature is good, but its key is not trusted ... ok
test_010_trusted_key (__main__.TC_TrustOptions.test_010_trusted_key)
--trusted-key would stay ultimately trusted in trustdb.gpg ... ok
test_011_trusted_key_with_equals (__main__.TC_TrustOptions.test_011_trusted_key_with_equals)
--trusted-key=KEY would stay ultimately trusted in trustdb.gpg ... ok
test_012_trusted_key_via_client (__main__.TC_TrustOptions.test_012_trusted_key_via_client)
gpg-client rejects --trusted-key before contacting the backend ... ok
test_013_sops_through_wrapper (__main__.TC_TrustOptions.test_013_sops_through_wrapper)
sops still encrypts through gpg-client-wrapper, storing no trust ... ok

----------------------------------------------------------------------
Ran 5 tests in 0.475s

OK

=== base
gpg (GnuPG) 2.4.7
FAIL: test_010_trusted_key (__main__.TC_TrustOptions.test_010_trusted_key)
-  'later request': 'TRUST_ULTIMATE',
+  'later request': 'TRUST_UNDEFINED',
FAIL: test_011_trusted_key_with_equals (__main__.TC_TrustOptions.test_011_trusted_key_with_equals)
-  'later request': 'TRUST_ULTIMATE',
+  'later request': 'TRUST_UNDEFINED',
FAIL: test_012_trusted_key_via_client (__main__.TC_TrustOptions.test_012_trusted_key_via_client)
   'later request': 'TRUST_UNDEFINED',
FAIL: test_013_sops_through_wrapper (__main__.TC_TrustOptions.test_013_sops_through_wrapper)
Ran 5 tests in 0.483s
FAILED (failures=4)
=== work
gpg (GnuPG) 2.4.7
Ran 5 tests in 0.576s
OK

Ran 5 tests in 1.095s

OK
````
</details>

Written with AI assistance.
