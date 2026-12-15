A disposable keeps the GUI and audio tags of the system default when its disposable template uses another GUI or audio qube, or none. With sys-gui as the default GUI qube, such a disposable still carries `guivm-sys-gui`, and policy rules written for that tag can match it. With everything on dom0, as on a default installation, the extra tag names dom0.

The GUI and audio extensions set these tags on `domain-init`. A new disposable copies the properties of its disposable template afterwards with `clone_properties()`, which fires no `property-set` event. Both extensions now handle `clone-properties` and call the function that already sets the tag.

I tested it on Qubes OS 4.3.2 with `qubes-core-dom0` built from `main`, in three runs: without the commit, with it, and without it again ([test record](PROOF_URL)). The build used an earlier `main` whose two changed files are identical to the base of this branch. An ordinary qube, `test-gui`, stood in for a GUI domain, and one line of the form that the GUI domain setup ships stood in for its policy: `admin.vm.List * test-gui @tag:guivm-test-gui allow target=dom0`. The tags of the new disposables:

| Disposable template | System default | Without the commit | With the commit |
|---|---|---|---|
| GUI and audio on `test-gui` | dom0 | `audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui` | `audiovm-test-gui guivm-test-gui` |
| GUI on dom0 | GUI on `test-gui` | `audiovm-dom0 guivm-dom0 guivm-test-gui` | `audiovm-dom0 guivm-dom0` |
| no GUI qube | GUI on `test-gui` | `audiovm-dom0 guivm-test-gui` | `audiovm-dom0` |

In the last two rows, `test-gui` could read the disposable with `admin.vm.List` without the commit, and the call was refused with it. The test checks the tags and this one policy decision, not windows or sound. Qubes OS 4.3 has the same bug, and the commit cherry-picks onto `release4.3` without a conflict. The two new unit tests fail without the fix and pass with it on both branches. A disposable created with its own `guivm` still also gets the tag of its disposable template, because all tags of the template are copied afterwards. That path is unchanged.

<details><summary>Run 1: main without the commit, with the set-up and the normal-use checks</summary>

The package is built from `main` at `d6f47cb4`, where the two changed files are identical to the base of this branch. Each run ends with the normal-use checks ("must keep working").

```text
== 2026-12-14T17:45:26Z setup for the guivm/audiovm tag test; installed qubes-core-dom0-4.4.1-1.base.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
--- /etc/qubes/policy.d/30-test-guivm.policy
admin.vm.List  *  test-gui  @tag:guivm-test-gui  allow target=dom0
qubes-policy-lint rc=0
system defaults: default_guivm=dom0 default_audiovm=dom0; test-gui: guivm=dom0 state=Running
test-dvm: template_for_dispvms=True class=AppVM
[rc=0]
```

```text
== 2026-12-14T17:53:29Z arm: 1 of 3, base (main d6f47cb4, without the commit); installed qubes-core-dom0-4.4.1-1.base.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
16becaf73f4c7e42ded30e32bf082c49aa8b8f4805e9adfb6fa2cc09f12598bf  ext/gui.py
1462ef58e7056a8152a2870041f5fc0c40d2268cd88397efb52e29962baef94a  ext/audio.py
system defaults: default_guivm=dom0 default_audiovm=dom0
--- case 1: the system default guivm and audiovm are dom0; test-dvm uses test-gui for both
    test-dvm: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-test-gui guivm-test-gui 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp3329: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui 
--- case 2: the system default guivm and audiovm are dom0; test-dvm has none
    test-dvm: guivm=[] audiovm=[] tags: 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp4741: guivm=[] audiovm=[] tags: audiovm-dom0 guivm-dom0 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[] audiovm=[] tags: audiovm-dom0 guivm-dom0 
--- case 3: the system default guivm is test-gui; test-dvm is set to dom0
system defaults: default_guivm=test-gui default_audiovm=dom0
    test-dvm: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp4124: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp4124 admin.vm.List -> 0|disp4124 class=DispVM state=Halted uuid=19ddb2a5-6df3-4998-aa80-6ca074439432  [exit 0] (try 3)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> 0|test-named class=DispVM state=Halted uuid=4e43e3a7-ae1b-4dd5-bca8-351ef1e83ff0  [exit 0] (try 1)
--- case 4: the system default guivm is test-gui; test-dvm has no guivm
    test-dvm: guivm=[] audiovm=[dom0] tags: audiovm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp4351: guivm=[] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp4351 admin.vm.List -> 0|disp4351 class=DispVM state=Halted uuid=7057e9fb-318d-40a2-b3f4-a9766df1a18f  [exit 0] (try 1)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> 0|test-named class=DispVM state=Halted uuid=c7a7aa25-2838-441a-9298-09ae1e18bf43  [exit 0] (try 1)
--- must keep working
  a) test-dvm on the system default guivm (test-gui): its disposables belong to test-gui
    test-dvm: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp247: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp247 admin.vm.List -> 0|disp247 class=DispVM state=Halted uuid=51e62241-7491-472b-8c25-1a1f496b7286  [exit 0] (try 1)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> 0|test-named class=DispVM state=Halted uuid=041288a2-4367-461d-a7f9-0762b34f788f  [exit 0] (try 1)
  b) the system default guivm back on dom0, test-dvm on the defaults
system defaults: default_guivm=dom0 default_audiovm=dom0
    test-dvm: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp6401: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  c) qvm-run --dispvm=test-dvm -> ran-in-disp7465
  disposables left: []
qubesd journal, 'unhandled exception' lines since 2026-12-14 17:53:29: 0
[rc=0]
```

</details>

<details><summary>Run 2: the same with the commit</summary>

`cd7808ed` in this log is the commit of this branch before it was signed. Signing doesn't change its tree, `6481b6cf`.

```text
== 2026-12-14T17:56:13Z arm: 2 of 3, base plus commit cd7808ed; installed qubes-core-dom0-4.4.1-1.pr1014.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
0f324ec126b9cb7e1067dcb38e86cf419592fffbca1555f5dd1cf240a5e82ee4  ext/gui.py
d12ff9ff8beb72418ff1f7981c1e4554c9eb79ea39ccf4082c490a9901541c22  ext/audio.py
system defaults: default_guivm=dom0 default_audiovm=dom0
--- case 1: the system default guivm and audiovm are dom0; test-dvm uses test-gui for both
    test-dvm: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-test-gui guivm-test-gui 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp3960: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-test-gui guivm-test-gui 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-test-gui guivm-test-gui 
--- case 2: the system default guivm and audiovm are dom0; test-dvm has none
    test-dvm: guivm=[] audiovm=[] tags: 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp1211: guivm=[] audiovm=[] tags: 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[] audiovm=[] tags: 
--- case 3: the system default guivm is test-gui; test-dvm is set to dom0
system defaults: default_guivm=test-gui default_audiovm=dom0
    test-dvm: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp3149: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
    in test-gui: qrexec-client-vm disp3149 admin.vm.List -> Request refused  [exit 126] (try 3)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> Request refused  [exit 126] (try 1)
--- case 4: the system default guivm is test-gui; test-dvm has no guivm
    test-dvm: guivm=[] audiovm=[dom0] tags: audiovm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp9739: guivm=[] audiovm=[dom0] tags: audiovm-dom0 
    in test-gui: qrexec-client-vm disp9739 admin.vm.List -> Request refused  [exit 126] (try 1)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[] audiovm=[dom0] tags: audiovm-dom0 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> Request refused  [exit 126] (try 1)
--- must keep working
  a) test-dvm on the system default guivm (test-gui): its disposables belong to test-gui
    test-dvm: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp8957: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp8957 admin.vm.List -> 0|disp8957 class=DispVM state=Halted uuid=b0cab064-3b3b-43a5-873e-0232fc0ec90c  [exit 0] (try 1)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> 0|test-named class=DispVM state=Halted uuid=3e04d77a-3d6b-4dbc-97b7-66aa01ef9351  [exit 0] (try 1)
  b) the system default guivm back on dom0, test-dvm on the defaults
system defaults: default_guivm=dom0 default_audiovm=dom0
    test-dvm: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp2437: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  c) qvm-run --dispvm=test-dvm -> ran-in-disp126
  disposables left: []
qubesd journal, 'unhandled exception' lines since 2026-12-14 17:56:13: 0
[rc=0]
```

</details>

<details><summary>Run 3: without the commit again</summary>

```text
== 2026-12-14T18:01:39Z arm: 3 of 3, base (main d6f47cb4, without the commit) again; installed qubes-core-dom0-4.4.1-1.base.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
16becaf73f4c7e42ded30e32bf082c49aa8b8f4805e9adfb6fa2cc09f12598bf  ext/gui.py
1462ef58e7056a8152a2870041f5fc0c40d2268cd88397efb52e29962baef94a  ext/audio.py
system defaults: default_guivm=dom0 default_audiovm=dom0
--- case 1: the system default guivm and audiovm are dom0; test-dvm uses test-gui for both
    test-dvm: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-test-gui guivm-test-gui 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp3379: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[test-gui] audiovm=[test-gui] tags: audiovm-dom0 audiovm-test-gui guivm-dom0 guivm-test-gui 
--- case 2: the system default guivm and audiovm are dom0; test-dvm has none
    test-dvm: guivm=[] audiovm=[] tags: 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp5155: guivm=[] audiovm=[] tags: audiovm-dom0 guivm-dom0 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[] audiovm=[] tags: audiovm-dom0 guivm-dom0 
--- case 3: the system default guivm is test-gui; test-dvm is set to dom0
system defaults: default_guivm=test-gui default_audiovm=dom0
    test-dvm: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp8972: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp8972 admin.vm.List -> 0|disp8972 class=DispVM state=Halted uuid=d118de27-2b3b-41cf-8bb4-d23b1f9b5a60  [exit 0] (try 3)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> 0|test-named class=DispVM state=Halted uuid=01afb804-6b73-403c-9eac-683fbe775fe9  [exit 0] (try 1)
--- case 4: the system default guivm is test-gui; test-dvm has no guivm
    test-dvm: guivm=[] audiovm=[dom0] tags: audiovm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp6977: guivm=[] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp6977 admin.vm.List -> 0|disp6977 class=DispVM state=Halted uuid=75c492c9-f2c9-4e68-b470-7a725c8f5099  [exit 0] (try 1)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> 0|test-named class=DispVM state=Halted uuid=4aca1f3c-a752-47ca-855a-e6d9e215e1e9  [exit 0] (try 1)
--- must keep working
  a) test-dvm on the system default guivm (test-gui): its disposables belong to test-gui
    test-dvm: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp4272: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp4272 admin.vm.List -> 0|disp4272 class=DispVM state=Halted uuid=87936055-67c0-47a2-a78e-608e8cf7cde3  [exit 0] (try 1)
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[test-gui] audiovm=[dom0] tags: audiovm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm test-named admin.vm.List -> 0|test-named class=DispVM state=Halted uuid=8d80ff1c-64e8-4806-9e1d-e11f0f71f280  [exit 0] (try 1)
  b) the system default guivm back on dom0, test-dvm on the defaults
system defaults: default_guivm=dom0 default_audiovm=dom0
    test-dvm: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  unnamed disposable (admin.vm.CreateDisposable, the call behind qvm-run --dispvm):
    disp8368: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  named disposable (qvm-create --class DispVM --template test-dvm):
    test-named: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
  c) qvm-run --dispvm=test-dvm -> ran-in-disp1427
  disposables left: []
qubesd journal, 'unhandled exception' lines since 2026-12-14 18:01:39: 0
[rc=0]
```

</details>

<details><summary>Unit tests on main and on a release4.3 cherry-pick</summary>

`cd7808ed` is the commit of this branch before it was signed.

```text
# PR 1014 revision, unit arms. 2026-12-14T16:32:57Z; container f41-test (Fedora 41, Python 3.13.9, pytest 8.3.4)
# commit cd7808edd23591d342de2ca208d856d4c64628fe on main 54618967
# $ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -q -p no:cacheprovider qubes/tests/app.py -k 'test_120 or test_121 or test_112 or test_113 or test_114 or test_115'

--- arm 1: the commit (fix + tests)
losetup: /tmp/tmp.3ZDygxgO6n: failed to set up loop device: No such file or directory
6 passed, 56 deselected, 3 warnings in 0.83s

--- arm 2: qubes/ext/gui.py and qubes/ext/audio.py from main 54618967 (fix reverted), tests kept
losetup: /tmp/tmp.EN33gn4bbP: failed to set up loop device: No such file or directory
E               AssertionError: Items in the first set but not the second:
qubes/tests/app.py:1303: AssertionError
E               AssertionError: Items in the first set but not the second:
qubes/tests/app.py:1317: AssertionError
FAILED qubes/tests/app.py::TC_90_Qubes::test_120_dispvm_guivm_tags - Assertio...
FAILED qubes/tests/app.py::TC_90_Qubes::test_121_dispvm_audiovm_tags - Assert...
2 failed, 4 passed, 56 deselected, 3 warnings in 0.93s
--- arm 3: the commit again
status lines: 0losetup: /tmp/tmp.5YSr6y6g5u: failed to set up loop device: No such file or directory
6 passed, 56 deselected, 3 warnings in 1.03s
--- black -l80 --check on the three files
All done! ✨ 🍰 ✨
3 files would be left unchanged.
--- the project's unittest runner, which reports each subtest
# $ QUBES_TEST=1 PYTHONPATH=test-packages:<qubes-core-qrexec>:. python3 -m qubes.tests.run -v qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags
--- with the commit
qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags ... ok
qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags ... ok
Ran 2 tests in 0.270s
OK
--- gui.py and audio.py from main (fix reverted), tests kept
qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags ... started
qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags ... 
FAIL: qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags (guivm='dom0')
FAIL: qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags (guivm=None)
FAIL: qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags (audiovm='dom0')
FAIL: qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags (audiovm=None)
Ran 2 tests in 0.313s
FAILED (failures=4)
status lines after restore: 0
```

```text
# Commit cd7808ed cherry-picked onto release4.3 d092db8b (git cherry-pick -x --no-commit): the two new tests. 2026-12-14T20:06:31Z
# $ PYTHONPATH=test-packages:<qubes-core-qrexec> ./run-tests -v qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags
Auto-merging qubes/ext/gui.py
Auto-merging qubes/tests/app.py
cherry-pick rc=0; conflicts: 0
--- release4.3 with the cherry-pick
qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags ... started
qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags ... ok
Ran 2 tests in 0.334s
OK
--- release4.3 runtime files (fix reverted), tests kept
qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags ... started
qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags ... 
FAIL: qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags (guivm='dom0')
  File "/w/r43/qubes/tests/app.py", line 1065, in test_120_dispvm_guivm_tags
FAIL: qubes.tests.app/TC_90_Qubes/test_120_dispvm_guivm_tags (guivm=None)
  File "/w/r43/qubes/tests/app.py", line 1065, in test_120_dispvm_guivm_tags
FAIL: qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags (audiovm='dom0')
  File "/w/r43/qubes/tests/app.py", line 1079, in test_121_dispvm_audiovm_tags
FAIL: qubes.tests.app/TC_90_Qubes/test_121_dispvm_audiovm_tags (audiovm=None)
  File "/w/r43/qubes/tests/app.py", line 1079, in test_121_dispvm_audiovm_tags
Ran 2 tests in 0.277s
FAILED (failures=4)
worktree changes after reset: 0
```

</details>

<details><summary>CI's lint and the full unit suite on main and with the commit</summary>

The full suite fails in the same storage tests on both trees, which need loop devices, LVM or sudo in this container. The five tests that failed only on `main` passed when they ran again alone; that run is in `raw/ci.txt` of the test record.

```text
# CI's lint commands on the commit cd7808ed and on main
===== arm new1014: cd7808edd23591d342de2ca208d856d4c64628fe dirty=0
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
LINT-DONE new1014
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
# arm new1014: cd7808edd23591d342de2ca208d856d4c64628fe dirty=0
# Fedora release 41 (Forty One); Python 3.13.9; pytest 8.3.4
# $ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider
14 failed, 1074 passed, 126 skipped, 3 xfailed, 49 warnings, 36 errors in 289.14s (0:04:49)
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
54,55d50
< FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_000_from_appvm
< FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_002_from_appvm_preload_use
```

</details>

Fixes QubesOS/qubes-issues#11371

Models used: finding by unknown, verification by Claude Opus 5.5 and Claude Fable 5.2, patch by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
