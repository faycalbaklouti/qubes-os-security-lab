# Facts: QubesOS/qubes-issues#11371 (in-place edit of our open issue)

Template: Bug report (Markdown template), the six headings exactly. Kind and priority stay `[bug:mid]`. No security-grounds paragraph (bug), and no claim about what the extra tags allow beyond the policy match below.
New title (no component prefix, no code class name): Disposables get extra tags for the default GUI and audio qube [bug:mid]

## What the user sees
- When a disposable template's GUI qube (`guivm`) or audio qube (`audiovm`) differs from the system default, a disposable created from it carries the `guivm-<default>` and `audiovm-<default>` tags as well as the tags for its own GUI and audio qube.
- Who hits it: users with a disposable template whose GUI or audio qube is not the system default; named disposables (`qvm-create --class DispVM`) and unnamed ones (`admin.vm.CreateDisposable`, used by `qvm-run --dispvm`) both, per the #1014 proof. A preloaded disposable of a template with an empty `audiovm` also got `audiovm-dom0` on stock 4.3.53 (trace 41).

## Steps (run exactly as written on stock R4.3.2, `qubes-core-dom0` 4.3.53, defaults guivm=dom0 audiovm=dom0 (`qubes-prefs default_guivm`, `qubes-prefs default_audiovm`), 16 Dec 2026; no qube needs to start)
In dom0:
1. `qvm-create --class AppVM --label red --prop netvm= gui-test`
2. `qvm-create --class AppVM --label red --prop netvm= --prop template_for_dispvms=True test-dvm`
3. `qvm-prefs test-dvm guivm gui-test` and `qvm-prefs test-dvm audiovm gui-test`
4. `qvm-create --class DispVM --label red --template test-dvm test-disp`
5. `qvm-tags test-disp`
Afterwards: `qvm-remove -f test-disp test-dvm gui-test`

## Expected / Actual (observations)
- Expected: `test-disp` has `guivm-gui-test` and `audiovm-gui-test`, and no `guivm-dom0` or `audiovm-dom0`. (This is what a disposable from a template on the default GUI and audio qube gets for its own qubes, and what the PR produces: #1014 proof, "PR head" column.)
- Actual (`qvm-prefs test-disp guivm` and `audiovm` both print `gui-test`), `qvm-tags test-disp`:
  ```
  audiovm-dom0
  audiovm-gui-test
  created-by-dom0
  guivm-dom0
  guivm-gui-test
  ```

## Cause (one permalink)
- When the disposable is initialized, its `guivm` is still the default, and the GUI extension adds that tag: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/ext/gui.py#L61-L65 (v4.3.53). Copying the template's properties afterwards doesn't fire the property-set event that removes the old tag (the comment in the #1014 diff says so). The audio extension works the same way.

## Fix
- Our open PR QubesOS/qubes-core-admin#1014 updates the tags when the properties are cloned. It carries the explanation. On a bare-metal R4.3.2 dom0 with the PR, the same disposables got only the template's tags, and a template on the defaults still gave `audiovm-dom0 guivm-dom0`.

## Releases
- R4.3 (`qubes-core-dom0` 4.3.53); also on `main` (the #1014 proof's "main" column).

## Proof
- Steps run: PROOF_URL (new folder proofs/QubesOS__qubes-issues__11371-steps, published by the judge).
- Before/after with the PR: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/127a77bc616c44d83c73d38261f23b9028e1f06e/proofs/QubesOS__qubes-core-admin__1014/README.md

## Notes for the writer
- Our PR is open, so the issue stays short and points to it.
- Release line: R4.3 (`qubes-core-dom0` 4.3.53)
- One plain fold under Additional information with the run's decisive lines, verbatim:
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
  followed by a link to the steps folder (PROOF_URL) for the whole log.
- Label the gui.py permalink as the GUI side; say the audio extension works the same way.
- Say the defaults in the steps (guivm and audiovm are dom0) so the reader sees which tags are extra.
- No workaround: none was tested.
- Don't mention anyone; this issue is already open.
- Last line, exactly: Written with AI assistance: AI models found the bug, ran the steps on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.
