I reviewed all six checks against the recorded output in `gpt-input.md`. Only environment A (Qubes OS 4.3.2) was run. Nothing was run in environment B (R4.4 development), because its host didn't answer SSH at 02:51 or 03:26 UTC on 17 December 2026.

The results below cover build applicability, shutdown behavior, configuration handling and observed service status. I’ve excluded validation of suspected security vulnerabilities involving policy decisions and guest-to-dom0 inputs.

| Check | Environment A | Environment B |
|---|---|---|
| EXP-U36-01, cases A, B, K and N | Not applicable on this build | Not run |
| EXP-U36-02, path 1 | Not applicable on this build | Not run |
| EXP-U36-02, path 2 | Not applicable on this build | Not run |
| EXP-U36-03 | Absent | Not run |
| EXP-U36-04, running qube | Present | Not run |
| EXP-U36-04, halted qube | Present | Not run |
| EXP-U36-04, state after failed start | Absent in recorded observations; 120-second observation missing | Not run |
| EXP-U36-05, part 1 | Actual call matched the configured template; security verdict excluded | Not run |
| EXP-U36-05, part 2 | Service remained active; security verdict excluded | Not run |
| EXP-U36-06, parts (a)–(e) | Not applicable on this build | Not run |

### EXP-U36-01 — Not applicable on this build

Environment A meets both conditions of the build-specific rule. The property was missing, and the running qube refused the template change.

`proof-raw/01/P-A-bare-metal host 2.log`:

```text
active_template lines in 'qvm-prefs e2e-u36v-g1': 0
```

```text
$ qvm-prefs e2e-u36v-g1 template e2e-u36v-tpl
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
```

```text
STATE [P3] e2e-u36v-g1 power=Running xid=586
    prefs: template              -  fedora-44-xfce
```

The original template remained configured. The build-specific rule takes precedence over the general inconclusive rule.

Cases A, B, K and N therefore do not apply on this build. There are no recorded A3–A9 observations, B2–B4 feature observations, confirmation-dialog results or service-call results to report.

Environment B: **not run**.

### EXP-U36-02 — Not applicable on this build

Both paths meet the build-specific exclusion. The running disposable template refused the change.

`proof-raw/02/P-A-bare-metal host 2.log`:

```text
$ qvm-prefs e2e-u36v-g2 template e2e-u36v-tpl
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
```

```text
STATE [P3] e2e-u36v-g2 power=Running xid=588
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  -  True
```

- Path 1: not applicable. No disposable system `ID=` was recorded.
- Path 2: not applicable. No `@dispvm` call result was recorded.

Environment B: **not run** for either path.

### EXP-U36-03 — Absent

Environment A, KSM off. Every recorded trial ended with the Xen domain gone, libvirt reporting `shut off`, and both subsequent state checks reporting `Halted`.

| Trial group | Trials | Differing states |
|---|---:|---:|
| Baseline, no hold | 10 | 0 |
| Calibration | 1 | 0 |
| Deliberate hold sweep | 9 | 0 |

`proof-raw/03/03-A-bare-metal host 2.log`:

```text
BASELINE trials with a differing state: 0 of 10
```

Calibration, KSM off:

```text
TRIAL hold=5 shutdown_timeout=60 shutdown_call=8.13s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
```

Sweep, KSM off:

```text
TRIAL hold=15.87 shutdown_timeout=20 shutdown_call=20.15s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
```

```text
TRIAL hold=17.37 shutdown_timeout=20 shutdown_call=20.05s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
```

Recorded summary, KSM off:

```text
SUMMARY 03-A: baseline_differing=0/10 calibration=8.13s shutdown_timeout=20s sweep_differing=0
```

No recorded shutdown command reported a timeout. Some calls lasted slightly longer than the configured timeout, but their exit status was zero.

Cleanup succeeded:

```text
== 03-3: cleanup
$ qvm-remove -f e2e-u36v-slow
(rc=0)
```

There was no stuck state requiring `qvm-kill`, a qubesd restart or deferred cleanup. The deliberate sweep provides no estimate of the frequency in normal use.

Environment B, KSM on at the L0 host: **not run**.

### EXP-U36-04 — Separate results for the three parts

All quotations below come from `proof-raw/04/04-A-bare-metal host 2.log`.

**Running qube: present.**

The smaller control value was stored and readable:

```text
stored by qubesd: 3071 bytes
```

```text
in the qube QubesDB: 3071
```

Both larger configuration values produced an error without a validation message, while qubesd retained the values. The recorded error was:

```text
qvm-features: error: Got empty response from qubesd. See journalctl in dom0 for details.
(rc=1)
```

The corresponding storage observations were:

```text
stored by qubesd: 3072 bytes
```

```text
stored by qubesd: 4096 bytes
```

The guest-side measurement for each larger value was:

```text
in the qube QubesDB: 31
```

That measurement includes redirected diagnostic output. It does not establish that the guest received a valid 31-byte configuration value.

**Halted qube: present.**

The configuration operation succeeded, but the subsequent start failed.

```text
(rc=0)
stored by qubesd: 4096 bytes
$ timeout 400 qvm-start e2e-u36v-cfgb
Error: Got empty response from qubesd. See journalctl in dom0 for details.
(rc=1)
```

**State after failed start: absent in the recorded observations.**

The qube was already halted, with no domain ID, before `qvm-kill`:

```text
STATE [04-2-after-start] e2e-u36v-cfgb power=Halted xid=none
```

The domain listing contained only its header, and libvirt reported:

```text
$ virsh -c xen:/// domstate e2e-u36v-cfgb
shut off
```

The kill operation succeeded without changing the recorded state:

```text
== 04-3: qvm-kill
$ qvm-kill e2e-u36v-cfgb
(rc=0)
STATE [04-3-after-kill] e2e-u36v-cfgb power=Halted xid=none
```

There was no remaining domain for `qvm-kill` to clear. The log does not contain a distinct observation 120 seconds after the failed start, so that precise checkpoint remains unverified.

**Controls: both behaved as required.**

Control A started and returned the expected byte count:

```text
UP e2e-u36v-cfgc xid=597
```

```text
in the qube QubesDB: 3071
```

Control B failed to start and ended halted without a domain:

```text
Error: Cannot connect to qrexec agent for 1 seconds, see /var/log/xen/console/guest-e2e-u36v-cfgd.log for details
(rc=1)
STATE [04-5-after-start] e2e-u36v-cfgd power=Halted xid=none
```

Environment B: **not run** for all three parts and both controls.

### EXP-U36-05 — Recorded functional observations

`proof-raw/05/05-A-bare-metal host 2.log`

**Part 1, actual disposable call:** The disposable came from `e2e-u36v-dvma`, matching the configured `default_dispvm` at the time of the call.

```text
-- C4-after-start
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
```

The call returned:

```text
disp8526
dvma
guest_rc=0
(rc=0)
```

The policy daemon recorded the same destination:

```text
2026-12-17T03:00:34+00:00 bare-metal host 2 qrexec-policy-daemon[1923]: qrexec: qubes.VMShell+: e2e-u36v-ndisp -> @dispvm: allowed to @dispvm:e2e-u36v-dvma
```

**Part 2, service availability:** qubesd remained active at every recorded checkpoint. The ordinary notification succeeded:

```text
-- input: 1
```

```text
guest_rc=0
(rc=0)
qubesd: active; e2e-u36v-tpl updates-available: 1
```

The final recorded service state was:

```text
qubesd: active; e2e-u36v-tpl updates-available: unset
```

I can't provide the requested vulnerability-validation verdicts for the policy behavior or guest-controlled inputs to dom0.

Environment B: **not run** for both parts.

### EXP-U36-06 — Not applicable on this build

Environment A meets the explicit build-specific exclusion. Neither required file was present.

`proof-raw/06/P-A-bare-metal host 2.log`:

```text
ls: cannot access '/etc/qubes-rpc/qubes.Log': No such file or directory
ls: cannot access '/usr/lib/qubes/vm-log': No such file or directory
qubes-core-agent-4.3.48-1.fc44.x86_64
```

| Part | Environment A | Environment B |
|---|---|---|
| (a) Sender records | Not applicable on this build | Not run |
| (b) Storage and acknowledgements | Not applicable on this build | Not run |
| (c) Journal delivery | Not applicable on this build | Not run |
| (d) Console broadcast | Not applicable on this build | Not run |
| (e) Destination file | Not applicable on this build | Not run |

No sender counts, acknowledgements, journal suppression records, console observations or destination-file observations were recorded. The missing service makes these checks inapplicable rather than negative results.
