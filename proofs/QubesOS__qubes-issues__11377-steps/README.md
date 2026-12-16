# qubes-issues#11377: the steps of the issue, run as written

A qube loses qrexec when it calls a service whose name and argument together are longer than about 4 KiB. This folder holds one run of the steps from [QubesOS/qubes-issues#11377](https://github.com/QubesOS/qubes-issues/issues/11377) on stock Qubes OS 4.3.2, made on 14 Dec 2026.

## Result

| Step | Output |
|---|---|
| call with the argument `short` | `arglen=5`, `exit=0` |
| call with a 4500-byte argument | `Request refused`, `exit=126` |
| `qvm-run -p caller 'echo ok'` afterwards | fails: `connect /var/run/qubes/qrexec.caller: No such file or directory` |
| the same after restarting `caller` | `ok` |

The daemon log for `caller` ends with `Error while vchan recv params4(service_name), exiting`. No daemon process for that qube is left.

## What ran

The commands are the ones in the issue, run as the dom0 user in the order of `steps.txt`. `runsteps.sh` only prints each command before it runs it.

Two things in the run are not part of the steps:

- Each new qube got `qrexec_timeout 1800` before its first start, because qubes start slowly in this test system. The log marks that line as test system setup.
- After the steps, the qube was restarted to check that qrexec comes back (`after.log`).

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used by this test only. Memory merging (KSM) is on in the host. Nothing here depends on timing or memory.
- dom0: `qubes-core-qrexec-dom0` 4.3.15-1.fc41, `qubes-core-dom0` 4.3.53-1.fc41, Xen 4.19.6, kernel 6.18.64-1.qubes.fc41.
- Qubes: two new AppVMs on `fedora-44-xfce` with `qubes-core-qrexec-vm` 4.3.15-1.fc44.

## Not covered

- Commands sent from dom0 to a qube that are longer than 4 KiB. The agent reads them with one call as well, but this run didn't try that direction.
- The fix, [QubesOS/qubes-core-qrexec#261](https://github.com/QubesOS/qubes-core-qrexec/pull/261). Its own tests are linked from the pull request.

## Files

- `steps.txt`: the commands as in the issue, plus the one setup line (marked `#!setup`). `steps-after.txt`: the restart check.
- `runsteps.sh`: the runner.
- `run.log`: the commands and their output.
- `after.log`: the whole daemon log of `caller`, then the restart. The lines about a notification daemon in that log come from the test system, which has no desktop session in dom0.

Written with AI assistance.

<!-- models: QubesOS/qubes-issues#11377 -->
## Models used for each step of QubesOS/qubes-issues#11377

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon (attribution.json); the 14 Dec steps run in proof-for-publish/QubesOS__qubes-issues__11377-steps came from lane RESUBMIT-ISSUES-qi-4, whose proof README named Claude Fable 5.2 and whose PLAN.md names Claude Opus 5.5 as writer after a Fable refusal, so that run is Claude Fable 5.2 or Claude Opus 5.5 (not settled from records); the #261 bare-metal proof by Claude Opus 5.5 |
| review | earlier review: unknown (attribution.json); this lane's council: GPT 6.3 Astra (round 1 plan critic; round 2 cut and reader on body and title), GPT 6.3 Astra (round 3 cut and reader) |
| text | earlier: Claude Opus 5.5 and Gemini 4 Neon (attribution.json); this rewrite: Claude Opus 5.5 (prose_writer.py draft from FACTS.md; fact sheet, plan, restorations and wording fixes by Claude Opus 5.5 in this lane), cuts by GPT 6.3 Astra |
| kind judgement | unknown (original tag); kept unchanged by Claude Opus 5.5 in this lane, no SEC-KIND-XFAM verdict exists for this issue |
<!-- /models: QubesOS/qubes-issues#11377 -->
