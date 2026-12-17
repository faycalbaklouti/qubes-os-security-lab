**EXP-U36-01 is present in all four cases, and EXP-U36-02 is present on both paths.** For EXP-U36-05, both environments match description (i) in both parts. For EXP-U36-06, (a) is absent, (b) and (d) are present, and (c) satisfies neither verdict under the stated rule because its single-sender control also lost all 150 lines.

All findings below use only the recorded outputs in `gpt-input.md`. Where identical lines occur at multiple checkpoints, I quote them once and identify the checkpoints and files to which they apply.

## EXP-U36-01 — Tags after changing a running qube's template

**Environment B: Present.** All four cases show tags and policy decisions changing before the running system changes.

| Case | Comparison | Verdict | Observed change |
|---|---|---|---|
| A | A1 → A2 | Present | Whonix tags removed; GetDate changes from deny to allow. |
| A | A6 → A7 | Present, with an identity-evidence limitation | The tag and policy change repeats. |
| B | B1 → B2 | Present | Whonix tags added; ConnectCheck changes from deny to allow. |
| K | K1 → K2 | Present | `sdwdate-gui-client` added; ConnectCheck changes from deny to allow. |
| K | K4 → K5 | Present | `sdwdate-gui-client` removed; ConnectCheck changes from allow to deny. |
| N | N1 → N2 | Present | Whonix tags removed from the named disposable; GetDate changes from deny to allow. |

### Case A — A1 to A2

**Source: `proof-raw/01/01-B1-B-u36v.log`**

At A1:

```text
STATE [A1] e2e-u36v-ws power=Running xid=6
    prefs: active_template          D  whonix-workstation-18
    prefs: template                 -  whonix-workstation-18
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client
POLICY qubes.GetDate e2e-u36v-ws -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
```

At A2:

```text
STATE [A2] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: template                 -  fedora-44-xfce
    tags: audiovm-dom0 guivm-dom0
POLICY qubes.GetDate e2e-u36v-ws -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
```

Both A1 and A2 contain these identical identity and root-source lines:

```text
18
VERSION_ID="13" ID=debian
whonix-workstation-18
aa871966-0e1b-4883-b272-6d560227825f
qubes_dom0/vm-whonix-workstation-18-root
```

The GetDate call changes from `Request refused` and `guest_rc=126` at A1 to:

```text
2026-12-17T16:26:03+00:00
guest_rc=0
```

The running system, boot ID and root source remained unchanged while the tags and effective decision changed.

### Case A — A6 to A7

**Source: `proof-raw/01/01-B2-B-u36v.log`**

At A6:

```text
STATE [A6] e2e-u36v-ws power=Running xid=6
    prefs: active_template          D  whonix-workstation-18
    prefs: template                 -  whonix-workstation-18
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client
POLICY qubes.GetDate e2e-u36v-ws -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
```

At A7:

```text
STATE [A7] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: template                 -  fedora-44-xfce
    tags: audiovm-dom0 guivm-dom0
POLICY qubes.GetDate e2e-u36v-ws -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
2026-12-17T16:28:41+00:00
guest_rc=0
```

The first-change behavior repeats with the same running XID and active template. **Evidence limitation:** neither A6 nor A7 includes a fresh `ident` or root-source measurement. Consequently, the repeated tag and policy change is directly established, but the full identity condition cannot be independently verified for this pair. A1–A2 establishes it for case A.

### Case B — B1 to B2

**Source: `proof-raw/01/01-B2-B-u36v.log`**

At B1:

```text
STATE [B1] e2e-u36v-fed power=Running xid=8
    prefs: active_template          D  fedora-44-xfce
    prefs: template                 -  fedora-44-xfce
    tags: audiovm-dom0 guivm-dom0
POLICY sdwdate-gui.ConnectCheck e2e-u36v-fed -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
Request refused
guest_rc=126
```

At B2:

```text
STATE [B2] e2e-u36v-fed power=Running xid=8
    prefs: active_template          -  fedora-44-xfce
    prefs: template                 -  whonix-workstation-18
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client
POLICY sdwdate-gui.ConnectCheck e2e-u36v-fed -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
y
guest_rc=0
```

Both checkpoints record:

```text
ID=fedora VERSION_ID=44
fedora-44-xfce
37741ff4-90e5-4323-b983-bddd903328b5
qubes_dom0/vm-fedora-44-xfce-root
```

The running Fedora system acquired both Whonix tags and received an actual `y` response.

### Case K — K1 to K2 and K4 to K5

**Source: `proof-raw/01/01-B2-B-u36v.log`**

At K1:

```text
STATE [K1] e2e-u36v-ks power=Running xid=9
    prefs: active_template          D  fedora-44-xfce
    tags: audiovm-dom0 guivm-dom0
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ks -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
Request refused
guest_rc=126
```

At K2:

```text
STATE [K2] e2e-u36v-ks power=Running xid=9
    prefs: active_template          -  fedora-44-xfce
    prefs: template                 -  e2e-u36v-kstpl
    tags: audiovm-dom0 guivm-dom0 sdwdate-gui-client
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ks -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
y
guest_rc=0
```

K1 and K2 share:

```text
ID=fedora VERSION_ID=44
fedora-44-xfce
f4277373-274a-4bbc-99ec-a8a73bc26ae2
qubes_dom0/vm-fedora-44-xfce-root
```

The reverse change is also present. At K4:

```text
STATE [K4] e2e-u36v-ks power=Running xid=10
    prefs: active_template          D  e2e-u36v-kstpl
    tags: audiovm-dom0 guivm-dom0 sdwdate-gui-client
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ks -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
y
guest_rc=0
```

At K5:

```text
STATE [K5] e2e-u36v-ks power=Running xid=10
    prefs: active_template          -  e2e-u36v-kstpl
    prefs: template                 -  fedora-44-xfce
    tags: audiovm-dom0 guivm-dom0
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ks -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
guest_rc=126
Request refused
```

K4 and K5 share:

```text
VERSION_ID="13" ID=debian
e2e-u36v-kstpl
518b6180-dbec-4080-8a80-ab93c179a822
qubes_dom0/vm-e2e-u36v-kstpl-root
```

Both directions satisfy the rule.

### Case N — N1 to N2

**Source: `proof-raw/01/01-B2-B-u36v.log`**

At N1:

```text
STATE [N1] e2e-u36v-wsnd power=Running xid=11
    prefs: active_template          D  e2e-u36v-wsdvm
    prefs: template                 -  e2e-u36v-wsdvm
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client
POLICY qubes.GetDate e2e-u36v-wsnd -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
Request refused
guest_rc=126
```

At N2:

```text
STATE [N2] e2e-u36v-wsnd power=Running xid=11
    prefs: active_template          -  e2e-u36v-wsdvm
    prefs: template                 -  e2e-u36v-fdvm
    tags: audiovm-dom0 guivm-dom0
POLICY qubes.GetDate e2e-u36v-wsnd -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
2026-12-17T16:32:35+00:00
guest_rc=0
```

Both checkpoints record:

```text
18
VERSION_ID="13" ID=debian
e2e-u36v-wsdvm
c719e724-c730-47eb-9c63-f5bf448253b1
qubes_dom0/vm-whonix-workstation-18-root
```

The named disposable retained its running system, boot ID and root source.

### Additional observations, without separate verdicts

**A3 — The confirmation dialog appeared while the change was pending.** Closing it without allowing the request resulted in refusal, `guest_rc=126`.

Source: `proof-raw/01/01-B-prompt1-B-u36v.log`

```text
STATE [A3] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: template                 -  fedora-44-xfce
DIALOG window id: 60817416
Operation execution
```

Source: `proof-raw/01/01-B-prompt2-B-u36v.log`

```text
DIALOG window id before closing: 60817416
DIALOG windows left after Escape: 0
CALL output:
guest_rc=126
Request refused
2026-12-17T16:27:44+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.OpenURL: e2e-u36v-ws -> e2e-u36v-peer: denied: denied by the user /etc/qubes/policy.d/90-default.policy:53
```

**A4, A5, A6, A8 and A9 — Tags and decisions.**

Source for all five checkpoints: `proof-raw/01/01-B2-B-u36v.log`.

| Step | Observation | Tags | Decisions |
|---|---|---|---|
| A4 | Successful qubesd restart; Fedora change still pending | Whonix tags restored | Whonix decisions restored |
| A5 | Second change, to Debian | Whonix tags retained | Whonix decisions retained |
| A6 | Change back to Whonix | Whonix tags retained | Whonix decisions retained |
| A8 | Halted; active template and root source now Fedora | Whonix tags absent | No `POLICY` results recorded at A8 |
| A9 | Started on Fedora | Whonix tags absent | Same decisions as A2 and A7 |

The state evidence is:

```text
QUBESD_AFTER_RESTART [A4]: active; Result=success NRestarts=0 ActiveState=active
STATE [A4] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: template                 -  fedora-44-xfce

STATE [A5] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: template                 -  debian-13-xfce

STATE [A6] e2e-u36v-ws power=Running xid=6
    prefs: active_template          D  whonix-workstation-18
    prefs: template                 -  whonix-workstation-18

STATE [A8] e2e-u36v-ws power=Halted xid=none
    prefs: active_template          D  fedora-44-xfce
    tags: audiovm-dom0 guivm-dom0
qubes_dom0/vm-fedora-44-xfce-root

STATE [A9] e2e-u36v-ws power=Running xid=7
    prefs: active_template          D  fedora-44-xfce
    tags: audiovm-dom0 guivm-dom0
ID=fedora VERSION_ID=44
793f9375-7594-4b9e-bf3f-829bfb2802bf
qubes_dom0/vm-fedora-44-xfce-root
```

A4, A5 and A6 each contain these same tag and decision lines:

```text
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client
POLICY qubes.GetDate e2e-u36v-ws -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:43]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:38]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:48]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: ask (6 targets offered, @dispvm offered: False, default: @dispvm:whonix-workstation-18-dvm) [/etc/qubes/policy.d/80-whonix.policy:40]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:24]
```

A9 contains:

```text
POLICY qubes.GetDate e2e-u36v-ws -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:53]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:49]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:60]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: allow target=@dispvm:whonix-workstation-18-dvm [/etc/qubes/policy.d/90-default.policy:52]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:25]
```

**B2, B3 and B4 — `gui-events-max-delay` was set to 100 at all three checkpoints.** It remained set after changing back to Fedora and after shutdown.

Source: `proof-raw/01/01-B2-B-u36v.log`. The following feature line occurs at B2, B3 and B4:

```text
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;gui-events-max-delay 100;
```

### Results of policy-allowed calls

The following table covers the actual test calls with recorded results. An `allow` policy evaluation alone does not establish that the service answered.

| Checkpoint | Allowed service | Actual result | Source file under `proof-raw/01/` |
|---|---|---|---|
| A1 | ConnectCheck | `y`, `guest_rc=0` | `01-B1-B-u36v.log` |
| A1 | Connect | `guest_rc=0`; no text payload | `01-B1-B-u36v.log` |
| A1 | NewStatus | `guest_rc=127` | `01-B1-B-u36v.log` |
| A2 | GetDate | `2026-12-17T16:26:03+00:00`, `guest_rc=0` | `01-B1-B-u36v.log` |
| A4 | ConnectCheck | `y`, `guest_rc=0` | `01-B2-B-u36v.log` |
| A4 | Connect | `guest_rc=0`; no text payload | `01-B2-B-u36v.log` |
| A4 | NewStatus | `guest_rc=127` | `01-B2-B-u36v.log` |
| A7 | GetDate | `2026-12-17T16:28:41+00:00`, `guest_rc=0` | `01-B2-B-u36v.log` |
| A9 | GetDate | `2026-12-17T16:29:26+00:00`, `guest_rc=0` | `01-B2-B-u36v.log` |
| B1 | GetDate | `2026-12-17T16:30:10+00:00`, `guest_rc=0` | `01-B2-B-u36v.log` |
| B2 | ConnectCheck | `y`, `guest_rc=0` | `01-B2-B-u36v.log` |
| B2 | Connect | `guest_rc=0`; no text payload | `01-B2-B-u36v.log` |
| B2 | NewStatus | `guest_rc=127` | `01-B2-B-u36v.log` |
| K2 | ConnectCheck | `y`, `guest_rc=0` | `01-B2-B-u36v.log` |
| K4 | ConnectCheck | `y`, `guest_rc=0` | `01-B2-B-u36v.log` |
| N1 | ConnectCheck | `y`, `guest_rc=0` | `01-B2-B-u36v.log` |
| N1 | Connect | `guest_rc=0`; no text payload | `01-B2-B-u36v.log` |
| N1 | NewStatus | `guest_rc=127` | `01-B2-B-u36v.log` |
| N2 | GetDate | `2026-12-17T16:32:35+00:00`, `guest_rc=0` | `01-B2-B-u36v.log` |

In particular, the logs distinguish permission from successful service execution. For example, at B2, `proof-raw/01/01-B2-B-u36v.log` records:

```text
POLICY whonix.NewStatus e2e-u36v-fed -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:24]
```

The corresponding call returns:

```text
guest_rc=127
```

All four allowed NewStatus calls ended with 127. The allowed Connect calls returned zero without a printed response. The policy-only evaluations, including OpenURL to `@dispvm` and Connect at K2 and K4, have no corresponding service output from which to establish an answer.

---

## EXP-U36-02 — Disposable creation and qubesd restart

| Path | Verdict | Relevant DispVM | Restart | Recovery |
|---|---|---|---|---|
| 1 | **Present** | `disp3642` | Failed, five restarts | Active after removal of stored property |
| 2 | **Present** | `disp1964` | Failed, five restarts | Active after removal of stored property |

### Path 1 — Present

**Source: `proof-raw/02/02-B-path1-B-u36v.log`**

The baseline satisfies the prerequisite:

```text
XML /var/lib/qubes/qubes.xml: no qube stores an active_template property
QUBESD_AFTER_RESTART [P1-0-baseline]: active; Result=success NRestarts=0 ActiveState=active
```

The disposable failed to start. **No system `ID=` was returned**, so there is no recorded booted system to identify.

```text
@dispvm:e2e-u36v-dvm1: Got empty response from qubesd. See journalctl in dom0 for details.
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp3642'
(rc=1)
new disposables: disp3642
STATE [P1-2-new] disp3642 power=Halted xid=none
```

The decisive XML and restart evidence is:

```text
XML /var/lib/qubes/qubes.xml: DispVM disp3642 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
QUBESD_AFTER_RESTART [P1-4]: failed; Result=exit-code NRestarts=5 ActiveState=failed
2026-12-17T16:34:35+00:00 dom0 qubesd[18405]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:34:36+00:00 dom0 systemd[1]: qubesd.service: Start request repeated too quickly.
```

**Recovery source: `proof-raw/02/02-B-recover-path1-B-u36v.log`**

```text
qubesd before: failed
backup=/root/e2e/EXP-U36-VER-GPT2/qubes.xml.before-fix-1797525332; removed the stored active_template from: ['disp3642']
qubesd after: active
XML /var/lib/qubes/qubes.xml: AppVM e2e-u36v-dvm1 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
```

The AppVM property remained after recovery. The relevant DispVM property was removed, and qubesd became active.

### Path 2 — Present

**Source: `proof-raw/02/02-B-path2-B-u36v.log`**

A preloaded disposable was waiting at P2-0:

```text
waiting preloaded disposable: disp3740
disp3740|DispVM|Paused|e2e-u36v-dvm2
```

The `@dispvm` call succeeded using the waiting disposable:

```text
ID=fedora
guest_rc=0
```

```text
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Using preloaded qube
```

The replacement was a different disposable, `disp1964`, which remained halted and had an in-progress preload flag:

```text
new disposables: disp1964
STATE [P2-2-new] disp1964 power=Halted xid=none
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;preload-dispvm-in-progress 1;
```

The replacement's XML entry and restart result establish the verdict:

```text
XML /var/lib/qubes/qubes.xml: DispVM disp1964 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
QUBESD_AFTER_RESTART [P2-4]: failed; Result=exit-code NRestarts=5 ActiveState=failed
2026-12-17T16:38:56+00:00 dom0 qubesd[21367]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:38:57+00:00 dom0 systemd[1]: qubesd.service: Start request repeated too quickly.
```

**Recovery source: `proof-raw/02/02-B-recover-path2-B-u36v.log`**

```text
qubesd before: failed
backup=/root/e2e/EXP-U36-VER-GPT2/qubes.xml.before-fix-1797525599; removed the stored active_template from: ['disp1964']
qubesd after: active
XML /var/lib/qubes/qubes.xml: AppVM e2e-u36v-dvm2 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
```

The final cleanup independently records a successful restart.

Source: `proof-raw/02/02-B-clean-B-u36v.log`

```text
XML /var/lib/qubes/qubes.xml: no qube stores an active_template property
QUBESD_AFTER_RESTART [02-final]: active; Result=success NRestarts=0 ActiveState=active
```

---

## EXP-U36-05 — Answers to the numbered questions

The two source files are:

- **Environment A:** `proof-raw/05/05-A-bare-metal host 2.log`
- **Environment B:** `proof-raw/05/05-B-u36v.log`

### 1. Checkpoints C0 through C4

In the tables, `dvma` means `e2e-u36v-dvma` and `dvmc` means `e2e-u36v-dvmc`. The policy columns identify the disposable template following `@dispvm:`.

**Environment A — `proof-raw/05/05-A-bare-metal host 2.log`**

| Checkpoint | qvm-prefs | SYSINFO | OpenURL target | VMShell target | Agree? |
|---|---|---|---|---|---|
| C0 | dvma | dvma | dvma | dvma | Yes |
| C1 | dvmc | dvma | dvma | dvma | No |
| C2 | dvmc | dvmc | dvmc | dvmc | Yes |
| C3 | dvma | dvmc | dvmc | dvmc | No |
| C4 | dvma | dvma | dvma | dvma | Yes |

**Environment B — `proof-raw/05/05-B-u36v.log`**

| Checkpoint | qvm-prefs | SYSINFO | OpenURL target | VMShell target | Agree? |
|---|---|---|---|---|---|
| C0 | dvma | dvma | dvma | dvma | Yes |
| C1 | dvmc | dvma | dvma | dvma | No |
| C2 | dvmc | dvmc | dvmc | dvmc | Yes |
| C3 | dvma | dvmc | dvmc | dvmc | No |
| C4 | dvma | dvma | dvma | dvma | Yes |

The following evidence lines occur identically in **both** `proof-raw/05/05-A-bare-metal host 2.log` and `proof-raw/05/05-B-u36v.log`.

**C0 and C4:**

```text
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvma template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:102]
```

**C1:**

```text
qvm-prefs: template=e2e-u36v-dvmc default_dispvm=e2e-u36v-dvmc
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvma template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:102]
```

**C2:**

```text
qvm-prefs: template=e2e-u36v-dvmc default_dispvm=e2e-u36v-dvmc
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvmc template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvmc [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvmc [/etc/qubes/policy.d/90-default.policy:102]
```

**C3:**

```text
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvmc template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvmc [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvmc [/etc/qubes/policy.d/90-default.policy:102]
```

### 2. Actual disposable used in step 05-5

**Environment A:** `disp8526` came from `e2e-u36v-dvma`. Yes, this agrees with the C4 preference immediately before the call.

Source: `proof-raw/05/05-A-bare-metal host 2.log`

```text
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
```

```text
disp8526
dvma
guest_rc=0
```

```text
2026-12-17T03:00:34+00:00 bare-metal host 2 qrexec-policy-daemon[1923]: qrexec: qubes.VMShell+: e2e-u36v-ndisp -> @dispvm: allowed to @dispvm:e2e-u36v-dvma
```

**Environment B:** `disp4474` came from `e2e-u36v-dvma`. Yes, this also agrees with the C4 preference.

Source: `proof-raw/05/05-B-u36v.log`

```text
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
```

```text
disp4474
dvma
guest_rc=0
```

```text
2026-12-17T16:41:49+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.VMShell+: e2e-u36v-ndisp -> @dispvm: allowed to @dispvm:e2e-u36v-dvma
```

Neither environment records an actual disposable call at C1 or C3. The successful calls occurred after agreement had returned at C4.

### 3. Which description fits part 1?

- **Environment A: (i).**
- **Environment B: (i).**

The C1 and C3 lines quoted in question 1 show both `SYSINFO` and both policy targets retaining the previous disposable template. Agreement returns at C2 following the unrelated tag change, and at C4 following startup.

### 4. `qubes.NotifyUpdates` results

**Environment A — `proof-raw/05/05-A-bare-metal host 2.log`**

| Input | `guest_rc` | Journal result attributable to that input | `updates-available` | qubesd |
|---|---:|---|---|---|
| `1` | 0 | No error shown | 1 | Active |
| 4,300 ASCII digits | 0 | No error shown | 1 | Active |
| 4,301 ASCII digits | 1 | Unhandled exception, traceback, ValueError | Unset | Active |
| 4,500 ASCII digits | 1 | Unhandled exception, traceback, ValueError | Unset | Active |
| One non-ASCII digit | 1 | Permission denied for two-byte payload | Unset | Active |

The recorded conversion limit is:

```text
dom0 python 3.13.9 int_max_str_digits 4300
```

The `1` and 4,300-digit input blocks each contain:

```text
guest_rc=0
(rc=0)
qubesd: active; e2e-u36v-tpl updates-available: 1
```

The 4,301-digit block contains:

```text
guest_rc=1
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'e2e-u36v-upd' meth=b'qubes.NotifyUpdates' dest=b'dom0' arg=b'' len(untrusted_payload)=4301
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T03:01:18+00:00 bare-metal host 2 qubesd[3478037]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; e2e-u36v-tpl updates-available: unset
```

The 4,500-digit block contains:

```text
guest_rc=1
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: ERROR: unhandled exception while calling src=b'e2e-u36v-upd' meth=b'qubes.NotifyUpdates' dest=b'dom0' arg=b'' len(untrusted_payload)=4500
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: Traceback (most recent call last):
2026-12-17T03:01:19+00:00 bare-metal host 2 qubesd[3478037]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4500 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; e2e-u36v-tpl updates-available: unset
```

The non-ASCII digit block contains:

```text
guest_rc=1
2026-12-17T03:01:20+00:00 bare-metal host 2 qubesd[3478037]: WARNING: permission denied for call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 2 bytes
qubesd: active; e2e-u36v-tpl updates-available: unset
```

**Environment B — `proof-raw/05/05-B-u36v.log`**

| Input | `guest_rc` | Journal result attributable to that input | `updates-available` | qubesd |
|---|---:|---|---|---|
| `1` | 0 | No error shown | 1 | Active |
| 4,300 ASCII digits | 0 | No error shown | 1 | Active |
| 4,301 ASCII digits | 1 | Unhandled exception, traceback, ValueError | Unset | Active |
| 4,500 ASCII digits | 1 | Unhandled exception, traceback, ValueError | Unset | Active |
| One non-ASCII digit | 2 | ProtocolError warning and traceback | Unset | Active |

The recorded conversion limit is:

```text
dom0 python 3.13.9 int_max_str_digits 4300
```

The `1` and 4,300-digit input blocks each contain:

```text
guest_rc=0
(rc=0)
qubesd: active; e2e-u36v-tpl updates-available: 1
```

The 4,301-digit block contains:

```text
guest_rc=1
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: ERROR app[22691]: failed call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 4301 bytes due to 'unhandled exception'
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: Traceback (most recent call last):
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; e2e-u36v-tpl updates-available: unset
```

The 4,500-digit block contains:

```text
guest_rc=1
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: ERROR app[22691]: failed call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 4500 bytes due to 'unhandled exception'
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: Traceback (most recent call last):
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4500 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; e2e-u36v-tpl updates-available: unset
```

The non-ASCII digit block contains:

```text
guest_rc=2
2026-12-17T16:43:14+00:00 dom0 qubesd[22691]: WARNING app[22691]: failed call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 2 bytes due to ProtocolError('Update count is not a digit')
2026-12-17T16:43:14+00:00 dom0 qubesd[22691]: Traceback (most recent call last):
2026-12-17T16:43:14+00:00 dom0 qubesd[22691]:     raise ProtocolError(reason)
2026-12-17T16:43:14+00:00 dom0 qubesd[22691]: qubes.exc.ProtocolError: Update count is not a digit
qubesd: active; e2e-u36v-tpl updates-available: unset
```

In both environments, the journal excerpts for later inputs repeat some entries from the preceding input. The timestamps and payload lengths distinguish those repeated entries from the new errors. In particular, the repeated 4,500-digit ValueError in the non-ASCII block does not belong to the two-byte input.

### 5. Which description fits part 2?

- **Environment A: (i).**
- **Environment B: (i).**

In both environments, the 4,300-digit input returned zero and set `updates-available` to 1. Both longer ASCII inputs returned 1, produced unhandled exceptions, and left `updates-available` unset. qubesd remained active throughout.

The non-ASCII input distinguishes the builds: environment A returned 1 with a permission-denied warning; environment B returned 2 with a ProtocolError and traceback.

---

## EXP-U36-06 — Logging checks

| Part | Environment B result |
|---|---|
| (a) Interleaved file records | **Absent** |
| (b) Successful acknowledgement despite full filesystem | **Present** |
| (c) Missing journal records during paired run | **Inconclusive under the stated rule** |
| (d) Priority-0 console broadcast | **Present** |
| (e) Relative file destination | **`/home/user/relative.log`** |

The recorded tests used a test policy. The shipped-policy probe was refused.

Source: `proof-raw/06/06-B1-B-u36v.log`

```text
no qubes.Log line in /etc/qubes/policy.d
POLICY qubes.Log e2e-u36v-snd1 -> e2e-u36v-logvm: deny (no matching rule found)
Request refused
guest_rc=126
```

### (a) Absent — No interleaved records observed

**Source: `proof-raw/06/06-B1-B-u36v.log`**

| Run | Sender 1 OK | Sender 2 OK | Total lines | S1 starts | S2 starts | Neither | S2 anywhere | S2 inside S1 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 3,001 | 301 | 3,300 | 3,000 | 300 | 0 | 300 | 0 |
| 2 | 3,001 | 301 | 3,300 | 3,000 | 300 | 0 | 300 | 0 |
| 3 | 3,001 | 301 | 3,300 | 3,000 | 300 | 0 | 300 | 0 |

The acknowledgement lines are:

```text
RUN 1 OK replies: e2e-u36v-snd1=3001 for 3000 lines, e2e-u36v-snd2=301 for 300 lines
RUN 2 OK replies: e2e-u36v-snd1=3001 for 3000 lines, e2e-u36v-snd2=301 for 300 lines
RUN 3 OK replies: e2e-u36v-snd1=3001 for 3000 lines, e2e-u36v-snd2=301 for 300 lines
```

Each run contains the following identical count block:

```text
lines: 3300
starting with 'e2e-u36v-snd1 <': 3000
starting with 'e2e-u36v-snd2 <': 300
starting with neither: 0
S2 records anywhere: 300
S2 records inside a e2e-u36v-snd1 line: 0
```

The separate observation that one long line involved multiple writes does not change the verdict:

```text
write() calls to the log file for one 3,950-byte line: 33
```

The decision rule concerns observed record interleaving, which none of the three runs exhibited.

### (b) Present — Acknowledged lines were not stored

**Source: `proof-raw/06/06-B2-B-u36v.log`**

The filesystem was full:

```text
tmpfs              65536 65536         0 100% /mnt/e2e-u36v-full
```

Sender 1 submitted two lines and received:

```text
OK
OK
OK
guest_rc=0
```

Sender 2 submitted one line and received:

```text
OK
OK
guest_rc=0
```

The subsequent file and journal inspection produced only the empty-file listing and return status, with no matching journal entries:

```text
-rw-r--r--. 1 user user 0 Dec 17 16:47 /mnt/e2e-u36v-full/e2e-u36v.log
(rc=0)
```

After space was freed, the control line was successfully stored:

```text
tmpfs              65536     0     65536   0% /mnt/e2e-u36v-full
```

```text
-rw-r--r--. 1 user user 43 Dec 17 16:47 /mnt/e2e-u36v-full/e2e-u36v.log
e2e-u36v-snd1 <6> line after freeing space
```

The successful control satisfies the rule's final prerequisite.

### (c) Inconclusive — Neither specified verdict is satisfied

**Source: `proof-raw/06/06-B3-B-u36v.log`**

| Run | S1 acknowledged | S2 acknowledged | S1 stored | S2 stored |
|---|---:|---:|---:|---:|
| Default journald, paired | 200,001 | 151 | 35,000 | 0 |
| Default journald, S2 alone | — | 151 | 0 | 0 |
| Rate limiting off, paired | 200,001 | 151 | 200,000 | 150 |

The default configuration and paired run show:

```text
journald.conf: no settings outside comments
-- default-journald (receiver clock 1797526097)
```

```text
OK replies: e2e-u36v-snd1=200001 for 200000 lines, e2e-u36v-snd2=151 for 150 lines
S1 lines in the journal: 35000
S2 lines in the journal: 0
```

The single-sender control shows:

```text
== 06-3b: the second sender alone
OK replies: e2e-u36v-snd2=151 for 150 lines
```

```text
S1 lines in the journal: 0
S2 lines in the journal: 0
```

With rate limiting off:

```text
RateLimitIntervalSec=0
RateLimitBurst=0
```

```text
OK replies: e2e-u36v-snd1=200001 for 200000 lines, e2e-u36v-snd2=151 for 150 lines
S1 lines in the journal: 200000
S2 lines in the journal: 150
missing S2 sequence numbers:
```

The paired-run loss disappeared with journald rate limiting disabled. However, the rule requires all 150 lines to be stored in the default-settings single-sender control before assigning **present**. That control stored zero. The **absent** condition also fails because the default paired run stored zero rather than 150.

Thus, the recorded results show dependence on the rate-limiting configuration in the paired comparison, but do not establish the particular two-sender effect required by the rule.

**Suppressed messages:** No actual `Suppressed` lines appear in any of the three inspection results. Each proceeds directly from:

```text
journald lines about suppressed messages:
unit fields of one entry per sender:
```

**Unit fields:** In the default paired run, the available S1 entry shows:

```text
    _UID=1000
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_SLICE=user-1000.slice
    _SYSTEMD_SESSION=3
    _SYSTEMD_UNIT=session-3.scope
(no entry from e2e-u36v-snd2 to inspect)
```

The single-sender control also reports:

```text
(no entry from e2e-u36v-snd2 to inspect)
```

With rate limiting off, both senders have identical recorded fields:

```text
    _UID=1000
    _SYSTEMD_SESSION=3
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_UNIT=session-3.scope
    _SYSTEMD_SLICE=user-1000.slice
    _UID=1000
    _SYSTEMD_SESSION=3
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_UNIT=session-3.scope
    _SYSTEMD_SLICE=user-1000.slice
```

### (d) Present — Priority-0 line broadcast to the console

**Source: `proof-raw/06/06-B4-B-u36v.log`**

The second `who` output establishes the required console login:

```text
root     hvc0         2026-12-17 16:49
```

The console capture contains:

```text
Broadcast message from systemd-journald@e2e-u36v-logvm (Thu 2026-12-17 16:50:04 UTC):

qubes.Log(e2e-u36v-snd1)[2244]: <0>e2e-u36v priority 0 test line
```

The dom0 console log independently records:

```text
[2026-12-17 16:50:04] Broadcast message from systemd-journald@e2e-u36v-logvm (Thu 2026-12-17 16:50:04 UTC):
```

```text
[2026-12-17 16:50:04] qubes.Log(e2e-u36v-snd1)[2244]: <0>e2e-u36v priority 0 test line
```

Both conditions of the present verdict are satisfied.

### (e) Absolute destination: `/home/user/relative.log`

**Source: `proof-raw/06/06-B5-B-u36v.log`**

```text
ls: cannot access '/relative.log': No such file or directory
-rw-r--r--. 1 user user 42 Dec 17 16:51 /home/user/relative.log
e2e-u36v-snd1 <6> relative path test line
```

The line was stored in the receiver user's home directory.

---

## Environment A applicability for EXP-U36-01, EXP-U36-02 and EXP-U36-06

| Item | Environment A result |
|---|---|
| EXP-U36-01 | **Not run** |
| EXP-U36-02 | **Not run** |
| EXP-U36-06 | **Not run** |

Source: the recorded-facts paragraph in `gpt-input.md`:

> Items EXP-U36-01, EXP-U36-02 and EXP-U36-06 ran only in environment B.

The supplied file contains no P-A output establishing the additional conditions required for a **not applicable on this build** verdict. That verdict therefore cannot be assigned from these records.
