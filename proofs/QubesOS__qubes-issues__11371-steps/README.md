# qubes-issues#11371: the steps of the issue, run as written

A disposable whose template uses another GUI qube and audio qube gets the tags for the default GUI and audio qube as well. This folder holds one run of the steps from [QubesOS/qubes-issues#11371](https://github.com/QubesOS/qubes-issues/issues/11371) on stock Qubes OS 4.3.2, made on 16 Dec 2026.

## Result

The system defaults were `dom0` for both the GUI qube and the audio qube. The template `test-dvm` used `gui-test` for both.

| Check on the disposable `test-disp` | Output |
|---|---|
| `qvm-prefs test-disp guivm` and `audiovm` | `gui-test` for both |
| `qvm-tags test-disp` | `audiovm-dom0`, `audiovm-gui-test`, `created-by-dom0`, `guivm-dom0`, `guivm-gui-test` |

The tags `guivm-dom0` and `audiovm-dom0` are the extra ones.

## What ran

`steps.sh` prints each command and then runs it, as the dom0 user. The commands are the ones in the issue. The steps never start any of the three qubes. The last command removes them, and the log shows that none remains.

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used only for tests. Memory merging (KSM) is on in the host. Nothing here depends on memory or timing.
- dom0: `qubes-core-dom0` 4.3.53-1.fc41, `qubes-core-admin-client` 4.3.36-1.fc41.

## Not covered

- Unnamed disposables and a template on the default GUI and audio qube. The end-to-end test of the fix, [QubesOS/qubes-core-admin#1014](https://github.com/QubesOS/qubes-core-admin/pull/1014), covers both: see [its proof page](../QubesOS__qubes-core-admin__1014/README.md).
- Whether GUI or audio routing changes. The run checks only the tags.

## Files

- `steps.sh`: the runner with the commands.
- `run.log`: the commands and their output.

Written with AI assistance: an AI model ran the steps and wrote this page, with nothing checked by hand.

<!-- models: QubesOS/qubes-issues#11371 -->
## Models used for each step of QubesOS/qubes-issues#11371

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution) |
| verification | Claude Opus 5.5 (attribution; the 16 Dec run of the steps on stock R4.3.2, qubes-core-dom0 4.3.53, by this lane) |
| review | earlier: unknown (attribution); this text: GPT 6.3 Astra (council rounds 1 to 4) |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py; writer.log model=claude-opus-5-5), cut-only edits by GPT 6.3 Astra (council rounds 2 to 4), fact sheet, plan and restorations by Claude Opus 5.5 (this lane); the earlier body it replaces was written by Claude Opus 5.5 and Gemini 4 Neon (attribution) |
| kind judgement | unchanged [bug:mid]; no kind-judge record (unknown in attribution) |
<!-- /models: QubesOS/qubes-issues#11371 -->
