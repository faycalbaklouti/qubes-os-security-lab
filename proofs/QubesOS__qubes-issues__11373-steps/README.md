# qubes-issues#11373: the steps of the issue, run as written

dom0 keeps a qrexec connection to the clock qube open for every time request that the clock qube accepts but doesn't answer. This folder holds one run of the steps from [QubesOS/qubes-issues#11373](https://github.com/QubesOS/qubes-issues/issues/11373) on stock Qubes OS 4.3.2, made on 15 Dec 2026.

## Result

| Step | Output |
|---|---|
| five time requests from `caller`, each with a 60 s limit | all five print `exit=124` |
| connections from dom0 to `clock`, right after | 5 |
| the same, a minute later | 5 |

A check after the steps lists the five `qrexec-client` processes in dom0, each 119 or 120 s old.

## What ran

The commands are the ones in the issue, run as the dom0 user in the order of `steps.txt`. `runsteps.sh` prints each command and then runs it.

Two lines in the run are not part of the steps, and the log marks them:

- Each new qube got `qrexec_timeout 1800` before its first start, because qubes start slowly in this test system.
- The `ps` line after step 4 shows how old the connections are.

The clock qube was `sys-net` before the run and is `sys-net` again at the end, as the log shows.

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used only by these tests. Memory merging (KSM) is on in the host. Nothing here depends on memory or fine timing.
- dom0: `qubes-core-dom0` 4.3.53-1.fc41, `qubes-core-qrexec-dom0` 4.3.15-1.fc41, Xen 4.19.6.
- Qubes: two new AppVMs on the default template `fedora-44-xfce`, without a net qube.

## Not covered

- Running out of grant pages in dom0. The issue estimates when that happens, and this run doesn't get there.
- The fix, [QubesOS/qubes-core-admin#1016](https://github.com/QubesOS/qubes-core-admin/pull/1016).

## Files

- `steps.txt`: the commands as in the issue, plus the setup and check lines, which start with `#!`.
- `runsteps.sh`: the runner.
- `run.log`: the commands and their output.

Models used: finding by unknown, verification by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11373 -->
## Models used for each step of QubesOS/qubes-issues#11373

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (attribution) |
| verification | Claude Opus 5.5 (TR-issues unit tests and the 15 Dec run of the steps as written, attribution and the proof README) |
| review | earlier: unknown (attribution); this text: GPT 6.3 Astra (council rounds 1 to 3) |
| text | Claude Opus 5.5 (clean-context writer, prose_writer.py; writer.log model=claude-opus-5-5), cut-only edits by GPT 6.3 Astra (council rounds 2 and 3), fact sheet, plan and restorations by Claude Opus 5.5 (this lane; from round 3 on through the ai-gateway-anthropic route of the same model) |
| kind judgement | unchanged [bug:mid]; no kind-judge record (unknown in attribution) |
<!-- /models: QubesOS/qubes-issues#11373 -->
