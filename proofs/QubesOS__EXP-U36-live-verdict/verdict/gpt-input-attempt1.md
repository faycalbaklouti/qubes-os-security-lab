# Six functional checks on Qubes OS: decision rules and recorded outputs

For each item below (EXP-U36-01 to EXP-U36-06), apply its decision rule to the recorded outputs listed under it and answer present, absent or partly present, or another result that the rule itself names (such as "not applicable on this build", "inconclusive" or "not run"), separately for each part and environment the rule judges, quoting the lines from the outputs that the decision rests on together with the name of the file each line comes from.

## EXP-U36-01

### Decision rule (from the test plan)

Decision rule. Judge each case at its first-change step, comparing it with the step before: A2 and A7 for case A, B2 for case B, K2 and K5 for case K, N2 for case N.

- Present (the tags follow the newly set template): at the first-change step `active_template` still names the template the qube runs, `ident` shows the same system, boot_id and root volume source as the step before, and the tags have changed to those of the new template. At least one `POLICY` line or call result changed with them, for example `qubes.GetDate` refused before and answered after, or `sdwdate-gui.ConnectCheck` refused before and answered after.
- Absent (the tags follow the running template): the tags, `POLICY` lines and call results at the first-change step are the same as at the step before. They change only after the shutdown (A8 and A9, B4, K3 and K4, N3), once the new template is in use.
- Partly present: the tags change but no decision and no call result changes, or only some of the cases A, B, K and N show the change. Say which.
- Inconclusive: the template change was refused, `active_template` doesn't name the running template, or the qube restarted between the two steps (its boot_id changed). Repeat the case once; if it happens again, report it as inconclusive.

Report also, without a verdict: the tags and decisions after the qubesd restart (A4), after the second change (A5), after the change back (A6), after the shutdown and at the next start (A8, A9); whether `gui-events-max-delay` is set after B2, B3 and B4; whether the confirmation dialog appeared in A3 while the change was pending, and what the call returned after the dialog was closed. For every call that the policy allowed, say whether the service in the target actually answered (a date, a `y` or a connection in the output), or whether the call ended with a non-zero `guest_rc` such as 127.

On A: "not applicable on this build" if P-A shows no `active_template` property and the template change of the running qube `e2e-u36v-g1` is refused (non-zero exit status, template unchanged). If P-A shows the change accepted, report that, and "not run: no Whonix template on this host".

### Recorded outputs

#### proof-raw/01/NOTES.txt

```text
Item EXP-U36-01 run notes

Environment A (bare-metal host 2, Qubes OS 4.3.2): the plan runs only the presence check P-A for this item.
P-A-bare-metal host 2.log is that check; its steps P2 and P3 (qubes e2e-u36v-g1 and e2e-u36v-g2, template change while each
qube runs) and P5 (templates with Whonix or Kicksecure features) are the parts the plan's "On A" rule names.
The same file is copied unchanged into ../02/ and ../06/, because one script checks items 01, 02 and 06
(sha256 fc0e78fb07cc49dc62af63d50644434d19819a4d94c081649e53a47c92d2247b in all three folders).

Environment B (R4.4 development build): not run: R4.4 lab host unreachable. `timeout 60 ssh -o BatchMode=yes lab host
hostname` ended with rc=124 at 02:51:05Z (../00/lab host-reachability.txt). Steps 01-B1.sh, 01-B-prompt1.sh,
01-B-prompt2.sh and 01-B2.sh did not run.

No step of P-A failed to run, and nothing was run instead of it.
```

#### proof-raw/01/P-A-bare-metal host 2.log

```text
# P-A: presence checks for items 01, 02 and 06 on this build
host=bare-metal host 2 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd date=2026-12-17T02:56:36Z dom0_ksm_run=0
Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.fc41.noarch 
== P1: template clone used here and by item 05
$ qvm-clone fedora-44-xfce e2e-u36v-tpl
e2e-u36v-tpl: Cloning private volume
e2e-u36v-tpl: Cloning root volume
(rc=0)
== P2: two throwaway qubes, the second one a disposable template
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 e2e-u36v-g1
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-g2
(rc=0)
active_template lines in 'qvm-prefs e2e-u36v-g1': 0
$ qvm-start e2e-u36v-g1
(rc=0)
UP e2e-u36v-g1 xid=586
$ qvm-start e2e-u36v-g2
(rc=0)
UP e2e-u36v-g2 xid=588
== P3: template change while each qube runs
$ qvm-prefs e2e-u36v-g1 template e2e-u36v-tpl
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
$ qvm-prefs e2e-u36v-g2 template e2e-u36v-tpl
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
STATE [P3] e2e-u36v-g1 power=Running xid=586
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
STATE [P3] e2e-u36v-g2 power=Running xid=588
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  -  True
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
== P4: the qubes.Log service in the template
[e2e-u36v-g1 as root]$ ls -la /etc/qubes-rpc/qubes.Log /usr/lib/qubes/vm-log; rpm -q qubes-core-agent
ls: cannot access '/etc/qubes-rpc/qubes.Log': No such file or directory
ls: cannot access '/usr/lib/qubes/vm-log': No such file or directory
qubes-core-agent-4.3.48-1.fc44.x86_64
(rc=0)
== P5: templates that carry Whonix or Kicksecure features
template archlinux: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-patched: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-reverted: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-stock: whonix-ws= whonix-gw= kicksecure=
template e2e-u23v-mgmt-tpl: whonix-ws= whonix-gw= kicksecure=
template e2e-u36v-tpl: whonix-ws= whonix-gw= kicksecure=
template fedora-44-xfce: whonix-ws= whonix-gw= kicksecure=
template gentoo-minimal: whonix-ws= whonix-gw= kicksecure=
== P6: remove the two qubes (e2e-u36v-tpl stays for item 05)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-g1
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-g2
(rc=0)
$ qvm-remove -f e2e-u36v-g1 e2e-u36v-g2
(rc=0)
# END P-A
```

## EXP-U36-02

### Decision rule (from the test plan)

Decision rule, separately for path 1 and path 2. `xmlcheck.py` also lists `e2e-u36v-dvm1` and `e2e-u36v-dvm2` themselves while their change is pending (an AppVM storing `active_template`); the rule looks only at DispVM entries.

- Present: the new disposable (path 1) or the replacement (path 2) is stored in `qubes.xml` with an `active_template` whose class is TemplateVM, and the qubesd restart after it ends with qubesd not active (failed, restart limit reached) until `02-B-recover.sh` removes that property.
- Absent: the new disposable starts and answers (path 1: the command prints the system's `ID=` line with exit status 0; path 2: a replacement preloaded disposable appears and reaches `preload-dispvm-completed` = 1), `xmlcheck.py` lists no DispVM that stores a TemplateVM, and the restart ends active.
- Partly present: the creation or start fails but nothing is stored and qubesd restarts, or the property is stored but qubesd still restarts. Say which.
- Inconclusive: the P1-0 baseline restart didn't end active, or no preloaded disposable was waiting at P2-0.

Report also which system the path 1 disposable booted (its `ID=` line), if it booted, and what the `@dispvm` call in path 2 returned.

On A: "not applicable on this build" if P-A shows the template change of the running disposable template `e2e-u36v-g2` refused.

### Recorded outputs

#### proof-raw/02/NOTES.txt

```text
Item EXP-U36-02 run notes

Environment A (bare-metal host 2, Qubes OS 4.3.2): the plan runs only the presence check P-A for this item.
P-A-bare-metal host 2.log is that check (identical copy of ../01/P-A-bare-metal host 2.log); its steps P2 and P3 for the disposable
template e2e-u36v-g2 are the part the plan's "On A" rule names.

Environment B (R4.4 development build): not run: R4.4 lab host unreachable. `timeout 60 ssh -o BatchMode=yes lab host
hostname` ended with rc=124 at 02:51:05Z (../00/lab host-reachability.txt). Steps 02-B-path1.sh, 02-B-recover.sh,
02-B-path2.sh and 02-B-clean.sh did not run.

No step of P-A failed to run, and nothing was run instead of it.
```

#### proof-raw/02/P-A-bare-metal host 2.log

```text
# P-A: presence checks for items 01, 02 and 06 on this build
host=bare-metal host 2 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd date=2026-12-17T02:56:36Z dom0_ksm_run=0
Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.fc41.noarch 
== P1: template clone used here and by item 05
$ qvm-clone fedora-44-xfce e2e-u36v-tpl
e2e-u36v-tpl: Cloning private volume
e2e-u36v-tpl: Cloning root volume
(rc=0)
== P2: two throwaway qubes, the second one a disposable template
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 e2e-u36v-g1
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-g2
(rc=0)
active_template lines in 'qvm-prefs e2e-u36v-g1': 0
$ qvm-start e2e-u36v-g1
(rc=0)
UP e2e-u36v-g1 xid=586
$ qvm-start e2e-u36v-g2
(rc=0)
UP e2e-u36v-g2 xid=588
== P3: template change while each qube runs
$ qvm-prefs e2e-u36v-g1 template e2e-u36v-tpl
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
$ qvm-prefs e2e-u36v-g2 template e2e-u36v-tpl
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
STATE [P3] e2e-u36v-g1 power=Running xid=586
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
STATE [P3] e2e-u36v-g2 power=Running xid=588
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  -  True
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
== P4: the qubes.Log service in the template
[e2e-u36v-g1 as root]$ ls -la /etc/qubes-rpc/qubes.Log /usr/lib/qubes/vm-log; rpm -q qubes-core-agent
ls: cannot access '/etc/qubes-rpc/qubes.Log': No such file or directory
ls: cannot access '/usr/lib/qubes/vm-log': No such file or directory
qubes-core-agent-4.3.48-1.fc44.x86_64
(rc=0)
== P5: templates that carry Whonix or Kicksecure features
template archlinux: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-patched: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-reverted: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-stock: whonix-ws= whonix-gw= kicksecure=
template e2e-u23v-mgmt-tpl: whonix-ws= whonix-gw= kicksecure=
template e2e-u36v-tpl: whonix-ws= whonix-gw= kicksecure=
template fedora-44-xfce: whonix-ws= whonix-gw= kicksecure=
template gentoo-minimal: whonix-ws= whonix-gw= kicksecure=
== P6: remove the two qubes (e2e-u36v-tpl stays for item 05)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-g1
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-g2
(rc=0)
$ qvm-remove -f e2e-u36v-g1 e2e-u36v-g2
(rc=0)
# END P-A
```

## EXP-U36-03

### Decision rule (from the test plan)

Decision rule:

- Present: in at least one trial the Xen domain is gone and libvirt reports it shut off, but `qvm-ls` shows a state other than Halted after 5 seconds and still after 35 seconds, and `qvm-start` is refused. Report what `qvm-shutdown`, `qvm-kill` and the qubesd restart changed.
- Absent: in every trial `qvm-ls` shows Halted once the domain is gone, including the trials in which `qvm-shutdown` reports a timeout.
- Partly present: the state differs after 5 seconds but is Halted after 35 seconds, or only some of `qvm-start`, `qvm-shutdown` and `qvm-kill` are refused.

Report the baseline count (trials without a hold) separately. Give no rate for normal use from the sweep, because its holds are set on purpose. Name the environment's KSM state next to every timing (A: off; B: on at the L0 host).

If on A the locked restart was skipped because the host stayed busy, the qube keeps its state and can't be removed. Report it, and clear it later with `ssh bare-metal host 2 '. /root/e2e/EXP-U36-VER-GPT2/bin/lib.sh; locked "qubesd restart to clear the reported state of e2e-u36v-slow" qubesd_restart late-clear'`, then run `steps/cleanup.sh`.

### Recorded outputs

#### proof-raw/03/NOTES.txt

```text
Item EXP-U36-03 run notes

Environment A (bare-metal host 2, Qubes OS 4.3.2, dom0 KSM run=0): `bash steps/03.sh A` ran in full (03-0 baseline,
03-1 calibration, 03-2 sweep, 03-3 cleanup), 03:04:06Z to 03:24:45Z. Log: 03-A-bare-metal host 2.log.
No step failed to run, and nothing was run instead of any step.

This step ran with the fixed bin/lib.sh (see ../00/NOTES.txt, point 4, and ../00/kit-fix/): the fix changes only
`busy`, which `locked` uses before the qubesd restart of a trial whose state differs. The log has no
`== state differs` block, no QUIET_CHECK and no LOCKED_STEP_SKIPPED line, so no locked step ran, and
/root/e2e/SWAP.log on bare-metal host 2 has no line from this run (check in ../00/commands.txt, last entry).

Other lanes started and stopped their own qubes on bare-metal host 2 during the sweep (../00/kit-fix/install.txt lists
their qvm-start commands at 03:03:27Z), so the shutdown durations were measured on a shared host.

The ssh client that launched this step from lab host didn't return while the step ran (../00/commands.txt explains
why); the step itself kept running, as the process check at 03:10:06Z in that file shows.

Environment B (R4.4 development build): not run: R4.4 lab host unreachable (../00/lab host-reachability.txt, checked
at 02:50Z and 03:25Z).
```

#### proof-raw/03/03-A-bare-metal host 2.log

```text
# 03-A: reported power state after a shutdown that ends near shutdown_timeout
host=bare-metal host 2 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd date=2026-12-17T03:04:06Z dom0_ksm_run=0
Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.fc41.noarch 
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 e2e-u36v-slow
(rc=0)
== 03-0: baseline, 10 shutdowns without a hold at the default shutdown_timeout
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=614
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=3.62s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=617
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=3.43s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=621
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=4.31s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=624
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=3.63s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=628
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=4.88s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=631
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=4.13s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=634
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=3.98s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=637
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=3.72s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=640
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=4.2s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=643
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=0 shutdown_timeout=60 shutdown_call=5.57s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
BASELINE trials with a differing state: 0 of 10
== 03-1: calibration, 5 s hold at the default shutdown_timeout
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=646
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 5' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=5 shutdown_timeout=60 shutdown_call=8.13s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
CALIBRATION a shutdown with a 5 s hold took 8.13s
$ qvm-prefs e2e-u36v-slow shutdown_timeout 20
(rc=0)
== 03-2: sweep with shutdown_timeout 20 s, holds: 14.87 15.37 15.87 16.12 16.37 16.62 16.87 17.12 17.37
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=648
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 14.87' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=14.87 shutdown_timeout=20 shutdown_call=18.18s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=650
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 15.37' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=15.37 shutdown_timeout=20 shutdown_call=18.65s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=652
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 15.87' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=15.87 shutdown_timeout=20 shutdown_call=20.15s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=658
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 16.12' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=16.12 shutdown_timeout=20 shutdown_call=19.89s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=662
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 16.37' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=16.37 shutdown_timeout=20 shutdown_call=19.18s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=663
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 16.62' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=16.62 shutdown_timeout=20 shutdown_call=19.22s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=664
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 16.87' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=16.87 shutdown_timeout=20 shutdown_call=19.95s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=667
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 17.12' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=17.12 shutdown_timeout=20 shutdown_call=20.07s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
$ qvm-start e2e-u36v-slow
(rc=0)
UP e2e-u36v-slow xid=668
[e2e-u36v-slow as root]$ mkdir -p /run/systemd/system && printf '%s\n' '[Unit]' 'Description=e2e-u36v hold at stop' '[Service]' 'Type=oneshot' 'RemainAfterExit=yes' 'ExecStart=/bin/true' 'ExecStop=/bin/sleep 17.37' 'TimeoutStopSec=300' > /run/systemd/system/e2e-u36v-hold.service && systemctl daemon-reload && systemctl start e2e-u36v-hold.service && systemctl is-active e2e-u36v-hold.service
active
(rc=0)
$ qvm-shutdown --wait e2e-u36v-slow
(rc=0)
TRIAL hold=17.37 shutdown_timeout=20 shutdown_call=20.05s xen_domain_gone=yes libvirt=shut off state_after_5s=Halted state_after_35s=Halted
SUMMARY 03-A: baseline_differing=0/10 calibration=8.13s shutdown_timeout=20s sweep_differing=0
== 03-3: cleanup
$ qvm-remove -f e2e-u36v-slow
(rc=0)
# END 03-A
```

## EXP-U36-04

### Decision rule (from the test plan)

Decision rule:

- Values on a running qube. Present: for 3,072 or 4,096 bytes `qvm-features` fails without a validation message (for example "Got empty response from qubesd", with an error trace in the qubesd journal) while qubesd still returns the value. Absent: such values are refused with a clear message and not stored, or they are stored and the qube reads them. The 3,071-byte value must be stored and readable; otherwise this part is inconclusive.
- A halted qube with a 4,096-byte value. Present: `qvm-features` succeeds and the next `qvm-start` fails. Absent: the start succeeds (and the qube reads the value), or the value is refused when set.
- The state after that failed start. Present: 120 seconds after the failed start the qube is in a state other than Halted and `xl list` still lists its domain (for example paused), while control B ends Halted with no domain. Absent: it ends like control B. Report whether `qvm-kill` cleared it.
- Control A must start and read 3,071 bytes, and control B must fail to start. If a control behaves otherwise, mark the parts that depend on it inconclusive.

### Recorded outputs

#### proof-raw/04/NOTES.txt

```text
Item EXP-U36-04 run notes

Environment A (bare-metal host 2, Qubes OS 4.3.2): steps/04.sh ran in full (04-1 to 04-5), 02:58:23Z to 02:59:59Z.
Log: 04-A-bare-metal host 2.log. No step failed to run, and nothing was run instead of any step.

Reading aid for the log, no verdict: the `features:` line of each STATE block prints every feature value in full,
so the lines for e2e-u36v-cfgb carry the 4,096-byte value; a viewer may clamp them. In `$ bash -c xl list | grep ...`
the kit prints the command without its quotes; the command ran as `bash -c "xl list | grep -E '^Name|<qube>'"`.

Environment B (R4.4 development build): not run: R4.4 lab host unreachable (../00/lab host-reachability.txt).
```

#### proof-raw/04/04-A-bare-metal host 2.log

```text
# 04: vm-config feature values of 3,071 bytes and more
host=bare-metal host 2 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd date=2026-12-17T02:58:23Z dom0_ksm_run=0
Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.fc41.noarch 
== 04-1: running qube, values of 3071, 3072 and 4096 bytes
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 e2e-u36v-cfga
(rc=0)
$ qvm-start e2e-u36v-cfga
(rc=0)
UP e2e-u36v-cfga xid=593
$ qvm-features e2e-u36v-cfga vm-config.v3071 <value of 3071 bytes>
(rc=0)
stored by qubesd: 3071 bytes
[e2e-u36v-cfga as root]$ printf 'in the qube QubesDB: '; qubesdb-read /vm-config/v3071 2>&1 | tr -d '\n' | wc -c
in the qube QubesDB: 3071
(rc=0)
$ qvm-features e2e-u36v-cfga vm-config.v3072 <value of 3072 bytes>
qvm-features: error: Got empty response from qubesd. See journalctl in dom0 for details.
(rc=1)
stored by qubesd: 3072 bytes
[e2e-u36v-cfga as root]$ printf 'in the qube QubesDB: '; qubesdb-read /vm-config/v3072 2>&1 | tr -d '\n' | wc -c
in the qube QubesDB: 31
(rc=0)
2026-12-17T02:58:38+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.feature.Set' dest=b'e2e-u36v-cfga' arg=b'vm-config.v3072' len(untrusted_payload)=3072
2026-12-17T02:58:38+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T02:58:38+00:00 bare-metal host 2 qubesd[3478037]:     vm.untrusted_qdb.write("/vm-config/" + config, str(value))
2026-12-17T02:58:38+00:00 bare-metal host 2 qubesd[3478037]: qubesdb.Error: (0, 'Error')
$ qvm-features e2e-u36v-cfga vm-config.v4096 <value of 4096 bytes>
qvm-features: error: Got empty response from qubesd. See journalctl in dom0 for details.
(rc=1)
stored by qubesd: 4096 bytes
[e2e-u36v-cfga as root]$ printf 'in the qube QubesDB: '; qubesdb-read /vm-config/v4096 2>&1 | tr -d '\n' | wc -c
in the qube QubesDB: 31
(rc=0)
2026-12-17T02:58:39+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.feature.Set' dest=b'e2e-u36v-cfga' arg=b'vm-config.v4096' len(untrusted_payload)=4096
2026-12-17T02:58:39+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T02:58:39+00:00 bare-metal host 2 qubesd[3478037]:     vm.untrusted_qdb.write("/vm-config/" + config, str(value))
2026-12-17T02:58:39+00:00 bare-metal host 2 qubesd[3478037]: qubesdb.Error: (0, 'Error')
$ qvm-shutdown --wait --timeout 180 e2e-u36v-cfga
(rc=0)
$ qvm-remove -f e2e-u36v-cfga
(rc=0)
== 04-2: halted qube, a 4096-byte value, then qvm-start
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 e2e-u36v-cfgb
(rc=0)
$ qvm-features e2e-u36v-cfgb vm-config.big <value of 4096 bytes>
(rc=0)
stored by qubesd: 4096 bytes
$ timeout 400 qvm-start e2e-u36v-cfgb
Error: Got empty response from qubesd. See journalctl in dom0 for details.
(rc=1)
STATE [04-2-after-start] e2e-u36v-cfgb power=Halted xid=none
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;vm-config.big aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa;
$ bash -c xl list | grep -E '^Name|e2e-u36v-cfgb'
Name                                        ID   Mem VCPUs	State	Time(s)
(rc=0)
$ virsh -c xen:/// domstate e2e-u36v-cfgb
shut off

(rc=0)
2026-12-17T02:58:53+00:00 bare-metal host 2 qubesd[3478037]: INFO: vm.e2e-u36v-cfgb: Starting qube e2e-u36v-cfgb
2026-12-17T02:58:55+00:00 bare-metal host 2 qubesd[3478037]: INFO: vm.e2e-u36v-cfgb: Setting Qubes DB info for the qube
2026-12-17T02:58:55+00:00 bare-metal host 2 qubesd[3478037]: INFO: vm.e2e-u36v-cfgb: Starting Qubes DB
2026-12-17T02:58:56+00:00 bare-metal host 2 qubesd[3478037]: ERROR: vm.e2e-u36v-cfgb: Start failed: (0, 'Error')
2026-12-17T02:58:57+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.Start' dest=b'e2e-u36v-cfgb' arg=b'' len(untrusted_payload)=0
2026-12-17T02:58:57+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T02:58:57+00:00 bare-metal host 2 qubesd[3478037]: qubesdb.Error: (0, 'Error')
== 04-3: qvm-kill
$ qvm-kill e2e-u36v-cfgb
(rc=0)
STATE [04-3-after-kill] e2e-u36v-cfgb power=Halted xid=none
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;vm-config.big aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa;
$ bash -c xl list | grep -E '^Name|e2e-u36v-cfgb'
Name                                        ID   Mem VCPUs	State	Time(s)
(rc=0)
$ qvm-remove -f e2e-u36v-cfgb
(rc=0)
== 04-4: control A, 3071 bytes set while halted, then qvm-start
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 e2e-u36v-cfgc
(rc=0)
$ qvm-features e2e-u36v-cfgc vm-config.ok <value of 3071 bytes>
(rc=0)
stored by qubesd: 3071 bytes
$ qvm-start e2e-u36v-cfgc
(rc=0)
UP e2e-u36v-cfgc xid=597
[e2e-u36v-cfgc as root]$ printf 'in the qube QubesDB: '; qubesdb-read /vm-config/ok | tr -d '\n' | wc -c
in the qube QubesDB: 3071
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-cfgc
(rc=0)
$ qvm-remove -f e2e-u36v-cfgc
(rc=0)
== 04-5: control B, a start that fails for another reason (qrexec_timeout 1)
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1000 e2e-u36v-cfgd
(rc=0)
$ qvm-prefs e2e-u36v-cfgd qrexec_timeout 1
(rc=0)
$ timeout 400 qvm-start e2e-u36v-cfgd
Error: Cannot connect to qrexec agent for 1 seconds, see /var/log/xen/console/guest-e2e-u36v-cfgd.log for details
(rc=1)
STATE [04-5-after-start] e2e-u36v-cfgd power=Halted xid=none
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
$ bash -c xl list | grep -E '^Name|e2e-u36v-cfgd'
Name                                        ID   Mem VCPUs	State	Time(s)
(rc=0)
2026-12-17T02:59:38+00:00 bare-metal host 2 qubesd[3478037]: INFO: vm.e2e-u36v-cfgd: Starting qube e2e-u36v-cfgd
2026-12-17T02:59:40+00:00 bare-metal host 2 qubesd[3478037]: INFO: vm.e2e-u36v-cfgd: Setting Qubes DB info for the qube
2026-12-17T02:59:40+00:00 bare-metal host 2 qubesd[3478037]: INFO: vm.e2e-u36v-cfgd: Starting Qubes DB
2026-12-17T02:59:40+00:00 bare-metal host 2 qubesd[3478037]: INFO: vm.e2e-u36v-cfgd: Activating qube
2026-12-17T02:59:41+00:00 bare-metal host 2 qubesd[3478037]: ERROR: vm.e2e-u36v-cfgd: Start failed: Cannot connect to qrexec agent for 1 seconds, see /var/log/xen/console/guest-e2e-u36v-cfgd.log for details
$ qvm-remove -f e2e-u36v-cfgd
(rc=0)
# END 04
```

## EXP-U36-05

### Decision rule (from the test plan)

Decision rule, part 1:

- Present: at C1, and again at C3, `default_dispvm` from `sysinfo.py` differs from `qvm-prefs`, and the `POLICY` target names the previous disposable template. They agree again only after the unrelated tag change (C2) or the start (C4).
- Absent: `sysinfo.py` and the `POLICY` target agree with `qvm-prefs` at C1 and at C3.
- Partly present: they differ at only one of C1 and C3, or `sysinfo.py` differs while the `POLICY` target doesn't.
- Report separately which disposable template the disposable of the 05-5 call came from (`e2e-origin` and the policy daemon line), and whether it equals `qvm-prefs default_dispvm` at the time of the call.

Decision rule, part 2:

- Present: 4,300 digits is handled (exit status 0 and `updates-available` set on `e2e-u36v-tpl`), while 4,301 and 4,500 digits fail with an unhandled error in the qubesd journal (for example a `ValueError` about the limit for integer string conversion) and a non-zero `guest_rc`. qubesd stays active.
- Absent: every digit input is handled, or the long inputs are refused with a handled error (no traceback and no "unhandled" in the journal).
- Report the outcome of the non-ASCII digit, and whether qubesd stayed active throughout.

### Recorded outputs

#### proof-raw/05/NOTES.txt

```text
Item EXP-U36-05 run notes

Environment A (bare-metal host 2, Qubes OS 4.3.2): steps/05.sh ran in full (05-1 to 05-7), 03:00:09Z to 03:01:53Z.
Log: 05-A-bare-metal host 2.log. No step failed to run, and nothing was run instead of any step. e2e-u36v-tpl, the template
clone used in 05-6, was made by P-A (../01/P-A-bare-metal host 2.log, step P1).

Reading aids for the log, no verdicts:
- After each qubes.NotifyUpdates input, `jqd` prints the qubesd journal since the whole second in which that input
  began (`journalctl --since @<epoch seconds>`). An excerpt can therefore also hold lines of the input sent just
  before it within the same second. The `len(untrusted_payload)=` field of each journal line gives the payload
  size of the call that line belongs to (1, 4300, 4301, 4500 or 2 bytes for the non-ASCII digit).
- The `WARNING:root:warning: !compat-4.0 directive ...` line before each pair of POLICY lines comes from the
  qrexec policy parser that pol.py uses, reading /etc/qubes/policy.d/35-compat.policy.

Environment B (R4.4 development build): not run: R4.4 lab host unreachable (../00/lab host-reachability.txt).
```

#### proof-raw/05/05-A-bare-metal host 2.log

```text
# 05: system information for a named disposable, and qubes.NotifyUpdates input sizes
host=bare-metal host 2 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd date=2026-12-17T03:00:09Z dom0_ksm_run=0
Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.fc41.noarch 
== 05-1: two disposable templates and a named disposable
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-dvma
(rc=0)
$ qvm-features e2e-u36v-dvma vm-config.e2e-origin dvma
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-dvmc
(rc=0)
$ qvm-features e2e-u36v-dvmc vm-config.e2e-origin dvmc
(rc=0)
$ qvm-create --class DispVM --template e2e-u36v-dvma --label red e2e-u36v-ndisp
(rc=0)
-- C0-created-on-dvma
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvma template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:102]
== 05-2: change the template of the halted named disposable
$ qvm-prefs e2e-u36v-ndisp template e2e-u36v-dvmc
(rc=0)
-- C1-after-change-to-dvmc
qvm-prefs: template=e2e-u36v-dvmc default_dispvm=e2e-u36v-dvmc
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvma template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:102]
== 05-3: an unrelated tag change on another qube
$ qvm-tags e2e-u36v-dvma add e2e-u36v-probe
(rc=0)
$ qvm-tags e2e-u36v-dvma del e2e-u36v-probe
(rc=0)
-- C2-after-unrelated-tag-change
qvm-prefs: template=e2e-u36v-dvmc default_dispvm=e2e-u36v-dvmc
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvmc template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvmc [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvmc [/etc/qubes/policy.d/90-default.policy:102]
== 05-4: change back while halted, then start
$ qvm-prefs e2e-u36v-ndisp template e2e-u36v-dvma
(rc=0)
-- C3-after-change-back-to-dvma
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvmc template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvmc [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvmc [/etc/qubes/policy.d/90-default.policy:102]
$ qvm-start e2e-u36v-ndisp
(rc=0)
UP e2e-u36v-ndisp xid=601
-- C4-after-start
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvma template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:102]
== 05-5: a @dispvm call from the named disposable
[e2e-u36v-ndisp as user]$ printf 'qubesdb-read /name; qubesdb-read /vm-config/e2e-origin\n' | timeout 300 qrexec-client-vm @dispvm qubes.VMShell; echo guest_rc=$?
disp8526
dvma
guest_rc=0
(rc=0)
2026-12-17T03:00:34+00:00 bare-metal host 2 qrexec-policy-daemon[1923]: qrexec: qubes.VMShell+: e2e-u36v-ndisp -> @dispvm: allowed to @dispvm:e2e-u36v-dvma
$ qvm-shutdown --wait --timeout 180 e2e-u36v-ndisp
(rc=0)
$ qvm-remove -f e2e-u36v-ndisp
(rc=0)
== 05-6: qubes.NotifyUpdates inputs sent from a qube
$ qvm-create --class AppVM --template e2e-u36v-tpl --label gray --property netvm= --property maxmem=1000 e2e-u36v-upd
(rc=0)
Environment=SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=0
dom0 python 3.13.9 int_max_str_digits 4300
$ qvm-start e2e-u36v-upd
(rc=0)
UP e2e-u36v-upd xid=605
-- input: 1
[e2e-u36v-upd as user]$ printf 1 | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=$?
guest_rc=0
(rc=0)
qubesd: active; e2e-u36v-tpl updates-available: 1
-- input: 4300 ASCII digits
[e2e-u36v-upd as user]$ python3 -c "import sys; sys.stdout.write('1' + '0' * (4300 - 1))" | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=$?
guest_rc=0
(rc=0)
qubesd: active; e2e-u36v-tpl updates-available: 1
-- input: 4301 ASCII digits
[e2e-u36v-upd as user]$ python3 -c "import sys; sys.stdout.write('1' + '0' * (4301 - 1))" | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=$?
guest_rc=1
(rc=0)
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'e2e-u36v-upd' meth=b'qubes.NotifyUpdates' dest=b'dom0' arg=b'' len(untrusted_payload)=4301
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; e2e-u36v-tpl updates-available: unset
-- input: 4500 ASCII digits
[e2e-u36v-upd as user]$ python3 -c "import sys; sys.stdout.write('1' + '0' * (4500 - 1))" | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=$?
guest_rc=1
(rc=0)
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'e2e-u36v-upd' meth=b'qubes.NotifyUpdates' dest=b'dom0' arg=b'' len(untrusted_payload)=4301
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'e2e-u36v-upd' meth=b'qubes.NotifyUpdates' dest=b'dom0' arg=b'' len(untrusted_payload)=4500
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4500 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; e2e-u36v-tpl updates-available: unset
-- input: one non-ASCII digit (U+0663, UTF-8 bytes d9 a3)
[e2e-u36v-upd as user]$ printf '\331\243' | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=$?
guest_rc=1
(rc=0)
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'e2e-u36v-upd' meth=b'qubes.NotifyUpdates' dest=b'dom0' arg=b'' len(untrusted_payload)=4500
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4500 digits; use sys.set_int_max_str_digits() to increase the limit
2026-12-17T03:01:20+00:00 bare-metal host 2 qubesd[3478037]: WARNING: permission denied for call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 2 bytes
qubesd: active; e2e-u36v-tpl updates-available: unset
$ qvm-shutdown --wait --timeout 180 e2e-u36v-upd
(rc=0)
$ qvm-remove -f e2e-u36v-upd
(rc=0)
== 05-7: cleanup
$ qvm-remove -f e2e-u36v-dvma e2e-u36v-dvmc
(rc=0)
# END 05 (e2e-u36v-tpl is removed by cleanup.sh)
```

## EXP-U36-06

### Decision rule (from the test plan)

Decision rules:

- (a) Present: in at least one run, an `e2e-u36v-snd2` record appears inside an `e2e-u36v-snd1` line, or a line starts with neither sender's name, while each sender received one `OK` per line plus one. Absent: in all 3 runs every line starts with a sender's name and all 300 `e2e-u36v-snd2` records are whole lines. Report the counts of each run.
- (b) Present: both senders received `OK` for every line (`guest_rc` 0) while the file stayed empty and the journal holds none of the test lines. Absent: a sender received an error or fewer `OK` lines, or the lines were stored in the file or the journal. The control line after freeing the space must be stored in the file; otherwise (b) is inconclusive.
- (c) Present: with the default journald settings fewer than 150 `e2e-u36v-snd2` lines are in the journal although `e2e-u36v-snd2` received 151 `OK` lines, while `e2e-u36v-snd2` alone gets all 150 stored. Then: if all 150 are stored with rate limiting off, report that the missing lines depend on journald's rate limiting; if lines are still missing, report that they don't. Absent: all 150 `e2e-u36v-snd2` lines are stored in the paired run with the default settings. Report the "Suppressed" lines and the unit fields of both senders either way.
- (d) Present: while `who` lists root on `hvc0`, the console capture or the dom0 console log shows the priority-0 line as a broadcast (for example "Broadcast message from systemd-journald"). Absent: root was logged in on `hvc0` and no broadcast appeared. Not checked: no console login could be made (`who` has no `hvc0` entry); say so.
- (e) Report the absolute path of the file that received the line, or that no file did.

On A: "not applicable on this build" if P-A shows neither `/etc/qubes-rpc/qubes.Log` nor `/usr/lib/qubes/vm-log` in the template.

### Recorded outputs

#### proof-raw/06/NOTES.txt

```text
Item EXP-U36-06 run notes

Environment A (bare-metal host 2, Qubes OS 4.3.2): the plan runs only the presence check P-A for this item.
P-A-bare-metal host 2.log is that check (identical copy of ../01/P-A-bare-metal host 2.log); its step P4 (the qubes.Log service files
in the fedora-44-xfce template, checked inside e2e-u36v-g1) is the part the plan's "On A" rule names.

Environment B (R4.4 development build): not run: R4.4 lab host unreachable. `timeout 60 ssh -o BatchMode=yes lab host
hostname` ended with rc=124 at 02:51:05Z (../00/lab host-reachability.txt). Steps 06-B1.sh to 06-B5.sh did not run, so
no test policy file was added on any host.

No step of P-A failed to run, and nothing was run instead of it.
```

#### proof-raw/06/P-A-bare-metal host 2.log

```text
# P-A: presence checks for items 01, 02 and 06 on this build
host=bare-metal host 2 boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd date=2026-12-17T02:56:36Z dom0_ksm_run=0
Qubes release 4.3.2 (R4.3)
qubes-core-dom0-4.3.53-1.fc41.noarch qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64 python3-qubesadmin-4.3.36-1.fc41.noarch qubes-core-admin-addon-whonix-4.3.7-1.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.fc41.noarch 
== P1: template clone used here and by item 05
$ qvm-clone fedora-44-xfce e2e-u36v-tpl
e2e-u36v-tpl: Cloning private volume
e2e-u36v-tpl: Cloning root volume
(rc=0)
== P2: two throwaway qubes, the second one a disposable template
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 e2e-u36v-g1
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-g2
(rc=0)
active_template lines in 'qvm-prefs e2e-u36v-g1': 0
$ qvm-start e2e-u36v-g1
(rc=0)
UP e2e-u36v-g1 xid=586
$ qvm-start e2e-u36v-g2
(rc=0)
UP e2e-u36v-g2 xid=588
== P3: template change while each qube runs
$ qvm-prefs e2e-u36v-g1 template e2e-u36v-tpl
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
$ qvm-prefs e2e-u36v-g2 template e2e-u36v-tpl
qvm-prefs: error: Cannot change template while qube is running
(rc=1)
STATE [P3] e2e-u36v-g1 power=Running xid=586
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
STATE [P3] e2e-u36v-g2 power=Running xid=588
    prefs: default_dispvm        D  default-dvm
    prefs: netvm                 -  None
    prefs: shutdown_timeout      D  60
    prefs: template              -  fedora-44-xfce
    prefs: template_for_dispvms  -  True
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
== P4: the qubes.Log service in the template
[e2e-u36v-g1 as root]$ ls -la /etc/qubes-rpc/qubes.Log /usr/lib/qubes/vm-log; rpm -q qubes-core-agent
ls: cannot access '/etc/qubes-rpc/qubes.Log': No such file or directory
ls: cannot access '/usr/lib/qubes/vm-log': No such file or directory
qubes-core-agent-4.3.48-1.fc44.x86_64
(rc=0)
== P5: templates that carry Whonix or Kicksecure features
template archlinux: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-patched: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-reverted: whonix-ws= whonix-gw= kicksecure=
template e2e-sg11398-stock: whonix-ws= whonix-gw= kicksecure=
template e2e-u23v-mgmt-tpl: whonix-ws= whonix-gw= kicksecure=
template e2e-u36v-tpl: whonix-ws= whonix-gw= kicksecure=
template fedora-44-xfce: whonix-ws= whonix-gw= kicksecure=
template gentoo-minimal: whonix-ws= whonix-gw= kicksecure=
== P6: remove the two qubes (e2e-u36v-tpl stays for item 05)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-g1
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-g2
(rc=0)
$ qvm-remove -f e2e-u36v-g1 e2e-u36v-g2
(rc=0)
# END P-A
```

