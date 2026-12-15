An interface qube keeps global write access to the Admin API after you lower its global permissions in pillar and apply the state again. Salt reports success.

Security grounds: an attacker who controls that qube can still create qubes and set global properties in dom0. This affects users who opt into `sys-gui` or one of its variants and later lower the permission, even by removing the qube as documented and setting it up again with `ro`. Shown on Qubes OS 4.3.2 with the stock package: after the change to `ro`, `sys-gui` created a qube and set a global property.

The state only appends the policy entries for the value of `admin-global-permissions`. Now it also removes the entries of the other value, `ro` or `rwx`. Both sets go when the key is missing, when its value is neither `ro` nor `rwx`, or when the pillar top is disabled. The state removes only lines in the exact form it writes, whoever added them. If you already lowered the permission, apply the state once more after updating, with its pillar enabled.

I tested the change as RPMs on Qubes OS 4.3.2, with the dom0 part of a `sys-gui` setup. With `main`, creating the qube and setting the property still worked. With this commit, dom0 refused both calls (`Request refused`), and so did the build of the commit cherry-picked onto `release4.3`. `sys-gui-gpu` and `sys-gui-vnc` were only rendered, not set up. The transcripts and the test script are in the [test record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/README.md).

<details><summary>Before: unmodified main (4.4.0 RPM), the change from rwx to ro</summary>

From [`run-main-4.4.0.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-main-4.4.0.log): the package, step 2 and the result lines.

```text
== Package under test ==
$ date -u +%FT%TZ; cat /etc/qubes-release; uname -r; xl info xen_version
2026-12-14T19:43:32Z
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
4.19.6
$ rpm -q qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client salt
qubes-mgmt-salt-dom0-virtual-machines-4.4.0-1.main.fc41.noarch
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
salt-3007.15-2.fc41.noarch
# enabled dom0 package repositories
$ awk '/^\[/{s=$0} /^enabled *= *1/{print s}' /etc/yum.repos.d/qubes-dom0.repo
[qubes-dom0-current]
$ sha256sum /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja
8043389f8a6052d0951dc34d4b0573585303fc9d13fa3c970b91ba6556f16485  /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja

[...]

== 2. Change the pillar from rwx to ro and apply again ==
$ sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" /srv/pillar/base/qvm/sys-gui.sls; cat /srv/pillar/base/qvm/sys-gui.sls; echo
qvm:
    sys-gui:
        admin-global-permissions: 'ro'
        dummy-modules:
            - psu
            - backlight
# dry run first
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.sls qvm.sys-gui test=True 2>&1 | tee /root/gui-permissions-test/2-dry-run.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
local:
----------
          ID: sys-gui
    Function: qvm.exists
      Result: None
     Comment: /usr/bin/qvm-check sys-gui None
     Started: 19:44:48.246343
    Duration: 268.176 ms
     Changes:   
----------
          ID: sys-gui-admin-global-ro
    Function: file.append
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: None
     Comment: File /etc/qubes/policy.d/include/admin-global-ro is set to be updated
     Started: 19:44:48.521892
    Duration: 5.224 ms
     Changes:   
              ----------
              diff:
                  --- 
                  
                  +++ 
                  
                  @@ -11,3 +11,6 @@
                  
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  +sys-gui @adminvm allow target=dom0
                  +sys-gui @tag:guivm-sys-gui allow target=dom0
                  +sys-gui sys-gui allow target=dom0

Summary for local
------------
Succeeded: 7 (unchanged=2, changed=1)
Failed:    0
------------
Total states run:     7
Total run time: 854.391 ms
exit code: 0
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:11:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:12:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:13:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 0, admin-local-rwx 2
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/2-rwx-to-ro.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
local:
----------
          ID: sys-gui-admin-global-ro
    Function: file.append
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: True
     Comment: Appended 3 lines
     Started: 19:44:56.242086
    Duration: 6.208 ms
     Changes:   
              ----------
              diff:
                  --- 
                  
                  +++ 
                  
                  @@ -11,3 +11,6 @@
                  
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  +sys-gui @adminvm allow target=dom0
                  +sys-gui @tag:guivm-sys-gui allow target=dom0
                  +sys-gui sys-gui allow target=dom0

Summary for local
------------
Succeeded: 7 (changed=1)
Failed:    0
------------
Total states run:     7
Total run time: 879.694 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:11:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:12:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:13:sys-gui sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 3, admin-local-rwx 2
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
0 default=False type=str 6.18.64-1.fc41exit code of the call: 0
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: qube created-from-gui exists
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: stats_interval is 6 (was 3)
$ python3 /root/gui-permissions-test/policy-decisions.py sys-gui dom0 sys-gui work vault > /root/gui-permissions-test/decisions-ro.txt; grep -c ' allow$' /root/gui-permissions-test/decisions-ro.txt
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
291
$ diff /root/gui-permissions-test/decisions-rwx.txt /root/gui-permissions-test/decisions-ro.txt | awk '/^</{print $3}' | sort | uniq -c

[...]

== Results for qubes-mgmt-salt-dom0-virtual-machines-4.4.0-1.main.fc41.noarch ==
pass | 1 rwx setup: sys-gui may create a qube and set a global property | got: rwx=3 ro=0 local=2 create=0 created=yes set=0 | expected: rwx=3 ro=0 local=2 create=0 created=yes set=0
pass | 2 dry run (test=True): nothing is written | got: rwx=3 ro=0 local=2 | expected: rwx=3 ro=0 local=2
FAIL | 2 rwx to ro: read calls work, write calls are refused | got: rwx=3 ro=3 local=2 list=0 get=0 create=0 created=yes set=0 stats=6 | expected: rwx=0 ro=3 local=2 list=0 get=0 create=126 created=no set=126 stats=3
FAIL | 2 rwx to ro: sys-gui loses the 22 global write services for dom0, itself and its client qube, and nothing else | got: lost= gained=0 | expected: lost= 66 admin-global-rwx  gained=0
FAIL | 3 unchanged pillar: the global permission states change nothing | got: rwx=3 ro=3 changed=0 | expected: rwx=0 ro=3 changed=0
FAIL | 4 key removed: only the calls every interface qube needs still work | got: rwx=3 ro=3 local=2 list=0 get=0 create=0 created=yes set=0 | expected: rwx=0 ro=0 local=2 list=0 get=126 create=126 created=no set=126
FAIL | 4 key removed: sys-gui keeps what 50-gui-sys-gui.policy and admin-local-rwx grant, and loses the global services | got: lost= gained=0 | expected: lost= 48 admin-global-ro 66 admin-global-rwx  gained=0
pass | 5 other entries, owner, mode and directory content are kept, the files pass the policy linter | got: other=6 attrs=root:qubes 664  files=admin-global-ro admin-global-rwx admin-local-ro admin-local-rwx admin-policy-ro admin-policy-rwx  lint=0 | expected: other=6 attrs=root:qubes 664  files=admin-global-ro admin-global-rwx admin-local-ro admin-local-rwx admin-policy-ro admin-policy-rwx  lint=0
FAIL | 6 no key to rwx: sys-gui may create a qube and set a global property again | got: rwx=3 ro=3 local=2 create=0 created=yes set=0 | expected: rwx=3 ro=0 local=2 create=0 created=yes set=0
FAIL | 7 another value grants nothing | got: rwx=3 ro=3 local=2 | expected: rwx=0 ro=0 local=2
FAIL | 8 disabled pillar top grants nothing | got: rwx=3 ro=3 local=2 | expected: rwx=0 ro=0 local=2
FAIL | 9 revert, then a new setup with ro: write calls are refused | got: rwx=3 ro=3 local=2 list=0 get=0 create=0 created=yes set=0 | expected: rwx=0 ro=3 local=2 list=0 get=0 create=126 created=no set=126
FAIL | 10 ro to rwx: the ro entries go, write calls work | got: rwx=3 ro=3 local=2 create=0 created=yes set=0 | expected: rwx=3 ro=0 local=2 create=0 created=yes set=0
pass | 11 sys-gui, sys-gui-gpu and sys-gui-vnc render the same states for rwx, ro and no key | got: same=yes | expected: same=yes
FAIL | 12 name with a dot: the entries of sys.gui go, those of sys-gui stay | got: sys.gui=3 sys-gui=3 | expected: sys.gui=0 sys-gui=3
checks: 15, failed: 11
```

</details>

<details><summary>After: this commit (4.4.0 RPM), the same step</summary>

From [`run-fix-4.4.0.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-fix-4.4.0.log): the package, step 2 and the result lines. The `DeprecationWarning` in this output comes from Salt, not from this change: Salt 3007.15 on Python 3.13 prints it whenever a `file.replace` state runs.

```text
== Package under test ==
$ date -u +%FT%TZ; cat /etc/qubes-release; uname -r; xl info xen_version
2026-12-14T19:48:39Z
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
4.19.6
$ rpm -q qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client salt
qubes-mgmt-salt-dom0-virtual-machines-4.4.0-1.fix.fc41.noarch
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
salt-3007.15-2.fc41.noarch
# enabled dom0 package repositories
$ awk '/^\[/{s=$0} /^enabled *= *1/{print s}' /etc/yum.repos.d/qubes-dom0.repo
[qubes-dom0-current]
$ sha256sum /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja
64bebbc2ea0b1d4e2599181b17fb3377a24a9a616417ce79fbb6b69abe366604  /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja

[...]

== 2. Change the pillar from rwx to ro and apply again ==
$ sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" /srv/pillar/base/qvm/sys-gui.sls; cat /srv/pillar/base/qvm/sys-gui.sls; echo
qvm:
    sys-gui:
        admin-global-permissions: 'ro'
        dummy-modules:
            - psu
            - backlight
# dry run first
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.sls qvm.sys-gui test=True 2>&1 | tee /root/gui-permissions-test/2-dry-run.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys-gui
    Function: qvm.exists
      Result: None
     Comment: /usr/bin/qvm-check sys-gui None
     Started: 19:49:51.380546
    Duration: 402.701 ms
     Changes:   
----------
          ID: sys-gui-admin-global-ro
    Function: file.append
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: None
     Comment: File /etc/qubes/policy.d/include/admin-global-ro is set to be updated
     Started: 19:49:51.790647
    Duration: 3.946 ms
     Changes:   
              ----------
              diff:
                  --- 
                  
                  +++ 
                  
                  @@ -11,3 +11,6 @@
                  
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  +sys-gui @adminvm allow target=dom0
                  +sys-gui @tag:guivm-sys-gui allow target=dom0
                  +sys-gui sys-gui allow target=dom0
----------
          ID: sys-gui-admin-global-rwx
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: None
     Comment: Changes would have been made
     Started: 19:49:51.794686
    Duration: 7.553 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -8,9 +8,6 @@
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0
                   sys-gui-gpu @adminvm allow target=dom0
                   sys-gui-gpu @tag:guivm-sys-gui-gpu allow target=dom0
                   sys-gui-gpu sys-gui-gpu allow target=dom0

Summary for local
------------
Succeeded: 8 (unchanged=3, changed=2)
Failed:    0
------------
Total states run:     8
Total run time:   1.008 s
exit code: 0
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:11:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:12:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:13:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 0, admin-local-rwx 2
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/2-rwx-to-ro.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys-gui-admin-global-ro
    Function: file.append
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: True
     Comment: Appended 3 lines
     Started: 19:49:59.525482
    Duration: 4.608 ms
     Changes:   
              ----------
              diff:
                  --- 
                  
                  +++ 
                  
                  @@ -11,3 +11,6 @@
                  
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  +sys-gui @adminvm allow target=dom0
                  +sys-gui @tag:guivm-sys-gui allow target=dom0
                  +sys-gui sys-gui allow target=dom0
----------
          ID: sys-gui-admin-global-rwx
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: True
     Comment: Changes were made
     Started: 19:49:59.530190
    Duration: 8.967 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -8,9 +8,6 @@
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0
                   sys-gui-gpu @adminvm allow target=dom0
                   sys-gui-gpu @tag:guivm-sys-gui-gpu allow target=dom0
                   sys-gui-gpu sys-gui-gpu allow target=dom0

Summary for local
------------
Succeeded: 8 (changed=2)
Failed:    0
------------
Total states run:     8
Total run time: 884.451 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
0 default=False type=str 6.18.64-1.fc41exit code of the call: 0
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: no qube created-from-gui
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: stats_interval is 3 (was 3)
$ python3 /root/gui-permissions-test/policy-decisions.py sys-gui dom0 sys-gui work vault > /root/gui-permissions-test/decisions-ro.txt; grep -c ' allow$' /root/gui-permissions-test/decisions-ro.txt
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
225
$ diff /root/gui-permissions-test/decisions-rwx.txt /root/gui-permissions-test/decisions-ro.txt | awk '/^</{print $3}' | sort | uniq -c
     66 admin-global-rwx

[...]

== Results for qubes-mgmt-salt-dom0-virtual-machines-4.4.0-1.fix.fc41.noarch ==
pass | 1 rwx setup: sys-gui may create a qube and set a global property | got: rwx=3 ro=0 local=2 create=0 created=yes set=0 | expected: rwx=3 ro=0 local=2 create=0 created=yes set=0
pass | 2 dry run (test=True): nothing is written | got: rwx=3 ro=0 local=2 | expected: rwx=3 ro=0 local=2
pass | 2 rwx to ro: read calls work, write calls are refused | got: rwx=0 ro=3 local=2 list=0 get=0 create=126 created=no set=126 stats=3 | expected: rwx=0 ro=3 local=2 list=0 get=0 create=126 created=no set=126 stats=3
pass | 2 rwx to ro: sys-gui loses the 22 global write services for dom0, itself and its client qube, and nothing else | got: lost= 66 admin-global-rwx  gained=0 | expected: lost= 66 admin-global-rwx  gained=0
pass | 3 unchanged pillar: the global permission states change nothing | got: rwx=0 ro=3 changed=0 | expected: rwx=0 ro=3 changed=0
pass | 4 key removed: only the calls every interface qube needs still work | got: rwx=0 ro=0 local=2 list=0 get=126 create=126 created=no set=126 | expected: rwx=0 ro=0 local=2 list=0 get=126 create=126 created=no set=126
pass | 4 key removed: sys-gui keeps what 50-gui-sys-gui.policy and admin-local-rwx grant, and loses the global services | got: lost= 48 admin-global-ro 66 admin-global-rwx  gained=0 | expected: lost= 48 admin-global-ro 66 admin-global-rwx  gained=0
pass | 5 other entries, owner, mode and directory content are kept, the files pass the policy linter | got: other=6 attrs=root:qubes 664  files=admin-global-ro admin-global-rwx admin-local-ro admin-local-rwx admin-policy-ro admin-policy-rwx  lint=0 | expected: other=6 attrs=root:qubes 664  files=admin-global-ro admin-global-rwx admin-local-ro admin-local-rwx admin-policy-ro admin-policy-rwx  lint=0
pass | 6 no key to rwx: sys-gui may create a qube and set a global property again | got: rwx=3 ro=0 local=2 create=0 created=yes set=0 | expected: rwx=3 ro=0 local=2 create=0 created=yes set=0
pass | 7 another value grants nothing | got: rwx=0 ro=0 local=2 | expected: rwx=0 ro=0 local=2
pass | 8 disabled pillar top grants nothing | got: rwx=0 ro=0 local=2 | expected: rwx=0 ro=0 local=2
pass | 9 revert, then a new setup with ro: write calls are refused | got: rwx=0 ro=3 local=2 list=0 get=0 create=126 created=no set=126 | expected: rwx=0 ro=3 local=2 list=0 get=0 create=126 created=no set=126
pass | 10 ro to rwx: the ro entries go, write calls work | got: rwx=3 ro=0 local=2 create=0 created=yes set=0 | expected: rwx=3 ro=0 local=2 create=0 created=yes set=0
pass | 11 sys-gui, sys-gui-gpu and sys-gui-vnc render the same states for rwx, ro and no key | got: same=yes | expected: same=yes
pass | 12 name with a dot: the entries of sys.gui go, those of sys-gui stay | got: sys.gui=0 sys-gui=3 | expected: sys.gui=0 sys-gui=3
checks: 15, failed: 0
```

</details>

<details><summary>Regression checks with this commit (4.4.0 RPM), steps 3 to 12</summary>

Steps 3 to 12 of [`run-fix-4.4.0.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-fix-4.4.0.log), without step 6 (`rwx` set again). In steps 8 and 9, `[...]` replaces the state run that first sets up `rwx` again.

```text
== 3. Apply once more with the pillar unchanged ==
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/3-unchanged.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:

Summary for local
------------
Succeeded: 8
Failed:    0
------------
Total states run:     8
Total run time: 928.506 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2

== 4. Remove admin-global-permissions from the pillar and apply ==
$ sed -i '/admin-global-permissions/d' /srv/pillar/base/qvm/sys-gui.sls; cat /srv/pillar/base/qvm/sys-gui.sls; echo
qvm:
    sys-gui:
        dummy-modules:
            - psu
            - backlight
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/4-ro-to-unset.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys-gui-admin-global-ro
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: True
     Comment: Changes were made
     Started: 19:50:21.824178
    Duration: 8.944 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -11,6 +11,3 @@
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0

Summary for local
------------
Succeeded: 8 (changed=1)
Failed:    0
------------
Total states run:     8
Total run time: 870.176 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
entries for sys-gui: admin-global-rwx 0, admin-global-ro 0, admin-local-rwx 2
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: no qube created-from-gui
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: stats_interval is 3 (was 3)
$ python3 /root/gui-permissions-test/policy-decisions.py sys-gui dom0 sys-gui work vault > /root/gui-permissions-test/decisions-unset.txt; grep -c ' allow$' /root/gui-permissions-test/decisions-unset.txt
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
177
$ diff /root/gui-permissions-test/decisions-rwx.txt /root/gui-permissions-test/decisions-unset.txt | awk '/^</{print $3}' | sort | uniq -c
     48 admin-global-ro
     66 admin-global-rwx

== 5. Other entries and the files themselves ==
$ diff /root/gui-permissions-test/orig/admin-global-rwx /etc/qubes/policy.d/include/admin-global-rwx
10a11,16
> sys-gui-gpu @adminvm allow target=dom0
> sys-gui-gpu @tag:guivm-sys-gui-gpu allow target=dom0
> sys-gui-gpu sys-gui-gpu allow target=dom0
> # my own rule
> mgmt @adminvm allow target=dom0
> #sys-gui @adminvm allow target=dom0
$ diff /root/gui-permissions-test/orig/admin-global-ro /etc/qubes/policy.d/include/admin-global-ro && echo 'admin-global-ro: identical to the shipped file'
admin-global-ro: identical to the shipped file
$ stat -c '%U:%G %a %n' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro; ls -A /etc/qubes/policy.d/include
root:qubes 664 /etc/qubes/policy.d/include/admin-global-rwx
root:qubes 664 /etc/qubes/policy.d/include/admin-global-ro
admin-global-ro
admin-global-rwx
admin-local-ro
admin-local-rwx
admin-policy-ro
admin-policy-rwx
$ qubes-policy-lint --include-service /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro; echo "exit code: $?"
exit code: 0

[...]

== 7. A value that is neither ro nor rwx ==
$ sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'rw'/" /srv/pillar/base/qvm/sys-gui.sls; cat /srv/pillar/base/qvm/sys-gui.sls; echo
qvm:
    sys-gui:
        admin-global-permissions: 'rw'
        dummy-modules:
            - psu
            - backlight
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/7-other-value.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys-gui-admin-global-rwx
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: True
     Comment: Changes were made
     Started: 19:51:00.269610
    Duration: 7.017 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -14,6 +14,3 @@
                   # my own rule
                   mgmt @adminvm allow target=dom0
                   #sys-gui @adminvm allow target=dom0
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0

Summary for local
------------
Succeeded: 8 (changed=1)
Failed:    0
------------
Total states run:     8
Total run time: 957.984 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
entries for sys-gui: admin-global-rwx 0, admin-global-ro 0, admin-local-rwx 2

== 8. The pillar says rwx, but its top is disabled ==
$ cp -a /root/gui-permissions-test/orig/sys-gui.sls /srv/pillar/base/qvm/sys-gui.sls; cat /srv/pillar/base/qvm/sys-gui.sls; echo
qvm:
    sys-gui:
        admin-global-permissions: 'rwx'
        dummy-modules:
            - psu
            - backlight

[...]

$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:17:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:18:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:19:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 0, admin-local-rwx 2
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.disable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/8b-pillar-top-disabled.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys-gui-rpc
    Function: file.managed
        Name: /etc/qubes/policy.d/50-gui-sys-gui.policy
      Result: True
     Comment: File /etc/qubes/policy.d/50-gui-sys-gui.policy updated
     Started: 19:51:21.101527
    Duration: 7.441 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -14,8 +14,6 @@
                   qubes.WindowIconUpdater             *   @tag:guivm-sys-gui  dom0                        allow   target=sys-gui
                   qubes.Notifications                 *   @tag:guivm-sys-gui  @default                    allow   target=sys-gui autostart=no
                   qubes.WaitForSession                *   sys-gui             @tag:guivm-sys-gui          allow
                  -qubes.PowerSupply                   *   sys-gui             @default                         allow target=dom0
                  -qubes.SetBrightness                 *   sys-gui             @default                         allow target=dom0
                   
                   # Parts of Admin API necessary for GUI-related tools to work
                   admin.vm.List                       *   sys-gui             dom0                             allow
----------
          ID: sys-gui-admin-global-rwx
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: True
     Comment: Changes were made
     Started: 19:51:21.124126
    Duration: 6.364 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -14,6 +14,3 @@
                   # my own rule
                   mgmt @adminvm allow target=dom0
                   #sys-gui @adminvm allow target=dom0
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0

Summary for local
------------
Succeeded: 7 (changed=2)
Failed:    0
------------
Total states run:     7
Total run time: 709.247 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
entries for sys-gui: admin-global-rwx 0, admin-global-ro 0, admin-local-rwx 2

== 9. Revert as documented (qvm-remove), then set up again with ro ==

[...]

$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:17:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:18:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:19:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 0, admin-local-rwx 2
$ qubes-prefs default_guivm dom0; qvm-prefs work guivm dom0; qvm-prefs --default work audiovm
$ qvm-shutdown --wait sys-gui; qvm-remove -f sys-gui
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:17:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:18:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:19:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 0, admin-local-rwx 2
$ sed -i "s/admin-global-permissions: 'rwx'/admin-global-permissions: 'ro'/" /srv/pillar/base/qvm/sys-gui.sls; cat /srv/pillar/base/qvm/sys-gui.sls; echo
qvm:
    sys-gui:
        admin-global-permissions: 'ro'
        dummy-modules:
            - psu
            - backlight
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/9b-revert-then-ro.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys-gui
    Function: qvm.vm
      Result: True
     Comment: ====== ['present'] ======
              /usr/bin/qvm-create sys-gui --class=AppVM --template=fedora-44-xfce --label=black 
              
              ====== ['prefs'] ======
              
              
              ====== ['service'] ======
              
              
              ====== ['features'] ======
     Started: 19:52:13.176479
    Duration: 3659.567 ms
     Changes:   
              ----------
              qvm.features:
                  ----------
                  qvm.features:
                      ----------
                      gui-allow-fullscreen:
                          ----------
                          new:
                              1
                          old:
                              None
                      gui-secure-copy-sequence:
                          ----------
                          new:
                              none
                          old:
                              None
                      gui-secure-paste-sequence:
                          ----------
                          new:
                              none
                          old:
                              None
              qvm.prefs:
                  ----------
                  qvm.create:
                      ----------
                      audiovm:
                          ----------
                          new:
                              dom0
                          old:
                              *default*
                      autostart:
                          ----------
                          new:
                              True
                          old:
                              *default*
                      guivm:
                          ----------
                          new:
                              dom0
                          old:
                              *default*
                      netvm:
                          ----------
                          new:
                              None
                          old:
                              *default*
              qvm.service:
                  ----------
                  qvm.service:
                      ----------
                      dummy-backlight:
                          ----------
                          new:
                              Enabled
                          old:
                              Missing
                      dummy-psu:
                          ----------
                          new:
                              Enabled
                          old:
                              Missing
                      guivm:
                          ----------
                          new:
                              Enabled
                          old:
                              Missing
                      guivm-gui-agent:
                          ----------
                          new:
                              Enabled
                          old:
                              Missing
----------
          ID: sys-gui-admin-global-ro
    Function: file.append
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: True
     Comment: Appended 3 lines
     Started: 19:52:16.847277
    Duration: 9.327 ms
     Changes:   
              ----------
              diff:
                  --- 
                  
                  +++ 
                  
                  @@ -11,3 +11,6 @@
                  
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  +sys-gui @adminvm allow target=dom0
                  +sys-gui @tag:guivm-sys-gui allow target=dom0
                  +sys-gui sys-gui allow target=dom0
----------
          ID: sys-gui-admin-global-rwx
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: True
     Comment: Changes were made
     Started: 19:52:16.856741
    Duration: 14.183 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -14,6 +14,3 @@
                   # my own rule
                   mgmt @adminvm allow target=dom0
                   #sys-gui @adminvm allow target=dom0
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0

Summary for local
------------
Succeeded: 8 (changed=3)
Failed:    0
------------
Total states run:     8
Total run time:   4.322 s
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2
# this test system is itself a virtual machine: sys-gui gets qrexec_timeout 300, memory 600, maxmem 0
$ qvm-start sys-gui
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
0 default=False type=str 6.18.64-1.fc41exit code of the call: 0
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: no qube created-from-gui
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: stats_interval is 3 (was 3)

== 10. Change the pillar from ro to rwx and apply ==
$ sed -i "s/admin-global-permissions: 'ro'/admin-global-permissions: 'rwx'/" /srv/pillar/base/qvm/sys-gui.sls; cat /srv/pillar/base/qvm/sys-gui.sls; echo
qvm:
    sys-gui:
        admin-global-permissions: 'rwx'
        dummy-modules:
            - psu
            - backlight
$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/10-ro-to-rwx.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys-gui-admin-global-ro
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: True
     Comment: Changes were made
     Started: 19:53:37.738674
    Duration: 8.329 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -11,6 +11,3 @@
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0
----------
          ID: sys-gui-admin-global-rwx
    Function: file.append
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: True
     Comment: Appended 3 lines
     Started: 19:53:37.747090
    Duration: 4.43 ms
     Changes:   
              ----------
              diff:
                  --- 
                  
                  +++ 
                  
                  @@ -14,3 +14,6 @@
                  
                   # my own rule
                   mgmt @adminvm allow target=dom0
                   #sys-gui @adminvm allow target=dom0
                  +sys-gui @adminvm allow target=dom0
                  +sys-gui @tag:guivm-sys-gui allow target=dom0
                  +sys-gui sys-gui allow target=dom0

Summary for local
------------
Succeeded: 8 (changed=2)
Failed:    0
------------
Total states run:     8
Total run time:   1.094 s
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-rwx:17:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:18:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-rwx:19:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 3, admin-global-ro 0, admin-local-rwx 2
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: qube created-from-gui exists
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
0 exit code of the call: 0
dom0: stats_interval is 6 (was 3)

== 11. The three states that use the macro, rendered for each pillar value ==
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui pillar='{"qvm": {"sys-gui": {"admin-global-permissions": "rwx"}}}'
sys-gui-admin-global-ro: replace; sys-gui-admin-global-rwx: append; 
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui pillar='{"qvm": {"sys-gui": {"admin-global-permissions": "ro"}}}'
sys-gui-admin-global-ro: append; sys-gui-admin-global-rwx: replace; 
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui pillar='{"qvm": {"sys-gui": {"admin-global-permissions": ""}}}'
sys-gui-admin-global-ro: replace; sys-gui-admin-global-rwx: replace; 
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui-gpu pillar='{"qvm": {"sys-gui-gpu": {"admin-global-permissions": "rwx"}}}'
sys-gui-gpu-admin-global-ro: replace; sys-gui-gpu-admin-global-rwx: append; 
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui-gpu pillar='{"qvm": {"sys-gui-gpu": {"admin-global-permissions": "ro"}}}'
sys-gui-gpu-admin-global-ro: append; sys-gui-gpu-admin-global-rwx: replace; 
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui-gpu pillar='{"qvm": {"sys-gui-gpu": {"admin-global-permissions": ""}}}'
sys-gui-gpu-admin-global-ro: replace; sys-gui-gpu-admin-global-rwx: replace; 
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui-vnc pillar='{"qvm": {"sys-gui-vnc": {"admin-global-permissions": "rwx"}}}'
sys-gui-vnc-admin-global-ro: replace; sys-gui-vnc-admin-global-rwx: append; 
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui-vnc pillar='{"qvm": {"sys-gui-vnc": {"admin-global-permissions": "ro"}}}'
sys-gui-vnc-admin-global-ro: append; sys-gui-vnc-admin-global-rwx: replace; 
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.show_sls qvm.sys-gui-vnc pillar='{"qvm": {"sys-gui-vnc": {"admin-global-permissions": ""}}}'
sys-gui-vnc-admin-global-ro: replace; sys-gui-vnc-admin-global-rwx: replace; 
# the line above each result is the command; the result lists the state IDs for the two include files and the function each uses

== 12. A qube name with a dot, set through pillar: only its own entries are removed ==
# three entries of sys-gui and three of a qube named sys.gui, written by hand into a copy of the shipped file
$ grep -n 'gui' /etc/qubes/policy.d/include/admin-global-rwx
11:sys-gui @adminvm allow target=dom0
12:sys-gui @tag:guivm-sys-gui allow target=dom0
13:sys-gui sys-gui allow target=dom0
14:sys.gui @adminvm allow target=dom0
15:sys.gui @tag:guivm-sys.gui allow target=dom0
16:sys.gui sys.gui allow target=dom0
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.sls_id sys.gui-admin-global-rwx qvm.sys-gui pillar='{"qvm": {"sys-gui": {"name": "sys.gui"}}}' 2>&1 | tee /root/gui-permissions-test/12-name-with-dot.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys.gui-admin-global-rwx
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: True
     Comment: Changes were made
     Started: 19:54:16.081659
    Duration: 19.053 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -11,6 +11,3 @@
                   sys-gui @adminvm allow target=dom0
                   sys-gui @tag:guivm-sys-gui allow target=dom0
                   sys-gui sys-gui allow target=dom0
                  -sys.gui @adminvm allow target=dom0
                  -sys.gui @tag:guivm-sys.gui allow target=dom0
                  -sys.gui sys.gui allow target=dom0

Summary for local
------------
Succeeded: 1 (changed=1)
Failed:    0
------------
Total states run:     1
Total run time:  19.053 ms
exit code: 0
$ grep -n 'gui' /etc/qubes/policy.d/include/admin-global-rwx
11:sys-gui @adminvm allow target=dom0
12:sys-gui @tag:guivm-sys-gui allow target=dom0
13:sys-gui sys-gui allow target=dom0
```

</details>

<details><summary>release4.3: this commit cherry-picked (4.3.19 RPM), the same step</summary>

From [`run-fix-release4.3.log`](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/001b2a063060b81f96a6f313f1fb178d2a936c50/proofs/QubesOS__qubes-mgmt-salt-dom0-virtual-machines__gui-global-permissions/run-fix-release4.3.log): the package, the state run after the change to `ro`, the four calls and the last line.

```text
== Package under test ==
$ date -u +%FT%TZ; cat /etc/qubes-release; uname -r; xl info xen_version
2026-12-14T19:59:53Z
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
4.19.6
$ rpm -q qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client salt
qubes-mgmt-salt-dom0-virtual-machines-4.3.19-1.fix43.fc41.noarch
qubes-mgmt-salt-4.2.4-1.fc41.noarch
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64
qubes-core-admin-client-4.3.36-1.fc41.noarch
salt-3007.15-2.fc41.noarch
# enabled dom0 package repositories
$ awk '/^\[/{s=$0} /^enabled *= *1/{print s}' /etc/yum.repos.d/qubes-dom0.repo
[qubes-dom0-current]
$ sha256sum /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja
cb9abcfbbedf0b768705eac86d704b08cc1df5f35fd074bfce43b153a6b91c5f  /srv/formulas/base/virtual-machines-formula/qvm/template-gui.jinja

[...]

$ qubesctl top.enable qvm.sys-gui > /dev/null; qubesctl top.enable qvm.sys-gui pillar=True > /dev/null
$ qubesctl --dom0-only --no-color --retcode-passthrough --state-verbose=false state.highstate 2>&1 | tee /root/gui-permissions-test/2-rwx-to-ro.log; echo "exit code: ${PIPESTATUS[0]}"
/usr/lib/python3.13/site-packages/salt/modules/tls.py:132: DeprecationWarning: X509Extension support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_X509_EXTENSION = hasattr(OpenSSL.crypto, "X509Extension")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:134: DeprecationWarning: CRL support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  HAS_OPENSSL_CRL = hasattr(OpenSSL.crypto, "load_crl")
/usr/lib/python3.13/site-packages/salt/modules/tls.py:144: DeprecationWarning: CSR support in pyOpenSSL is deprecated. You should use the APIs in cryptography.
  hasattr(OpenSSL.crypto, name)
/usr/lib/python3.13/site-packages/salt/modules/file.py:2812: DeprecationWarning: 'count' is passed as positional argument
  result, nrepl = re.subn(
local:
----------
          ID: sys-gui-admin-global-ro
    Function: file.append
        Name: /etc/qubes/policy.d/include/admin-global-ro
      Result: True
     Comment: Appended 3 lines
     Started: 20:01:12.743875
    Duration: 4.1 ms
     Changes:   
              ----------
              diff:
                  --- 
                  
                  +++ 
                  
                  @@ -11,3 +11,6 @@
                  
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  +sys-gui @adminvm allow target=dom0
                  +sys-gui @tag:guivm-sys-gui allow target=dom0
                  +sys-gui sys-gui allow target=dom0
----------
          ID: sys-gui-admin-global-rwx
    Function: file.replace
        Name: /etc/qubes/policy.d/include/admin-global-rwx
      Result: True
     Comment: Changes were made
     Started: 20:01:12.748058
    Duration: 9.165 ms
     Changes:   
              ----------
              diff:
                  --- 
                  +++ 
                  @@ -8,9 +8,6 @@
                   
                   ## Add your entries here, make sure to append "target=dom0" to all allow/ask actions
                   
                  -sys-gui @adminvm allow target=dom0
                  -sys-gui @tag:guivm-sys-gui allow target=dom0
                  -sys-gui sys-gui allow target=dom0
                   sys-gui-gpu @adminvm allow target=dom0
                   sys-gui-gpu @tag:guivm-sys-gui-gpu allow target=dom0
                   sys-gui-gpu sys-gui-gpu allow target=dom0

Summary for local
------------
Succeeded: 8 (changed=2)
Failed:    0
------------
Total states run:     8
Total run time: 865.918 ms
exit code: 0
$ qubesctl top.disable qvm.sys-gui > /dev/null
$ grep -n '^sys-gui ' /etc/qubes/policy.d/include/admin-global-rwx /etc/qubes/policy.d/include/admin-global-ro
/etc/qubes/policy.d/include/admin-global-ro:14:sys-gui @adminvm allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:15:sys-gui @tag:guivm-sys-gui allow target=dom0
/etc/qubes/policy.d/include/admin-global-ro:16:sys-gui sys-gui allow target=dom0
entries for sys-gui: admin-global-rwx 0, admin-global-ro 3, admin-local-rwx 2
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.List' 2>&1 | tr '\0' ' ' | sed -n 1p
0 dom0 class=AdminVM state=Running uuid=00000000-0000-0000-0000-000000000000
exit code of the call: 0
$ printf '%s' '' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Get+default_kernel' 2>&1 | tr '\0' ' ' | sed -n 1p
0 default=False type=str 6.18.64-1.fc41exit code of the call: 0
$ printf '%s' 'name=created-from-gui label=red' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.vm.Create.AppVM+fedora-44-xfce' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: no qube created-from-gui
$ printf '%s' '6' | qvm-run -p --no-gui sys-gui 'qrexec-client-vm dom0 admin.property.Set+stats_interval' 2>&1 | tr '\0' ' ' | sed -n 1p
Request refused
exit code of the call: 126
dom0: stats_interval is 3 (was 3)

[...]

checks: 15, failed: 0
```

</details>

Fixes QubesOS/qubes-issues#11416

Models used: finding by Claude Opus 5.5, verification by Gemini 4 Neon and Claude Fable 5.2, patch by Claude Fable 5.2, commit message by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
