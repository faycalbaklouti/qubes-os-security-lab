<details><summary>Setup: policy, features and the caller script</summary>

```text
== 2026-12-14T17:45:12Z setup for the CheckWithTemplate test; installed qubes-core-dom0-4.4.1-1.base.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
test-app is Running: template=fedora-44-xfce active_template=fedora-44-xfce
qvm-prefs test-app template debian-13-xfce: rc=0
test-app is Running: template=debian-13-xfce active_template=fedora-44-xfce
--- /etc/qubes/policy.d/30-test-feature.policy
admin.vm.feature.CheckWithTemplate            +test-secret           test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplate            +test-secret+deferred  test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplate            *                      test-mgmt  test-app  allow target=dom0
admin.vm.feature.CheckWithTemplateAndAdminVM  +test-secret           test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplateAndAdminVM  +test-secret+deferred  test-mgmt  test-app  deny
admin.vm.feature.CheckWithTemplateAndAdminVM  *                      test-mgmt  test-app  allow target=dom0
qubes-policy-lint rc=0
--- /home/user/call.sh in test-mgmt
#!/bin/bash
out=$(qrexec-client-vm "$1" "$2" </dev/null 2>&1 | tr '\000' '|'; echo " [exit ${PIPESTATUS[0]}]")
echo "$out"
[rc=0]
```

</details>

<details><summary>Run 1: main d6f47cb4 without the commit</summary>

```text
== 2026-12-14T17:46:17Z arm: 1 of 3, base (main d6f47cb4, without the commit); installed qubes-core-dom0-4.4.1-1.base.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
c89eefce7fb2c8b17b323a43a5418d63e96c41fbc88352b3d7237c200b4d1774  /usr/lib/python3.13/site-packages/qubes/api/admin.py
test-app is Running: template=debian-13-xfce active_template=fedora-44-xfce
fedora-44-xfce: test-public=from-active-template test-secret=secret-from-active-template
debian-13-xfce: test-public=from-deferred-template test-secret=secret-from-deferred-template
--- in test-mgmt: qrexec-client-vm test-app <method>+<argument>   (NUL bytes of the answer shown as |)
admin.vm.feature.CheckWithTemplate+test-public
    -> 0|from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-public+deferred
    -> 0|from-deferred-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplate+test-secret+deferred
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplate+test-secret+x
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret+
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret+deferred+x
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing+deferred
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing+x
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-public
    -> 0|from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-public+deferred
    -> 0|from-deferred-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+deferred
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+x
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+deferred+x
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing+deferred
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing+x
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
--- qubesd journal: failed calls since 2026-12-14 17:46:19
--- must keep working
dom0: qubesd-query dom0 admin.vm.feature.CheckWithTemplate test-app test-public -> 0|from-active-template
dom0: qubesd-query dom0 admin.vm.feature.CheckWithTemplate test-app test-public+deferred -> 0|from-deferred-template
dom0: qvm-features fedora-44-xfce test-secret -> secret-from-active-template
dom0: qvm-ls -> test-app|Running test-mgmt|Running 
qvm-shutdown --wait test-mgmt: rc=0 state=Halted
qvm-start test-mgmt: rc=0 state=Running
qvm-run in test-mgmt -> ran-as-user
qubesd journal, 'unhandled exception' lines since 2026-12-14 17:46:19: 0
[rc=0]
```

</details>

<details><summary>Run 2: the same with commit fa0f7488</summary>

```text
== 2026-12-14T17:59:08Z arm: 2 of 3, base plus commit fa0f7488; installed qubes-core-dom0-4.4.1-1.pr1017.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
4042e0e4d56332178f4f177380a537c543ec6113afb54059f4246606a2c38897  /usr/lib/python3.13/site-packages/qubes/api/admin.py
test-app is Running: template=debian-13-xfce active_template=fedora-44-xfce
fedora-44-xfce: test-public=from-active-template test-secret=secret-from-active-template
debian-13-xfce: test-public=from-deferred-template test-secret=secret-from-deferred-template
--- in test-mgmt: qrexec-client-vm test-app <method>+<argument>   (NUL bytes of the answer shown as |)
admin.vm.feature.CheckWithTemplate+test-public
    -> 0|from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-public+deferred
    -> 0|from-deferred-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplate+test-secret+deferred
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplate+test-secret+x
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret+
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret+deferred+x
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing+deferred
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing+x
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-public
    -> 0|from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-public+deferred
    -> 0|from-deferred-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+deferred
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+x
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+deferred+x
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing+deferred
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing+x
    -> 2|ProtocolError||Option must match: deferred| [exit 0]
--- qubesd journal: failed calls since 2026-12-14 17:59:08
WARNING app[94185]: failed call b'admin.vm.feature.CheckWithTemplate'+b'test-secret+x' (b'test-mgmt' → b'test-app') with payload of 0 bytes due to ProtocolError('Option must match: deferred')
WARNING app[94185]: failed call b'admin.vm.feature.CheckWithTemplate'+b'test-secret+' (b'test-mgmt' → b'test-app') with payload of 0 bytes due to ProtocolError('Option must match: deferred')
WARNING app[94185]: failed call b'admin.vm.feature.CheckWithTemplate'+b'test-secret+deferred+x' (b'test-mgmt' → b'test-app') with payload of 0 bytes due to ProtocolError('Option must match: deferred')
WARNING app[94185]: failed call b'admin.vm.feature.CheckWithTemplate'+b'test-missing+x' (b'test-mgmt' → b'test-app') with payload of 0 bytes due to ProtocolError('Option must match: deferred')
WARNING app[94185]: failed call b'admin.vm.feature.CheckWithTemplateAndAdminVM'+b'test-secret+x' (b'test-mgmt' → b'test-app') with payload of 0 bytes due to ProtocolError('Option must match: deferred')
WARNING app[94185]: failed call b'admin.vm.feature.CheckWithTemplateAndAdminVM'+b'test-secret+' (b'test-mgmt' → b'test-app') with payload of 0 bytes due to ProtocolError('Option must match: deferred')
WARNING app[94185]: failed call b'admin.vm.feature.CheckWithTemplateAndAdminVM'+b'test-secret+deferred+x' (b'test-mgmt' → b'test-app') with payload of 0 bytes due to ProtocolError('Option must match: deferred')
WARNING app[94185]: failed call b'admin.vm.feature.CheckWithTemplateAndAdminVM'+b'test-missing+x' (b'test-mgmt' → b'test-app') with payload of 0 bytes due to ProtocolError('Option must match: deferred')
--- must keep working
dom0: qubesd-query dom0 admin.vm.feature.CheckWithTemplate test-app test-public -> 0|from-active-template
dom0: qubesd-query dom0 admin.vm.feature.CheckWithTemplate test-app test-public+deferred -> 0|from-deferred-template
dom0: qvm-features fedora-44-xfce test-secret -> secret-from-active-template
dom0: qvm-ls -> test-app|Running test-mgmt|Running 
qvm-shutdown --wait test-mgmt: rc=0 state=Halted
qvm-start test-mgmt: rc=0 state=Running
qvm-run in test-mgmt -> ran-as-user
qubesd journal, 'unhandled exception' lines since 2026-12-14 17:59:08: 0
[rc=0]
```

</details>

<details><summary>Run 3: without the commit again</summary>

```text
== 2026-12-14T18:00:41Z arm: 3 of 3, base (main d6f47cb4, without the commit) again; installed qubes-core-dom0-4.4.1-1.base.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
c89eefce7fb2c8b17b323a43a5418d63e96c41fbc88352b3d7237c200b4d1774  /usr/lib/python3.13/site-packages/qubes/api/admin.py
test-app is Running: template=debian-13-xfce active_template=fedora-44-xfce
fedora-44-xfce: test-public=from-active-template test-secret=secret-from-active-template
debian-13-xfce: test-public=from-deferred-template test-secret=secret-from-deferred-template
--- in test-mgmt: qrexec-client-vm test-app <method>+<argument>   (NUL bytes of the answer shown as |)
admin.vm.feature.CheckWithTemplate+test-public
    -> 0|from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-public+deferred
    -> 0|from-deferred-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplate+test-secret+deferred
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplate+test-secret+x
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret+
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-secret+deferred+x
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing+deferred
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplate+test-missing+x
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-public
    -> 0|from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-public+deferred
    -> 0|from-deferred-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+deferred
    -> Request refused
 [exit 126]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+x
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-secret+deferred+x
    -> 0|secret-from-active-template [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing+deferred
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
admin.vm.feature.CheckWithTemplateAndAdminVM+test-missing+x
    -> 2|QubesFeatureNotFoundError||Feature not set for domain test-app: test-missing| [exit 0]
--- qubesd journal: failed calls since 2026-12-14 18:00:42
--- must keep working
dom0: qubesd-query dom0 admin.vm.feature.CheckWithTemplate test-app test-public -> 0|from-active-template
dom0: qubesd-query dom0 admin.vm.feature.CheckWithTemplate test-app test-public+deferred -> 0|from-deferred-template
dom0: qvm-features fedora-44-xfce test-secret -> secret-from-active-template
dom0: qvm-ls -> test-app|Running test-mgmt|Running 
qvm-shutdown --wait test-mgmt: rc=0 state=Halted
qvm-start test-mgmt: rc=0 state=Running
qvm-run in test-mgmt -> ran-as-user
qubesd journal, 'unhandled exception' lines since 2026-12-14 18:00:42: 0
[rc=0]
```

</details>
