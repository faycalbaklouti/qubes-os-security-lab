A compromised Split GPG client qube can make the backend ultimately trust any key in its keyring for all other qubes that use the backend. The client controls the gpg options it sends. `--trusted-key <key>` suffices. GnuPG records ultimate trust in that key in the backend's trust database, where it persists after the request. I reproduced this on Qubes OS 4.3.2: one key listing with `--trusted-key` from client A changed client B's result for a signature made with that key from TRUST_UNDEFINED to TRUST_ULTIMATE. This requires a user-added qubes.Gpg policy allowing two or more qubes to share the backend and a key already in its keyring.

`--trusted-key` has been allowed since d1b3dff, for sops. With it removed from the allow-list, the backend refuses it with "Forbidden option: --trusted-key", also when an old client sends it. The client shares the table and refuses it too.

sops always passes `--trusted-key` when encrypting through gpg, so sops encryption through qubes-gpg-client-wrapper fails as soon as either side updates. Decryption still works, even for older files.

Keys marked ultimately trusted by earlier requests stay that way after the update until the user resets them in the backend as the issue describes. On main, every sops encryption through the wrapper leaves its recipients ultimately trusted in the backend, with no attacker involved.

Should the wrapper keep sops encryption working? The wrapper could substitute `--always-trust` for `--trusted-key` on encryption. But `--always-trust` skips validity checks for all recipients in that request, while `--trusted-key` names just one key. Or the wrapper could do this only if the named key is the sole recipient and refuse all other such requests. Neither is in this PR.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on bare-metal Qubes OS 4.3.2 with one backend and two clients. They were throwaway qubes without network, on clones of fedora-44-xfce (GnuPG 2.4.9). I built packages from main (7cf7339) and this branch with and without the fix. In each case client A sent `--trusted-key <key> -k`, and then client B checked a signature made with that key:

| | main | this branch | fix reverted |
|---|---|---|---|
| client A's request | accepted, "key ... marked as ultimately trusted" | "Forbidden option: --trusted-key" | accepted |
| client B's check afterwards | TRUST_ULTIMATE | TRUST_UNDEFINED | TRUST_ULTIMATE |

The updated backend also refused the request from main's client binary.

These wrapper checks gave the same results as on main: clearsign, detached signatures, encrypt and decrypt, encryption to a key the backend doesn't trust (refused, and accepted with `--always-trust`), and `git commit -S` with `git verify-commit`.

With sops 3.13.3, a file encrypted on main still decrypted after the update. Encryption failed with "Forbidden option: --trusted-key", whether I updated only the backend, only the clients, or both. The trust that main's sops run left behind stayed until the reset from the issue.

The new test_090_trusted_key fails on main and with the fix reverted. With the fix, all 15 TC_00_Direct tests pass. I ran the tests through a small adapter that keeps qubesd running.

I didn't test Debian, Arch or Whonix, the Thunderbird and Evolution tests, or openQA.

Proof page with all logs and scripts: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/858850d32339f47b2a0645498566420fd3256591/proofs/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key/README.md

</details>

<details><summary>Before: main's build in all three qubes</summary>

```
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_UNDEFINED 0 pgp
$ [client A] qubes-gpg-client --trusted-key 74494DEAD48530FFE545B1290C1DAB136F9D5A65 -k >/dev/null
gpg: key 0C1DAB136F9D5A65 marked as ultimately trusted
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u
exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_ULTIMATE 0 pgp
```

</details>

<details><summary>After: this branch in all three qubes (qubes-gpg-client-stock is main's client binary)</summary>

```
$ [client A] qubes-gpg-client --trusted-key 74494DEAD48530FFE545B1290C1DAB136F9D5A65 -k >/dev/null
Forbidden option: --trusted-key
exit 1
$ [client A] qubes-gpg-client-stock --trusted-key 74494DEAD48530FFE545B1290C1DAB136F9D5A65 -k >/dev/null
Forbidden option: --trusted-key
EOF
exit 1
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_UNDEFINED 0 pgp
```

</details>

<details><summary>sops across the update, one backend keyring (stock is main)</summary>

```
### 1. before the update: backend and clients on the stock build
$ [client B] SOPS_GPG_EXEC=~/bin/gpg-shim sops encrypt --pgp <backend key>,<third party key> plain.yaml > before.enc.yaml
sops encrypt exit 0
$ [client B] qubes-gpg-client --status-fd 1 --verify < signed-by-third-party.asc | grep -E "GOODSIG|TRUST_"
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_ULTIMATE 0 pgp
### 2. after the update: backend and clients on the fix build, same backend keyring
$ [client B] SOPS_GPG_EXEC=~/bin/gpg-shim sops decrypt before.enc.yaml
password: <redacted>
sops decrypt exit 0
$ [client B] SOPS_GPG_EXEC=~/bin/gpg-shim sops encrypt --pgp <backend key>,<third party key> plain.yaml > after.enc.yaml
sops encrypt exit 1
Forbidden option: --trusted-key
### 3. the trust that sops left on the stock build is still there
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_ULTIMATE 0 pgp
### 4. the reset from the issue, in the backend
$ [backend] echo 74494DEAD48530FFE545B1290C1DAB136F9D5A65:2: | gpg --import-ownertrust
gpg: changing ownertrust from 6 to 2
[GNUPG:] GOODSIG 0C1DAB136F9D5A65 Third Party <email>
[GNUPG:] TRUST_UNDEFINED 0 pgp
```

</details>

<details><summary>Integration tests</summary>

```
$ grep -H -E 'make the backend trust a key|AssertionError|^Ran |^OK$|^FAILED' integ-stock.log integ-fix.log integ-revert.log integ-full-fix.log
integ-stock.log:A client must not be able to make the backend trust a key ... FAIL
integ-stock.log:A client must not be able to make the backend trust a key
integ-stock.log:AssertionError: Tuples differ: ('u', 'u') != ('-', '-')
integ-stock.log:Ran 1 test in 30.522s
integ-stock.log:FAILED (failures=1)
integ-fix.log:A client must not be able to make the backend trust a key ... ok
integ-fix.log:Ran 1 test in 30.795s
integ-fix.log:OK
integ-revert.log:A client must not be able to make the backend trust a key ... FAIL
integ-revert.log:A client must not be able to make the backend trust a key
integ-revert.log:AssertionError: Tuples differ: ('u', 'u') != ('-', '-')
integ-revert.log:Ran 1 test in 30.704s
integ-revert.log:FAILED (failures=1)
integ-full-fix.log:A client must not be able to make the backend trust a key ... ok
integ-full-fix.log:Ran 15 tests in 563.609s
integ-full-fix.log:OK
```

</details>

Fixes QubesOS/qubes-issues#11398

Written with AI assistance: Claude Opus 5.5 wrote the fix, the test and this text and ran the tests, GPT 6.3 Astra reviewed them, and no person checked them by hand.
