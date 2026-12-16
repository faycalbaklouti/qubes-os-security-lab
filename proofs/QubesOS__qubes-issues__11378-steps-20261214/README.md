# qubes-issues#11378: the steps, run on 14 Dec 2026

The qrexec policy daemon stops loading the policy, and refuses calls, after a qube registers an argument for a service name with a plus sign. This folder holds one run of the steps of [QubesOS/qubes-issues#11378](https://github.com/QubesOS/qubes-issues/issues/11378) as written, in dom0 of a Qubes OS 4.3.2 test install.

## Result

| Step | Output |
|---|---|
| 3: register `KEY1` for `test.Service` | `exit=0`; the new file is `-rw------- user:user` |
| 5: call `qubes.GetDate`, then register `KEY2` for `test.Service+x` | the date and `exit=0`; the registration gives `exit=0` and adds `test.Service+x +KEY2 frontend backend allow` |
| 6: call `qubes.GetDate` again | `Request refused`, `exit=126` |
| after removing both policy files | the date and `exit=0` |

For `qubes.GetDate` and for `qubes.Notifications`, the policy daemon logs that it can't load the policy, because line 2 of the file names a service with an invalid character:

```
error loading policy: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
```
 The policy files that packages install on the same system have mode 664 or 644 (`policy-file-modes.txt`).

## What ran

The commands of the issue ran as the dom0 user, in the order of `steps.txt`. `runsteps.sh` prints each command and then runs it. After step 6 the log shows the last lines of the policy daemon's journal and of `policy-register.log`, and a parse of the whole policy. The recovery is in `steps-after.txt` and `after.log`. Each new qube got `qrexec_timeout 1800` before its first start, because qubes start slowly on this test system. The log marks that line as setup.

## Environment

- Qubes OS 4.3.2 (R4.3) in a virtual machine under KVM, used only for tests. KSM is on in the host. Nothing here depends on memory or timing.
- dom0: `qubes-core-qrexec-dom0` 4.3.15-1.fc41, `qubes-core-dom0` 4.3.53-1.fc41, Xen 4.19.6.
- Two new AppVMs on the default template `fedora-44-xfce`.

## Not covered

- The default policy, which doesn't allow `policy.RegisterArgument`: the steps add their own rule first.
- Removing only the bad line instead of the whole file.
- The fix, [QubesOS/qubes-core-qrexec#262](https://github.com/QubesOS/qubes-core-qrexec/pull/262), which has its own test record.

## Files

- `steps.txt`, `steps-after.txt`: the commands, plus the setup line.
- `runsteps.sh`: the runner.
- `run.log`, `after.log`: the commands and their output.
- `policy-file-modes.txt`: the modes of the packaged policy files.

Written with AI assistance: AI models ran these steps on a Qubes OS 4.3.2 test install and wrote this page, and nobody checked it by hand.

<!-- models: QubesOS/qubes-issues#11378 -->
## Models used for each step of QubesOS/qubes-issues#11378

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 (container and bare-metal runs; live test of the fix PR #262), Claude Fable 5.2 and Gemini 4 Carbon (advisory review); the 14 Dec run of the issue steps: Claude Fable 5.2 and Claude Opus 5.5 (per that run's proof README) |
| review | earlier review Claude Opus 5.5 (JQ7-QIfix); earlier rework council (RESUBMIT-ISSUES-qi-4): GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon; this council: GPT 6.3 Astra (round 1 plan critique; rounds 2 and 3 cut and reader) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, then this lane taking the council cuts); title wording Claude Opus 5.5, cut by GPT 6.3 Astra |
| kind judgement | Claude Opus 5.5 (kind left at bug by SEC-KIND-XFAM; DoS under a non-default rule) |
<!-- /models: QubesOS/qubes-issues#11378 -->
