### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53), also on `main`

### Brief summary

Named and unnamed disposables get both the template's and the system's tags when the template overrides the GUI or audio default.

### Steps to reproduce

Both defaults are dom0 (`qubes-prefs default_guivm`, `qubes-prefs default_audiovm`). No qube needs to start. In dom0:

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

The GUI extension initially tags the disposable with the default `guivm` ([GUI side](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/ext/gui.py#L61-L65)). For both GUI and audio, cloning the template's properties skips the property-set event that removes the old tag.

QubesOS/qubes-core-admin#1014 updates the tags when the properties are cloned. With the PR on bare-metal R4.3.2 dom0, disposables got only the template's tags, including both dom0 tags for a template using the defaults. [Before and after](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin__1014/README.md)

<details><summary>Steps run on R4.3.2, 16 Dec 2026</summary>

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

</details>

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
