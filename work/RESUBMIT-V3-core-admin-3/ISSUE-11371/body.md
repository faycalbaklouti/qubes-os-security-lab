### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53), also on `main`

### Brief summary

A compromised system default GUI qube (opt-in) can read the class, state and UUID of a disposable whose template uses dom0's GUI. The GUI qube calls `admin.vm.List` on it under the [rule shipped with the GUI domain setup](https://github.com/QubesOS/qubes-mgmt-salt-dom0-virtual-machines/blob/e0836d5424d984fa4e3ba69509889efd44bb7dfe/qvm/template-gui.jinja#L40), because the disposable still carries the default's `guivm-<name>` tag. Tested on R4.3.2 with an ordinary qube in that role and only that rule.

Named and unnamed disposables get both the template's and the system's tags when the template overrides the GUI or audio default.

### Steps to reproduce

For the tag test alone, both defaults are dom0 (`qubes-prefs default_guivm`, `qubes-prefs default_audiovm`). No qube needs to start. In dom0:

1. `qvm-create --class AppVM --label red --prop netvm= gui-test`
2. `qvm-create --class AppVM --label red --prop netvm= --prop template_for_dispvms=True test-dvm`
3. `qvm-prefs test-dvm guivm gui-test` and `qvm-prefs test-dvm audiovm gui-test`
4. `qvm-create --class DispVM --label red --template test-dvm test-disp`
5. `qvm-tags test-disp`

Afterwards: `qvm-remove -f test-disp test-dvm gui-test`

### Expected behavior

`test-disp` has `guivm-gui-test` and `audiovm-gui-test` but neither dom0 tag.

### Actual behavior

`test-disp` also has `guivm-dom0` and `audiovm-dom0`, although both its GUI and audio qube are `gui-test`.

### Additional information

The GUI extension initially tags the disposable with the default `guivm` ([GUI side](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/ext/gui.py#L61-L65)). Cloning the GUI and audio properties skips the property-set event that removes the old tag.

QubesOS/qubes-core-admin#1014 updates the tags when the properties are cloned. With the PR on bare-metal R4.3.2 dom0, disposables got only the template's tags, including both dom0 tags for a template using the defaults. [Before and after](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin__1014/README.md)

The policy test used an ordinary qube as the system GUI default, added its shipped rule and set the template's GUI and audio to dom0. On R4.3.2 dom0, the test used packages built from `main` with and without the PR. With the PR, the call was refused. [Setup and logs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/QubesOS__qubes-core-admin__1014-r2/README.md)

<details><summary>Runs on R4.3.2</summary>

The steps above on stock `qubes-core-dom0` 4.3.53, 16 Dec 2026:

```
$ qvm-create --class DispVM --label red --template test-dvm test-disp
$ qvm-prefs test-disp guivm
gui-test
$ qvm-prefs test-disp audiovm
gui-test
$ qvm-tags test-disp
audiovm-dom0
audiovm-gui-test
created-by-dom0
guivm-dom0
guivm-gui-test
```

Full log: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f9fb09541693f57f166ac9d10efecb26b33e73de/proofs/QubesOS__qubes-issues__11371-steps/README.md

The policy test, 14 Dec 2026, without the PR:

```
    disp4124: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 guivm-test-gui 
    in test-gui: qrexec-client-vm disp4124 admin.vm.List -> 0|disp4124 class=DispVM state=Halted uuid=19ddb2a5-6df3-4998-aa80-6ca074439432  [exit 0] (try 3)
```

With the PR:

```
    disp3149: guivm=[dom0] audiovm=[dom0] tags: audiovm-dom0 guivm-dom0 
    in test-gui: qrexec-client-vm disp3149 admin.vm.List -> Request refused  [exit 126] (try 3)
```

</details>

Written with AI assistance: AI models found the bug, ran the steps and the policy test on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
