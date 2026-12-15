A policy rule can deny reading one feature by argument, but it doesn't match the same read with more text after the feature name. The mismatch matters only with a custom policy that denies a particular feature but allows other arguments. The shipped policy has no such rule.

`admin.vm.feature.CheckWithTemplate` and `CheckWithTemplateAndAdminVM` share one parser for their argument. The parser accepts `+deferred` after the feature name and ignores any other text there. Both methods now reject any option other than `deferred` with `ProtocolError`. To deny a feature, a policy still has to deny both `+NAME` and `+NAME+deferred`, because the deferred form reads it from the template the qube will use after its next start. Only `main` is affected. Qubes OS 4.3 doesn't have this parser.

I tested it on Qubes OS 4.3.2 with `qubes-core-dom0` built from `main`, in three runs: without the commit, with it, and without it again ([test record](PROOF_URL)). The build used an earlier `main` whose `qubes/api/admin.py` is identical to the base of this branch. The policy denied `+test-secret` and `+test-secret+deferred` and allowed the rest:

| Argument | Without the commit | With the commit |
|---|---|---|
| `test-secret` | Request refused | Request refused |
| `test-secret+x` | `secret-from-active-template` | `ProtocolError`, "Option must match: deferred" |
| `test-public+deferred` | `from-deferred-template` | `from-deferred-template` |

Both methods answered alike. The arguments `test-secret+` and `test-secret+deferred+x` got the answers of the second row. The new unit test fails without the fix and passes with it.

<details><summary>Run 1: main without the commit, with the set-up</summary>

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

<details><summary>Run 2: the same with the commit</summary>

`fa0f7488` in this log is the commit of this branch before it was signed. Signing doesn't change its tree, `f2dd29ee`.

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

<details><summary>Unit test and CI's commands</summary>

```text
# PR 1017 revision, unit arms. 2026-12-14T16:04:24Z; container f41-test (Fedora 41, Python 3.13.9, pytest 8.3.4)
# $ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -q -p no:cacheprovider qubes/tests/api_admin.py -k feature_check

--- arm 1: fix + test (worktree as edited)
losetup: /tmp/tmp.TJbNnP5icx: failed to set up loop device: No such file or directory
9 passed, 296 deselected, 1 warning in 1.12s
--- arm 2: fix reverted (qubes/api/admin.py from main 54618967), test kept
losetup: /tmp/tmp.yoqHsO32eM: failed to set up loop device: No such file or directory
E           AssertionError: ProtocolError not raised
qubes/tests/api_admin.py:2036: AssertionError
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_313_feature_checkwithtemplate_options
1 failed, 8 passed, 296 deselected, 1 warning in 1.26s
--- arm 3: fix again
losetup: /tmp/tmp.VuT8jJDdcP: failed to set up loop device: No such file or directory
9 passed, 296 deselected, 1 warning in 0.88s
--- mutation 1: 'active = False' changed to 'active = True' (must fail)
losetup: /tmp/tmp.teNQjNRK18: failed to set up loop device: No such file or directory
E           AssertionError: 'active' != 'deferred'
qubes/tests/api_admin.py:2035: AssertionError
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_313_feature_checkwithtemplate_options
1 failed, 8 passed, 296 deselected, 1 warning in 1.21s
--- mutation 2: the check accepts another word instead of 'deferred' (must fail)
losetup: /tmp/tmp.zmnSjf69zD: failed to set up loop device: No such file or directory
        This will raise :py:class:`ProtocolError` if the predicate is false.
>           raise ProtocolError(reason)
E           qubes.exc.ProtocolError: Option must match: deferred
qubes/api/__init__.py:355: ProtocolError
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_313_feature_checkwithtemplate_options
1 failed, 8 passed, 296 deselected, 1 warning in 1.33s
--- black -l80 --check on the two files
All done! ✨ 🍰 ✨
2 files would be left unchanged.
--- git diff --stat / numstat against main
 qubes/api/admin.py       |  7 +++++--
 qubes/tests/api_admin.py | 20 ++++++++++++++++++++
 2 files changed, 25 insertions(+), 2 deletions(-)
5	2	qubes/api/admin.py
20	0	qubes/tests/api_admin.py
```

```text
# CI's lint commands on the commit (tree f2dd29ee; the commit message was reworded afterwards, the tree is the same) and on main
===== arm new1017: fb193ce6759c2dc2a046c5f982c10a83102080ba dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
All done! ✨ 🍰 ✨
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
qubes/api/admin.py:1849: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
LINT-DONE new1017
===== arm main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
--- black, 26.12.0 (compiled: yes): black -l80 -v --diff --color --check --extend-exclude artifacts/ qubes
black exit=0
All done! ✨ 🍰 ✨
134 files would be left unchanged.
--- pylint 4.2.0: PYTHONPATH=test-packages:~/qubes-core-qrexec python3 -m pylint qubes
pylint exit=0
pylint messages: 0
Your code has been rated at 10.00/10
--- mypy 1.16.0 (compiled: no): mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
mypy exit=0
qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
LINT-DONE main

# Full unit suite, CI's command
# arm new1017: fb193ce6759c2dc2a046c5f982c10a83102080ba dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
15 failed, 1072 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 335.68s (0:05:35)
exit=1
# arm main: 54618967645f712a6cab3f412b29584d8a2a75d1 dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
19 failed, 1067 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 347.91s (0:05:47)
exit=1

# Test ids that fail in one run and not in the other (< main only, > commit only)
37d36
< FAILED qubes/tests/api_admin.py::TC_00_VMs::test_040_vm_propert_set_int
42,43d40
< FAILED qubes/tests/app.py::TC_90_Qubes::test_207_default_kernel
< FAILED qubes/tests/storage_file.py::TC_00_FilePool::test000_default_pool_dir
47a45
> FAILED qubes/tests/storage_file.py::TC_03_FilePool::test_004_usage
54,55d51
< FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_000_from_appvm
< FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_002_from_appvm_preload_use

# The six tests that differed between the full runs of main (14:40 UTC) and the PR 1017 commit (16:08 UTC), re-run alone.
# 2026-12-14T16:16:34Z; container f41-test; nothing else running in it.
# $ ./run-tests -q -p no:cacheprovider <the six test ids>
--- main (54618967), run 1
losetup: /tmp/tmp.lZbH4FhJ6t: failed to set up loop device: No such file or directory
6 passed, 1 warning in 0.71s--- main (54618967), run 2
losetup: /tmp/tmp.A3b5XSUSPX: failed to set up loop device: No such file or directory
6 passed, 1 warning in 0.85s--- new1017 (fb193ce6), run 1
losetup: /tmp/tmp.KBrzG2wXvZ: failed to set up loop device: No such file or directory
6 passed, 1 warning in 0.80s--- new1017 (fb193ce6), run 2
losetup: /tmp/tmp.BpDvhssl1T: failed to set up loop device: No such file or directory
6 passed, 1 warning in 0.61s
# Why they differed in the full runs:
# - main run: test_040_vm_propert_set_int failed in setUp with an inotify OSError (the host's inotify instance limit; this host runs many sessions), after setUp had started its patch of qubes_base_dir to /tmp/qubes-test-dir; tearDown doesn't run after a failed setUp, so the patch leaked into the four tests that then saw '/tmp/qubes-test-dir' where they expect '/var/lib/qubes'.
# - PR 1017 run: test_004_usage compares pool.usage with a statvfs() taken a moment later; the two differed by 4096 bytes (161459007488 != 161459011584) because the host's disk is written by other processes.
```

</details>

Fixes QubesOS/qubes-issues#11374

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
