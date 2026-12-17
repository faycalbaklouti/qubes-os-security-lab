# Six Qubes OS behaviour checks on 4.3.2 and the R4.4 development build: live runs and verdicts

I ran a fixed test plan for six Qubes OS behaviours on bare-metal Qubes OS 4.3.2 and on the R4.4 development build. Then a second AI model judged each item from the recorded output alone. It comes from a different vendor than the model that ran the tests. On 4.3.2 it found item 03 absent and the two main parts of item 04 present. Items 01, 02 and 06 need features that 4.3.2 lacks. On R4.4 it found items 01 and 02 present, and item 06 got mixed results across its five parts. For item 05 it picked the plan's present case on both releases.

| Item | What the plan checks | Qubes OS 4.3.2 | R4.4 development build |
|---|---|---|---|
| [01](#item-01) | tags and policy decisions of a running qube after its template is changed | not applicable on this build | present in all four cases |
| [02](#item-02) | new disposables of a running disposable template whose template change is pending | not applicable on this build | present on both paths |
| [03](#item-03) | the power state qubesd reports after a shutdown that takes about as long as `shutdown_timeout` | absent | not run |
| [04](#item-04) | `vm-config.*` feature values of 3,071 bytes and more | present for a running and for a halted qube; the state after the failed start is absent in the recorded observations | not run |
| [05](#item-05) | system information for a named disposable, and `qubes.NotifyUpdates` input sizes | both parts fit the present case | both parts fit the present case |
| [06](#item-06) | the `qubes.Log` receiver with two sending qubes | not applicable on this build | (a) absent, (b) present, (c) inconclusive, (d) present, (e) a relative path writes to `/home/user` |

Each verdict follows its [test plan](proof-raw/plan/NEUTRAL-TEST-PLAN.md) rule. The R4.4 run covered items 01, 02 and 06, which needed features missing from the tested 4.3.2 build, and item 05.

## How the verdicts were made

I ran the scripts in dom0 and saved every command and its output without judging the results. For each release, one session of the judging model received the decision rules and the logs in one file and answered once. Its answers are unchanged in [VERDICT-GPT.md](verdict/VERDICT-GPT.md) for 4.3.2 and in [VERDICT-GPT-B.md](verdict/B/VERDICT-GPT-B.md) for R4.4.

The R4.4 session ran without project instructions, skills or extensions, and its only tool read files. Its [transcript](verdict/B/gpt-transcript-B.jsonl) shows four reads of its [input](verdict/B/gpt-input-B.md) and nothing else. That input put numbered functional questions in place of item 05's decision rule, because the model had declined the rule-based verdict for item 05 in the first session. The second session answered them for both releases. Its answer file says "not run" for items 01, 02 and 06 on 4.3.2, because its input held no 4.3.2 logs for them. The 4.3.2 verdicts on this page come from the first answer file.

The excerpts use role names for throwaway qubes. [Qube names](#qube-names) maps them to the names in the raw logs.

## Item 01

On R4.4, a running qube's template change takes effect at shutdown. Do the qube's tags and policy decisions follow its running template or the newly set one?

On R4.4 the verdict is present in all four cases. Each case compares the first change with the step before it:

| Case | Steps compared | What changed while the qube kept running |
|---|---|---|
| A, Whonix-Workstation qube to Fedora | A1 to A2, and A6 to A7 | Whonix tags removed; `qubes.GetDate` changes from deny to allow |
| B, Fedora qube to Whonix-Workstation | B1 to B2 | Whonix tags added; `sdwdate-gui.ConnectCheck` changes from deny to allow |
| K, Fedora qube to a Debian clone with the `kicksecure` feature, and back | K1 to K2, and K4 to K5 | `sdwdate-gui-client` added, then removed; `sdwdate-gui.ConnectCheck` follows it |
| N, named disposable to a Fedora disposable template | N1 to N2 | Whonix tags removed; `qubes.GetDate` changes from deny to allow |

The verdict notes one limit: A6 and A7 have no fresh reading of the running system, so for that pair it couldn't check the identity condition. A1 to A2 meets it for case A. From [proof-raw/01](proof-raw/01/), case A:

```text
STATE [A1] whonix-appvm power=Running xid=6
    prefs: active_template          D  whonix-workstation-18
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client
POLICY qubes.GetDate whonix-appvm -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
STATE [A2] whonix-appvm power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: template                 -  fedora-44-xfce
    tags: audiovm-dom0 guivm-dom0
aa871966-0e1b-4883-b272-6d560227825f
qubes_dom0/vm-whonix-workstation-18-root
POLICY qubes.GetDate whonix-appvm -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
2026-12-17T16:26:03+00:00
guest_rc=0
```

The boot ID and the root volume above are the same at A1. The model also reported what the plan asks for without a verdict. At A4, after the qubesd restart, the Whonix tags and decisions came back while the change was still pending. They stayed at A5, after the second change, and at A6, after the change back. At A8, after the shutdown, the Whonix tags were gone, and at A9, after the next start, the decisions matched those of A2 and A7. In case B the feature `gui-events-max-delay` was set to 100 at B2, B3 and B4. The allowed `whonix.NewStatus` calls all ended with exit status 127. The allowed `sdwdate-gui.Connect` calls returned 0 with no output.

While the change was pending, a call from the qube to another qube brought up the confirmation dialog (step A3). I closed it with Escape, and the call ended with `Request refused` and `guest_rc=126`. The full lab screen during that step:

![The R4.4 dom0 screen during step A3: the "Operation execution" dialog for qubes.OpenURL from the case A qube, next to notifications of denied sdwdate-gui.ConnectCheck calls](proof-raw/01/01-A3-dialog.png)

On 4.3.2 the verdict is not applicable on this build, for all four cases. From the presence check in [proof-raw/01](proof-raw/01/):

```text
active_template lines in 'qvm-prefs test-appvm': 0
$ qvm-prefs test-appvm template test-template
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
```

## Item 02

On R4.4, what happens to new disposables while a running disposable template's own template change is pending?

On R4.4 the verdict is present on both paths. In path 1 dom0 asked for a new disposable, which failed to start, so no system identified itself. In path 2 a waiting preloaded disposable served the call, and qubesd created a replacement. In both paths the new disposable was stored with an `active_template` that names a TemplateVM, and the next qubesd restart failed until the recovery script removed it. From [proof-raw/02](proof-raw/02/), path 1:

```text
@dispvm:dvm-template-1: Got empty response from qubesd. See journalctl in dom0 for details.
XML /var/lib/qubes/qubes.xml: DispVM disp3642 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
QUBESD_AFTER_RESTART [P1-4]: failed; Result=exit-code NRestarts=5 ActiveState=failed
2026-12-17T16:34:35+00:00 dom0 qubesd[18405]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
```

Path 2, where the preloaded `disp3740` answered the call and `disp1964` is its replacement:

```text
ID=fedora
guest_rc=0
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Using preloaded qube
XML /var/lib/qubes/qubes.xml: DispVM disp1964 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
QUBESD_AFTER_RESTART [P2-4]: failed; Result=exit-code NRestarts=5 ActiveState=failed
```

Each recovery log shows `qubesd after: active`, and the final cleanup restart ended active.

On 4.3.2 the verdict is not applicable on this build, for both paths. From the presence check in [proof-raw/02](proof-raw/02/):

```text
$ qvm-prefs test-dvm-template template test-template
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
```

## Item 03

When shutdown takes about `shutdown_timeout`, does `qvm-ls` show Halted once the Xen domain is gone?

On 4.3.2 the verdict is absent. In all 20 trials the Xen domain was gone, libvirt reported it shut off, and `qvm-ls` showed Halted after 5 and after 35 seconds. From [proof-raw/03](proof-raw/03/):

```text
BASELINE trials with a differing state: 0 of 10
CALIBRATION a shutdown with a 5 s hold took 8.13s
TRIAL hold=15.87 shutdown_timeout=20 shutdown_call=20.15s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
SUMMARY 03-A: baseline_differing=0/10 calibration=8.13s shutdown_timeout=20s sweep_differing=0
```

The timing measurements used shared bare metal with KSM off. The deliberate shutdown delays give no rate for normal use.

## Item 04

Features named `vm-config.<name>` are copied into the QubesDB of the qube. The item sets values of 3,071, 3,072 and 4,096 bytes on a running qube, and 4,096 bytes on a halted qube that is then started.

| Part, on 4.3.2 | Verdict |
|---|---|
| running qube, 3,072 and 4,096 bytes | present |
| halted qube, 4,096 bytes, then started | present |
| state after that failed start | absent in the recorded observations, with no separate reading 120 seconds after the failed start |
| controls: 3,071 bytes set while halted, and a start that fails for another reason | both behaved as the rule requires |

From [proof-raw/04](proof-raw/04/):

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

The verdict also notes that for larger values, `in the qube QubesDB: 31` includes redirected errors and doesn't establish that the qube received a value.

## Item 05

Part 1 asks whether the system information that the policy daemon reads for a named disposable shows the same `default_dispvm` as `qvm-prefs` after its template changes. Part 2 asks how qubesd handles `qubes.NotifyUpdates` inputs of 1, 4,300, 4,301 and 4,500 digits and of one non-ASCII digit.

The second session answered numbered questions for both releases, and for each part it picked description (i), the plan's present case. The first answer file has no verdict for this item, because the model declined it there.

Part 1 gave the same result on both releases. After each template change of the halted named disposable, at C1 and C3, the system information and both policy targets kept the previous disposable template. They agreed with `qvm-prefs` again at C2, after an unrelated tag change, and at C4, after the start. The named disposable's call to a new disposable after C4 got one from `dvm-a`, which was its `default_dispvm` at that time. From [proof-raw/05](proof-raw/05/), the R4.4 log at C1:

```text
qvm-prefs: template=dvm-c default_dispvm=dvm-c
SYSINFO named-disp: type=DispVM default_dispvm=dvm-a template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
POLICY qubes.VMShell named-disp -> @dispvm: allow target=@dispvm:dvm-a [/etc/qubes/policy.d/90-default.policy:102]
```

In part 2, qubesd stayed active after every input on both releases:

| Input | Qubes OS 4.3.2 | R4.4 development build |
|---|---|---|
| `1` and 4,300 digits | `guest_rc=0`, `updates-available` set | `guest_rc=0`, `updates-available` set |
| 4,301 and 4,500 digits | `guest_rc=1`, unhandled `ValueError` in the qubesd journal | `guest_rc=1`, unhandled `ValueError` in the qubesd journal |
| one non-ASCII digit | `guest_rc=1`, permission denied warning | `guest_rc=2`, `ProtocolError('Update count is not a digit')` with a traceback |

From the R4.4 log:

```text
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; test-template updates-available: unset
```

## Item 06

On R4.4 the `qubes.Log` service runs `/usr/lib/qubes/vm-log` in the receiving qube. How does it handle two simultaneous senders?

The shipped policy has no `qubes.Log` rule and refused the probe call, so the test added a policy file for the two senders and removed it afterwards. On R4.4:

| Part | Verdict | Decisive observation |
|---|---|---|
| (a) both senders write to one file at once | absent | in each of 3 runs, 3,001 and 301 `OK` replies, 3,300 lines each starting with one sender's name, and no second-sender record inside a first-sender line |
| (b) file on a full filesystem | present | both senders got `OK` for every line with `guest_rc=0`, the file stayed at 0 bytes, and the journal had none of the lines; after space was freed the control line was stored |
| (c) journal, one sender floods while the other sends 150 lines | inconclusive | the single-sender control also stored 0 of 150 lines with the default settings, which neither the present nor the absent rule allows |
| (d) priority-0 line during a root console login | present | the console showed a `Broadcast message from systemd-journald` with the line |
| (e) relative `file://` path | `/home/user/relative.log` | no file at `/relative.log` |

For (c), [proof-raw/06](proof-raw/06/) holds these counts, and the model noted that no `Suppressed` lines appeared:

| Run, journald settings | Lines stored, first sender | Lines stored, second sender |
|---|---|---|
| both senders, default | 35,000 of 200,000 | 0 of 150 |
| second sender alone, default | none sent | 0 of 150 |
| both senders, rate limiting off | 200,000 of 200,000 | 150 of 150 |

For (d), the receiver's console showed:

```text
Broadcast message from systemd-journald@log-receiver (Thu 2026-12-17 16:50:04 UTC):

qubes.Log(sender-1)[2244]: <0>e2e-u36v priority 0 test line
```

In (a), one 3,950-byte line took 33 `write()` calls. The verdict says this doesn't change the result, because no record was interleaved.

On 4.3.2 the verdict is not applicable on this build, for parts a to e. From the presence check in [proof-raw/06](proof-raw/06/):

```text
ls: cannot access '/etc/qubes-rpc/qubes.Log': No such file or directory
ls: cannot access '/usr/lib/qubes/vm-log': No such file or directory
qubes-core-agent-4.3.48-1.fc44.x86_64
```

## Environment

| | Qubes OS 4.3.2 | R4.4 development build |
|---|---|---|
| Machine | bare metal, shared with other test runs | nested virtual machine on a shared lab host, private to this run |
| Build | Qubes release 4.3.2 (R4.3) | installed from the signed ISO Qubes-devel.202612061907, then updated from the development release's `current-testing` repositories; Qubes release 4.4.1 (Rdevel) |
| dom0 boot_id | `7824a2b8-eb42-41a8-83e8-a7c58072aefd` | `53318411-0d68-4726-8fae-9c549fde4274` |
| KSM | off in dom0 (`/sys/kernel/mm/ksm/run` is 0) | off in dom0 and on the virtualization host, whose QEMU ran with `mem-merge=off` |
| dom0 kernel and Xen | 6.18.66-2.qubes.fc41, xen-hypervisor 4.19.6-7.fc41 | 6.18.68-1.qubes.34.fc41, xen-hypervisor 4.22.0-1.18.fc41 |
| qubes-core-dom0 | 4.3.53-1.fc41, the newest in `current`; `current-testing` has 4.3.55, `security-testing` has none | 4.4.1-1.99.fc41 |
| qubes-core-qrexec-dom0, python3-qubesadmin | 4.3.15-1.fc41, 4.3.36-1.fc41 | 4.4.2-1.23.fc41, 4.4.3-1.68.fc41 |
| Templates | fedora-44-xfce with qubes-core-agent 4.3.48-1.fc44 | fedora-44-xfce with qubes-core-agent 4.4.2-1.42.fc44 and debian-13-xfce, both updated; the Whonix 18 templates as installed from the ISO (99.0.0-202609241237), as the plan says |
| Run | 17 December 2026, 02:55 to 03:26 UTC | 17 December 2026, 16:23 to 16:53 UTC |

The plan compares 12 installed qubesd and add-on files with the upstream branches. On 4.3.2, 5 qubes-core-admin files differ from `release4.3` at d092db8b and the other 7 match ([comparison](proof-raw/00/upstream-compare-A.txt)). On R4.4, all 12 match `main`, with qubes-core-admin at fb2b66d8 ([comparison](proof-raw/00/B/upstream-compare-B.txt)). [proof-raw/00](proof-raw/00/) holds the 4.3.2 version and cleanup logs, and [proof-raw/00/B](proof-raw/00/B/) the R4.4 install, update, version and cleanup records with their run notes. Both cleanup logs show no throwaway qube left and the same `rpm -V` line as at the start.

### Qube names

| Role name on this page | Name in the raw logs, after the prefix `e2e-u36v-` |
|---|---|
| `test-appvm` | `g1` |
| `test-dvm-template` | `g2` |
| `test-template` | `tpl` |
| `cfg-running` | `cfga` |
| `cfg-halted` | `cfgb` |
| `dvm-a` | `dvma` |
| `dvm-c` | `dvmc` |
| `named-disp` | `ndisp` |
| `whonix-appvm` | `ws` |
| `dvm-template-1` | `dvm1` |
| `log-receiver` | `logvm` |
| `sender-1` | `snd1` |

## Changes from the plan

On 4.3.2, I fixed one helper before item 03 ran. The shared-host check `busy` matched a dom0 process that runs from boot, so a step that needs the host lock could never have started. The fix skipped every line naming that process. Item 03 needed no locked step. A narrower version that matches only its path is in the folder for later runs ([original, fixes and checks](proof-raw/00/kit-fix/)).

On R4.4, the plan's saved lab image sits on a host that no longer answers. So I installed the same signed development ISO that image came from in a new throwaway virtual machine and updated it. It has no USB qube, because the machine has no USB controller. The plan expected KSM on at its host, but this host had it off. The system qubes got a qrexec timeout of 600 seconds, as in the plan's image. The recovery script of item 02 ran after each path, and its two logs carry the path in their names. The kit itself ran unchanged on R4.4. The details are in the [R4.4 run notes](proof-raw/00/B/NOTES.txt).

On both releases, the judging model supplied the verdicts instead of the plan's results files.

<details><summary>Model for each step</summary>

| Step | Model |
|---|---|
| Test plan and its scripts | Claude Opus 5.5 |
| 4.3.2 run: running the plan, recording the outputs, the helper fix | Claude Opus 5.5 |
| 4.3.2 verdict input: the rules copied from the plan, and the logs | Claude Opus 5.5, by script |
| 4.3.2 verdicts, first attempt | GPT 6.3 Astra, rejected by the content filter of its provider before any answer |
| 4.3.2 verdicts, second attempt | GPT 6.3 Astra (thinking high) for every verdict and quote; a Claude Opus 5.5 subagent that GPT started wrote the two sentences on which environment ran |
| R4.4 run: lab install and update, running the plan, recording the outputs | Claude Opus 5.5 |
| R4.4 verdict input: the rules copied from the plan, the item 05 questions, and the logs | Claude Opus 5.5, by script |
| R4.4 verdicts, and the item 05 answers for both releases | GPT 6.3 Astra (thinking high), no other model |
| This page | Claude Opus 5.5 |
| Review of the plan for this page, and cut review of this page with a reader check | GPT 6.3 Astra |

The full records are in [VERDICT-GPT.models](verdict/VERDICT-GPT.models) and [VERDICT-GPT-B.models](verdict/B/VERDICT-GPT-B.models).

</details>

Written with AI assistance: AI models ran the tests, judged the results and wrote this page from the recorded outputs, and no step was checked by hand.
