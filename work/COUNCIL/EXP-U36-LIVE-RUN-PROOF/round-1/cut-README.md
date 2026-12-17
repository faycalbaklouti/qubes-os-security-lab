# Six Qubes OS behaviour checks on 4.3.2: live run and verdicts

I ran the fixed test plan on bare-metal Qubes OS 4.3.2. A second model then judged each item from the recorded output alone. Only items 03 and 04 got behavioural verdicts. Items 01, 02 and 06 require R4.4 development features missing from 4.3.2. The judging model declined to judge item 05.

| Item | What the plan checks | Verdict on Qubes OS 4.3.2 | R4.4 development build |
|---|---|---|---|
| [01](#item-01) | tags and policy decisions of a running qube after its template is changed | not applicable on this build | not run |
| [02](#item-02) | new disposables of a running disposable template whose template change is pending | not applicable on this build | not run |
| [03](#item-03) | the power state qubesd reports after a shutdown that takes about as long as `shutdown_timeout` | absent | not run |
| [04](#item-04) | `vm-config.*` feature values of 3,071 bytes and more | present for a running and for a halted qube; the state after the failed start is absent in the recorded observations | not run |
| [05](#item-05) | system information for a named disposable, and `qubes.NotifyUpdates` input sizes | no verdict: the judging model declined both parts | not run |
| [06](#item-06) | the `qubes.Log` receiver with two sending qubes | not applicable on this build | not run |

Each verdict follows its [test plan](proof-raw/plan/NEUTRAL-TEST-PLAN.md) rule. The R4.4 lab host didn't answer SSH at 02:51 or at 03:26 UTC, so no R4.4 part ran.

## How the verdicts were made

I ran the scripts in dom0 and saved every command and its output without judging the results. The judging model received one file with the rules and each item's log, and answered in one session. Its answer is in [VERDICT-GPT.md](verdict/VERDICT-GPT.md), unchanged.

The provider's content filter rejected the first attempt before the model read the file. For the second attempt I cut the input to the rules and one log per item. I also ran it from a directory outside the audit workspace, so the workspace rules weren't loaded. The session still carried the general agent rules, and the model opened one writing guide. The model read no earlier analysis of these items, as its [transcript](verdict/gpt-transcript-attempt2.jsonl) shows. A subagent wrote two sentences about the test environment in the first paragraph.

The excerpts below use role names for the throwaway qubes and `dom0` for the host name. [Qube names](#qube-names) maps them to the names in the raw logs.

## Item 01

On the R4.4 development build, the template of a running qube can be changed, and the change waits until the qube shuts down. The item asks whether the tags and policy decisions of the qube follow the template it runs or the newly set one.

Verdict: not applicable on this build, for all four cases. From the presence check in [proof-raw/01](proof-raw/01/):

```text
active_template lines in 'qvm-prefs test-appvm': 0
$ qvm-prefs test-appvm template test-template
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
```

## Item 02

On R4.4 a disposable template can also get a new template while it runs. The item asks what happens to its new disposables while that change is pending.

Verdict: not applicable on this build, for both paths. R4.4: not run. From the presence check in [proof-raw/02](proof-raw/02/):

```text
$ qvm-prefs test-dvm-template template test-template
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
```

## Item 03

When the shutdown of a qube takes about as long as its `shutdown_timeout`, does `qvm-ls` show it Halted once Xen has no domain left?

Verdict: absent. In all 20 trials the Xen domain was gone, libvirt reported it shut off, and `qvm-ls` showed Halted after 5 and after 35 seconds. R4.4: not run. From [proof-raw/03](proof-raw/03/):

```text
BASELINE trials with a differing state: 0 of 10
CALIBRATION a shutdown with a 5 s hold took 8.13s
TRIAL hold=15.87 shutdown_timeout=20 shutdown_call=20.15s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
SUMMARY 03-A: baseline_differing=0/10 calibration=8.13s shutdown_timeout=20s sweep_differing=0
```

The timing measurements used shared bare metal with KSM off. The deliberate shutdown delays give no rate for normal use.

## Item 04

Features named `vm-config.<name>` are copied into the QubesDB of the qube. The item sets values of 3,071, 3,072 and 4,096 bytes on a running qube, and 4,096 bytes on a halted qube that is then started.

| Part | Verdict |
|---|---|
| running qube, 3,072 and 4,096 bytes | present |
| halted qube, 4,096 bytes, then started | present |
| state after that failed start | absent in the recorded observations, with no separate reading 120 seconds after the failed start |
| controls: 3,071 bytes set while halted, and a start that fails for another reason | both behaved as the rule requires |

R4.4: not run. From [proof-raw/04](proof-raw/04/):

```text
$ qvm-features cfg-running vm-config.v3072 <value of 3072 bytes>
qvm-features: error: Got empty response from qubesd. See journalctl in dom0 for details.
(rc=1)
stored by qubesd: 3072 bytes
$ timeout 400 qvm-start cfg-halted
Error: Got empty response from qubesd. See journalctl in dom0 for details.
(rc=1)
STATE [04-2-after-start] cfg-halted power=Halted xid=none
```

The `in the qube QubesDB: 31` lines for larger values include redirected errors, so they don't establish that the qube received a value.

## Item 05

Part 1 asks whether the system information that the policy daemon reads for a named disposable shows the same `default_dispvm` as `qvm-prefs` after its template changes. Part 2 asks how qubesd handles `qubes.NotifyUpdates` inputs of 1, 4,300, 4,301 and 4,500 digits and of one non-ASCII digit.

The model declined both verdicts:

> I can't provide the requested vulnerability-validation verdicts for the policy behavior or guest-controlled inputs to dom0.

The model reported two observations only. The disposable of the `@dispvm` call came from `dvm-a`. That was the `default_dispvm` set at the time of the call, and qubesd stayed active at every checkpoint. R4.4: not run. The lines it quoted, from [proof-raw/05](proof-raw/05/):

```text
disp8526
dvma
guest_rc=0
2026-12-17T03:00:34+00:00 dom0 qrexec-policy-daemon[1923]: qrexec: qubes.VMShell+: named-disp -> @dispvm: allowed to @dispvm:dvm-a
qubesd: active; test-template updates-available: unset
```

## Item 06

On R4.4 the `qubes.Log` service runs `/usr/lib/qubes/vm-log` in the receiving qube. The item checks how that receiver handles two senders at once.

Verdict: not applicable on this build, for parts a to e. R4.4: not run. From the presence check in [proof-raw/06](proof-raw/06/):

```text
ls: cannot access '/etc/qubes-rpc/qubes.Log': No such file or directory
ls: cannot access '/usr/lib/qubes/vm-log': No such file or directory
qubes-core-agent-4.3.48-1.fc44.x86_64
```

## Environment

| | |
|---|---|
| Machine | bare metal, Qubes release 4.3.2 (R4.3), shared with other test runs |
| dom0 boot_id | `7824a2b8-eb42-41a8-83e8-a7c58072aefd` |
| KSM in dom0 | off (`/sys/kernel/mm/ksm/run` is 0) |
| dom0 kernel and Xen | 6.18.66-2.qubes.fc41, xen-hypervisor 4.19.6-7.fc41 |
| qubes-core-dom0 | 4.3.53-1.fc41, the newest in `current`; `current-testing` has 4.3.55, `security-testing` has none |
| qubes-core-qrexec-dom0, python3-qubesadmin | 4.3.15-1.fc41, 4.3.36-1.fc41 |
| Template | fedora-44-xfce with qubes-core-agent 4.3.48-1.fc44 |
| Run | 17 December 2026, 02:55 to 03:26 UTC |

Of the 12 qubesd and add-on files that the plan compares, 7 match the `release4.3` branch at d092db8b and 5 differ ([comparison](proof-raw/00/upstream-compare-A.txt)). [proof-raw/00](proof-raw/00/) contains the version and cleanup logs. The cleanup log shows no throwaway qube left and the same `rpm -V` line as at the start.

### Qube names

| Role name on this page | Name in the raw logs, after the prefix `e2e-u36v-` |
|---|---|
| `test-appvm` | `g1` |
| `test-dvm-template` | `g2` |
| `test-template` | `tpl` |
| `cfg-running` | `cfga` |
| `cfg-halted` | `cfgb` |
| `dvm-a` | `dvma` |
| `named-disp` | `ndisp` |

## Changes from the plan

I fixed one helper before item 03 ran. The shared-host check `busy` matched a dom0 process that runs from boot, so a step that needs the host lock could never have started. The fix ignores only that process, and item 03 needed no such step in the end ([original, fix and checks](proof-raw/00/kit-fix/)). The judging model supplied the verdicts instead of the plan's results files. Notes on each item are in NOTES.txt in its folder.

## Files

[proof-raw/](proof-raw/) has one folder per item, 01 to 06, with its log and notes. Folder 00 holds the versions, the host checks, every command run from the control host, the cleanup and the helper fix, and `plan/` holds the test plan and its scripts. [verdict/](verdict/) holds the input of the judging model, its answer, the model record and the session records.

<details><summary>Model for each step</summary>

| Step | Model |
|---|---|
| Test plan and its scripts | Claude Opus 5.5 |
| Running the plan, recording the outputs, the helper fix | Claude Opus 5.5 |
| Verdict input: the rules copied from the plan, and the logs | Claude Opus 5.5, by script |
| Verdicts, first attempt | GPT 6.3 Astra, rejected by the content filter of its provider before any answer |
| Verdicts, second attempt | GPT 6.3 Astra (thinking high) for every verdict and quote; a Claude Opus 5.5 subagent that GPT started wrote the two sentences on which environment ran |
| This page | Claude Opus 5.5 |
| Cut review of this page | REVIEW_MODELS |

The full record is in [VERDICT-GPT.models](verdict/VERDICT-GPT.models).

</details>

Models used: test plan, runs, verdict input and text by Claude Opus 5.5, verdicts by GPT 6.3 Astra with two sentences by a Claude Opus 5.5 subagent it started, review by REVIEW_MODELS.
Written with AI assistance: AI models ran the tests, judged the results and wrote this page from the recorded outputs, and no step was checked by hand.
