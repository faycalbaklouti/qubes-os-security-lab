# qubes-issues#11377: the issue's steps, run as written

A qube loses qrexec after it calls a service whose name and argument together are longer than about 4 KiB. This folder holds one run of the steps from [QubesOS/qubes-issues#11377](https://github.com/QubesOS/qubes-issues/issues/11377) on stock Qubes OS 4.3.2, made on 16 Dec 2026.

## Result

| Step | Output |
|---|---|
| 3, call with the argument `short` | `arglen=5`, `exit=0` |
| 3, call with a 4500-byte argument | `Request refused`, `exit=126` |
| 4, `qvm-run -p caller 'echo ok'` | fails with exit status 125: `connect /var/run/qubes/qrexec.caller: No such file or directory` |
| the same after restarting `caller` | `ok` |

Right after step 4, the last line of the daemon log for `caller` was:

```
2026-12-16 07:22:49.229 qrexec-daemon[3700791]: qrexec-daemon.c:184:handle_vchan_error: Error while vchan recv params4(service_name), exiting
```

The daemon's socket `/var/run/qubes/qrexec.caller` was gone. Two other `qrexec-daemon` processes for `caller` were still listed. Both had parent PID 1 and had started at 07:22:41 and 07:22:42, before the daemon exited at 07:22:49. With the socket gone, `qvm-run` to `caller` kept failing until the qube restarted.

## What ran

The runner script runs the steps and then the checks as the dom0 user. It prints each command before its output. `steps.txt` holds the four steps exactly as the issue gives them, with no setup line. `checks.txt` holds the checks above and the workaround from the issue, which is to restart the qube. Afterwards a cleanup script removed both qubes and the test policy.

## Environment

- Bare-metal Qubes OS 4.3.2 (R4.3). Memory merging is off in dom0: `/sys/kernel/mm/ksm/run` is 0. Nothing here depends on timing or memory.
- dom0: `qubes-core-qrexec-dom0` 4.3.15-1.fc41, `qubes-core-dom0` 4.3.53-1.fc41, Xen 4.19.6, kernel 6.18.64-1.qubes.fc41.
- Qubes: two new AppVMs on the default `fedora-44-xfce` template, with `qubes-core-qrexec-vm` 4.3.15-1.fc44.

## Not covered here

- The fix, [QubesOS/qubes-core-qrexec#261](https://github.com/QubesOS/qubes-core-qrexec/pull/261). Its proof page also shows that long commands sent from dom0 to a qube (5 KB to 60 KB) work on stock 4.3.15: [proofs/QubesOS__qubes-core-qrexec__261](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/1b96483ac18989f83545404d617f3af9ecfe4633/proofs/QubesOS__qubes-core-qrexec__261/README.md).

## Files

- `steps.txt`, `checks.txt`: the commands.
- The scripts: `run.sh` starts the run, the other two are the runner and the cleanup.
- `run.log`: the steps and their output. `checks.log`: the checks and the restart.

Written with AI assistance: an AI agent ran these steps on a test system and wrote this page, and no person checked them by hand.

<!-- models: QubesOS/qubes-issues#11377 -->
## Models used for each step of QubesOS/qubes-issues#11377

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5, Claude Fable 5.2 and Gemini 4 Carbon (attribution.json, earlier checks); the issue's steps re-run on 16 Dec on bare-metal Qubes OS 4.3.2 by Claude Opus 5.5 in lane RESUBMIT-V3-ISSUES-qi-10 (this proof); the #261 bare-metal proof by Claude Opus 5.5 |
| review | earlier review: unknown (attribution.json); this lane's council: GPT 6.3 Astra (round 1 plan critic; round 2 cut and reader on body and title), GPT 6.3 Astra (round 3 cut and reader) |
| text | earlier: Claude Opus 5.5 and Gemini 4 Neon (attribution.json); this rewrite: Claude Opus 5.5 (prose_writer.py draft from FACTS.md; fact sheet, plan, restorations and wording fixes by Claude Opus 5.5 in this lane), cuts by GPT 6.3 Astra; proof README and the 16 Dec trace-line update by Claude Opus 5.5 in lane RESUBMIT-V3-ISSUES-qi-10 |
| kind judgement | unknown (original tag); kept unchanged by Claude Opus 5.5 in this lane, no SEC-KIND-XFAM verdict exists for this issue |
<!-- /models: QubesOS/qubes-issues#11377 -->
