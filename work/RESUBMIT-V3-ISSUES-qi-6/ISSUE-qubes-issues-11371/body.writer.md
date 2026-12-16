Title: Disposables get extra tags for the default GUI and audio qube [bug:mid]

[How to file a helpful issue](https://www.qubes-os.org/doc/issue-tracking/)

### Qubes OS release

R4.3 (`qubes-core-dom0` 4.3.53), also on `main`

### Brief summary

If a disposable template's GUI qube or audio qube is not the system default, a disposable created from it gets two extra tags, `guivm-<default>` and `audiovm-<default>`. It also gets the tags for its own GUI qube and audio qube. This happens for named disposables (`qvm-create --class DispVM`) and for unnamed ones (`qvm-run --dispvm`).

### Steps to reproduce

In the steps the defaults are guivm and audiovm = dom0 (`qubes-prefs default_guivm`, `qubes-prefs default_audiovm`). No qube needs to start. In dom0:

1. `qvm-create --class AppVM --label red --prop netvm= gui-test`
2. `qvm-create --class AppVM --label red --prop netvm= --prop template_for_dispvms=True test-dvm`
3. `qvm-prefs test-dvm guivm gui-test` and `qvm-prefs test-dvm audiovm gui-test`
4. `qvm-create --class DispVM --label red --template test-dvm test-disp`
5. `qvm-tags test-disp`

Afterwards: `qvm-remove -f test-disp test-dvm gui-test`

### Expected behavior

`test-disp` has `guivm-gui-test` and `audiovm-gui-test`, and no `guivm-dom0` or `audiovm-dom0`.

### Actual behavior

`test-disp` also has `guivm-dom0` and `audiovm-dom0`, even though its `guivm` and `audiovm` are both `gui-test`.

### Additional information

When the disposable is initialized, its `guivm` is still the default, so the GUI extension adds the tag for the default ([GUI side](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/ext/gui.py#L61-L65)). After that the template's properties are copied. The copy doesn't fire the property-set event that would remove the old tag. The audio extension works the same way.

QubesOS/qubes-core-admin#1014 updates the tags when the properties are cloned. I tested it on a bare-metal R4.3.2 dom0. With the PR, the same disposables got only the template's tags. A template on the defaults still gave `audiovm-dom0` and `guivm-dom0`. [Before and after](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin__1014/README.md)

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

Full log: PROOF_URL

</details>

Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
