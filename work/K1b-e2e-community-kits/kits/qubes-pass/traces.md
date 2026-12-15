<details><summary>Before run (stock <code>master</code> <code>528bff5</code> RPMs on Qubes OS 4.3.2)</summary>

```text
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
│   └── entry
└── good
exit=0
=== [stock] regression: insert a new entry and read it back
+ [e2e-k1b-passc] printf 'new-stock\nnew-stock\n' | qvm-pass -d e2e-k1b-passv insert ins-stock; echo "insert exit=$?"; qvm-pass -d e2e-k1b-passv show ins-stock; echo "get exit=$?"


insert exit=0
new-stock
get exit=0
```
</details>

<details><summary>After run and regression check (patched RPMs on Qubes OS 4.3.2)</summary>

```text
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
│   └── entry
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

<details><summary>Container harness output (Debian 12 with real <code>pass</code> and <code>gpg</code>)</summary>

```text
=== pre (master 528bff5) ===
PASS get good: prints password, exit 0 (exit 0/hunter2)
PASS get missing: exit 8 (not in store) (exit 8)
  exit=0 stderr: gpg: decryption failed: No secret key
FAIL get broken (gpg cannot decrypt): non-zero exit, no output (exit 0/, want nonzero/)
RESULT: SOME FAIL

=== fix ===
PASS get good: prints password, exit 0 (exit 0/hunter2)
PASS get missing: exit 8 (not in store) (exit 8)
  exit=2 stderr: gpg: decryption failed: No secret key
PASS get broken (gpg cannot decrypt): non-zero exit, no output (exit nonzero/)
RESULT: ALL PASS
```
</details>
