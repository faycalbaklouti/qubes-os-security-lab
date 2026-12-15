Title: [low priority] PassRead: return the exit status of pass, not of cat

When `pass` can't decrypt an entry (no secret key, smartcard not inserted, pinentry cancelled), `qvm-pass show ENTRY` prints the gpg error but exits 0 with empty output. Scripts that check the exit status then carry on with an empty password.

In `ruddo.PassRead`, the `get` branch stores the status of `pass` in `ret`, copies stderr with `cat`, and then runs `exit $?`, which is the status of `cat`. This changes it to `exit $ret`. The "not in the password store" case still exits 8.

Tested on Qubes OS 4.3.2 (bare metal, Xen 4.19.6) with two Fedora 44 qubes: a vault with `qubes-pass-service` and a client with `qubes-pass`, both built with `make rpm` from master (`528bff5`) and from this branch, talking through real qrexec. The vault has an entry encrypted to a key whose secret key was deleted (both runs side by side; full output below):

```
$ qvm-pass -d vault show broken/entry; echo "exit=$?"
gpg: public key decryption failed: No secret key
gpg: decryption failed: No secret key
exit=0        <- master
exit=2        <- this PR
```

| `qvm-pass -d vault ...` from the client | master | this PR |
|---|---|---|
| `show broken/entry` (vault can't decrypt) | gpg error, empty, exit 0 | gpg error, empty, exit 2 |
| `show good` | prints it, exit 0 | prints it, exit 0 |
| `show nosuch` | exit 8 | exit 8 |
| list, `insert` then `show` of a new entry | works | works |

Only the Fedora packages were tested, not a Debian install.

<details><summary>Before (master 528bff5): client commands and output</summary>

```
# Sat Dec 12 08:52:08 AM UTC 2026
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-4.3.15-1.fc41.x86_64
xen-4.19.6-7.fc41.x86_64
+ [e2e-k1b-passv] rpm -Uvh --replacepkgs /tmp/s.rpm >/dev/null 2>&1; rpm -q qubes-pass-service; sha256sum /tmp/s.rpm /etc/qubes-rpc/ruddo.PassRead; grep -n "^  exit" /etc/qubes-rpc/ruddo.PassRead
qubes-pass-service-0.1.0-1.fc44.noarch
52694a4be9364526d76ebe64c67f3884c2ebdb4f2e5a8b557967676a2b87dac2  /tmp/s.rpm
f96307dc4695590e241e9a3377c7211cb7ecfe64a7a0371673491cd8ae3d733e  /etc/qubes-rpc/ruddo.PassRead
36:  exit $?
+ [e2e-k1b-passc] rpm -Uvh --replacepkgs /tmp/c.rpm >/dev/null 2>&1; rpm -q qubes-pass; sha256sum /tmp/c.rpm
qubes-pass-0.1.0-1.fc44.noarch
36b50fd9497aba441f190a28d098573555ab12b1b64950640fe8c66ad8553ade  /tmp/c.rpm
=== [stock] decrypt failure: entry encrypted to a key the vault does not have
+ [e2e-k1b-passc] qvm-pass -d e2e-k1b-passv show broken/entry; echo "exit=$?"
gpg: public key decryption failed: No secret key
gpg: decryption failed: No secret key
exit=0
=== [stock] regression: good entry
+ [e2e-k1b-passc] qvm-pass -d e2e-k1b-passv show good; echo "exit=$?"
s3cret-good
exit=0
=== [stock] regression: missing entry
+ [e2e-k1b-passc] qvm-pass -d e2e-k1b-passv show nosuch; echo "exit=$?"
Error: nosuch is not in the password store.
exit=8
=== [stock] regression: list
+ [e2e-k1b-passc] qvm-pass -d e2e-k1b-passv; echo "exit=$?"
Password Store
├── broken
│   └── entry
└── good
exit=0
=== [stock] regression: insert a new entry and read it back
+ [e2e-k1b-passc] printf 'new-stock\nnew-stock\n' | qvm-pass -d e2e-k1b-passv insert ins-stock; echo "insert exit=$?"; qvm-pass -d e2e-k1b-passv show ins-stock; echo "get exit=$?"


insert exit=0
new-stock
get exit=0
```

</details>

<details><summary>After (this PR): client commands and output, including the regression checks</summary>

```
# Sat Dec 12 08:52:11 AM UTC 2026
+ [e2e-k1b-passv] rpm -Uvh --replacepkgs /tmp/s.rpm >/dev/null 2>&1; rpm -q qubes-pass-service; sha256sum /tmp/s.rpm /etc/qubes-rpc/ruddo.PassRead; grep -n "^  exit" /etc/qubes-rpc/ruddo.PassRead
qubes-pass-service-0.1.0-1.fc44.noarch
dbc5a48d9ec415e6426ed3367df3e6014f604bfc5a863a88747d6f007e11b944  /tmp/s.rpm
d00939728f6bd0f6b91a310fc2e354c8a2f8df9a65425e8ecb0c54f83b8bbe3b  /etc/qubes-rpc/ruddo.PassRead
36:  exit $ret
+ [e2e-k1b-passc] rpm -Uvh --replacepkgs /tmp/c.rpm >/dev/null 2>&1; rpm -q qubes-pass; sha256sum /tmp/c.rpm
qubes-pass-0.1.0-1.fc44.noarch
6d7a8f800786c7c6a2d8b2f9e22e22883c9a9885da6f539fe3b3a0d46f7188bb  /tmp/c.rpm
=== [patched] decrypt failure: entry encrypted to a key the vault does not have
+ [e2e-k1b-passc] qvm-pass -d e2e-k1b-passv show broken/entry; echo "exit=$?"
gpg: public key decryption failed: No secret key
gpg: decryption failed: No secret key
exit=2
=== [patched] regression: good entry
+ [e2e-k1b-passc] qvm-pass -d e2e-k1b-passv show good; echo "exit=$?"
s3cret-good
exit=0
=== [patched] regression: missing entry
+ [e2e-k1b-passc] qvm-pass -d e2e-k1b-passv show nosuch; echo "exit=$?"
Error: nosuch is not in the password store.
exit=8
=== [patched] regression: list
+ [e2e-k1b-passc] qvm-pass -d e2e-k1b-passv; echo "exit=$?"
Password Store
├── broken
│   └── entry
├── good
└── ins-stock
exit=0
=== [patched] regression: insert a new entry and read it back
+ [e2e-k1b-passc] printf 'new-patched\nnew-patched\n' | qvm-pass -d e2e-k1b-passv insert ins-patched; echo "insert exit=$?"; qvm-pass -d e2e-k1b-passv show ins-patched; echo "get exit=$?"


insert exit=0
new-patched
get exit=0
```

</details>

<details><summary>Vault setup (gpg keys, pass store, deleted secret key)</summary>

```
+ [e2e-k1b-passv] cd /tmp/deps && dnf -q -y --disablerepo="*" install ./pass-*.rpm ./tree-*.rpm ./qrencode-*.rpm ./git-core-*.rpm 2>&1 | tail -3; rpm -q pass gnupg2
[5/7] Installing tree-0:2.2.1-4.fc44.x8 100% |   7.9 MiB/s | 121.4 KiB |  00m00s
[6/7] Installing pass-0:1.7.4-19.fc44.n 100% |  66.0 KiB/s | 134.1 KiB |  00m02s
Warning: skipped OpenPGP checks for 4 packages from repository: @commandline
pass-1.7.4-19.fc44.noarch
gnupg2-2.4.9-16.fc44.x86_64
+ [e2e-k1b-passv] gpg -q --batch --passphrase "" --quick-gen-key "vault <vault@e2e>" default default never 2>&1;
          gpg -q --batch --passphrase "" --quick-gen-key "gone <gone@e2e>" default default never 2>&1;
          V=$(gpg --with-colons -K vault@e2e | awk -F: "/^fpr/{print \$10; exit}");
          G=$(gpg --with-colons -K gone@e2e | awk -F: "/^fpr/{print \$10; exit}");
          pass init "$V" && pass init -p broken "$G" &&
          echo "s3cret-good" | pass insert -e good &&
          echo "s3cret-broken" | pass insert -e broken/entry &&
          gpg --batch --yes --delete-secret-keys "$G" && echo "secret key of gone@e2e deleted: $G";
          gpg -K --with-colons | grep -c ^sec; find ~/.password-store -name "*.gpg"
gpg: checking the trustdb
gpg: marginals needed: 3  completes needed: 1  trust model: pgp
gpg: depth: 0  valid:   2  signed:   0  trust: 0-, 0q, 0n, 0m, 0f, 2u
mkdir: created directory '/home/user/.password-store/'
Password store initialized for 46DC3F72DCAEF09A3D351820D0FFDB61D90027DE
mkdir: created directory '/home/user/.password-store/broken'
Password store initialized for 5097423B108484203C1381B3BA8AC574BF7D0CE1 (broken)
secret key of gone@e2e deleted: 5097423B108484203C1381B3BA8AC574BF7D0CE1
1
/home/user/.password-store/broken/entry.gpg
/home/user/.password-store/good.gpg
```

</details>

Commands, package hashes and full output: <PROOF_URL>

Written with AI assistance.
