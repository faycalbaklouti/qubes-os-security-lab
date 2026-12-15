<details><summary>Setup: the policy line and the caller script</summary>

```text
== 2026-12-14T17:45:26Z setup for the guivm/audiovm tag test; installed qubes-core-dom0-4.4.1-1.base.fc41.noarch; dom0 boot_id ab8a79d7-5106-4087-a919-95f8741d249d
--- /etc/qubes/policy.d/30-test-guivm.policy
admin.vm.List  *  test-gui  @tag:guivm-test-gui  allow target=dom0
qubes-policy-lint rc=0
system defaults: default_guivm=dom0 default_audiovm=dom0; test-gui: guivm=dom0 state=Running
test-dvm: template_for_dispvms=True class=AppVM
[rc=0]
```

</details>

<details><summary>Run 1: main d6f47cb4 without the commit</summary>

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

<details><summary>Run 2: the same with commit cd7808ed</summary>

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
