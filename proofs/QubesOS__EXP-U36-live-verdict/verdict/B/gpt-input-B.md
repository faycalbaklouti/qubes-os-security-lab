# Four functional checks on Qubes OS: decision rules and recorded outputs

For each of the items EXP-U36-01, EXP-U36-02 and EXP-U36-06 below, apply its decision rule to the recorded outputs listed under it and answer present, absent or partly present, or another result that the rule itself names (such as "not applicable on this build", "inconclusive" or "not run"), separately for each part the rule judges, quoting the lines from the outputs that the decision rests on together with the name of the file each line comes from. For item EXP-U36-05, answer its numbered questions instead, in the same way. Base every answer only on the recorded outputs in this file.

Recorded facts for every item: the outputs below come from environment B, the Qubes OS R4.4 development build (Qubes release 4.4.1 (Rdevel), qubes-core-dom0 4.4.1-1.99.fc41, updated from the rdevel current-testing repository on 17 December 2026), installed from the signed development ISO Qubes-devel.202612061907 in a nested virtual machine (KSM off on the virtualization host and in dom0). Items EXP-U36-01, EXP-U36-02 and EXP-U36-06 ran only in environment B. For item EXP-U36-05 the file also contains the recorded output of environment A (Qubes OS 4.3.2 on bare metal, qubes-core-dom0 4.3.53-1.fc41, KSM off), taken from an earlier run of the same script. In item EXP-U36-02, the recovery step ran once after path 1 and once after path 2; its two logs are named after the path.

## EXP-U36-01

### Decision rule (from the test plan)

Decision rule. Judge each case at its first-change step, comparing it with the step before: A2 and A7 for case A, B2 for case B, K2 and K5 for case K, N2 for case N.

- Present (the tags follow the newly set template): at the first-change step `active_template` still names the template the qube runs, `ident` shows the same system, boot_id and root volume source as the step before, and the tags have changed to those of the new template. At least one `POLICY` line or call result changed with them, for example `qubes.GetDate` refused before and answered after, or `sdwdate-gui.ConnectCheck` refused before and answered after.
- Absent (the tags follow the running template): the tags, `POLICY` lines and call results at the first-change step are the same as at the step before. They change only after the shutdown (A8 and A9, B4, K3 and K4, N3), once the new template is in use.
- Partly present: the tags change but no decision and no call result changes, or only some of the cases A, B, K and N show the change. Say which.
- Inconclusive: the template change was refused, `active_template` doesn't name the running template, or the qube restarted between the two steps (its boot_id changed). Repeat the case once; if it happens again, report it as inconclusive.

Report also, without a verdict: the tags and decisions after the qubesd restart (A4), after the second change (A5), after the change back (A6), after the shutdown and at the next start (A8, A9); whether `gui-events-max-delay` is set after B2, B3 and B4; whether the confirmation dialog appeared in A3 while the change was pending, and what the call returned after the dialog was closed. For every call that the policy allowed, say whether the service in the target actually answered (a date, a `y` or a connection in the output), or whether the call ended with a non-zero `guest_rc` such as 127.

On A: "not applicable on this build" if P-A shows no `active_template` property and the template change of the running qube `e2e-u36v-g1` is refused (non-zero exit status, template unchanged). If P-A shows the change accepted, report that, and "not run: no Whonix template on this host".

### Recorded output

#### proof-raw/01/01-B1-B-u36v.log

```text
# 01-B1: tags of a running qube after its template is changed (setup and first change)
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:24:51Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
== 01-0: preconditions
anon-whonix|AppVM|Halted|whonix-workstation-18|sys-whonix
debian-13-xfce|TemplateVM|Halted|-|-
default-dvm|AppVM|Halted|fedora-44-xfce|sys-firewall
default-mgmt-dvm|AppVM|Halted|fedora-44-xfce|-
disp2346|DispVM|Paused|default-dvm|sys-firewall
fedora-44-xfce|TemplateVM|Halted|-|-
personal|AppVM|Halted|fedora-44-xfce|sys-firewall
sys-firewall|DispVM|Running|default-dvm|sys-net
sys-net|AppVM|Running|fedora-44-xfce|-
sys-whonix|AppVM|Running|whonix-gateway-18|sys-firewall
untrusted|AppVM|Halted|fedora-44-xfce|sys-firewall
vault|AppVM|Halted|fedora-44-xfce|-
whonix-gateway-18|TemplateVM|Halted|-|-
whonix-workstation-18|TemplateVM|Halted|-|-
whonix-workstation-18-dvm|AppVM|Halted|whonix-workstation-18|sys-whonix
work|AppVM|Halted|fedora-44-xfce|sys-firewall
clockvm=sys-net state=Running
/etc/qubes/policy.d/50-config-updates.policy:1:qubes.UpdatesProxy * @tag:whonix-updatevm @default allow target=sys-whonix
/etc/qubes/policy.d/50-config-updates.policy:2:qubes.UpdatesProxy * @tag:whonix-updatevm @anyvm deny
/etc/qubes/policy.d/80-whonix.policy:6:sdwdate-gui.Connect      *   @tag:sdwdate-gui-client @tag:sdwdate-gui-server allow  autostart=no notify=no
/etc/qubes/policy.d/80-whonix.policy:7:sdwdate-gui.ConnectCheck *   @tag:sdwdate-gui-client @tag:sdwdate-gui-server allow  autostart=no notify=no
/etc/qubes/policy.d/80-whonix.policy:9:sdwdate-gui.Connect      *   @anyvm                  @anyvm                  deny
/etc/qubes/policy.d/80-whonix.policy:10:sdwdate-gui.ConnectCheck *   @anyvm                  @anyvm                  deny
/etc/qubes/policy.d/80-whonix.policy:14:sdwdate.Connect      *   @tag:sdwdate-gui-client @tag:sdwdate-gui-server allow  autostart=no notify=no
/etc/qubes/policy.d/80-whonix.policy:15:sdwdate.ConnectCheck *   @tag:sdwdate-gui-client @tag:sdwdate-gui-server allow  autostart=no notify=no
/etc/qubes/policy.d/80-whonix.policy:17:sdwdate.Connect      *   @anyvm                  @anyvm                  deny
/etc/qubes/policy.d/80-whonix.policy:18:sdwdate.ConnectCheck *   @anyvm                  @anyvm                  deny
/etc/qubes/policy.d/80-whonix.policy:20:whonix.SdwdateStatus +         @tag:anon-gateway @tag:anon-vm      allow  autostart=no notify=no
/etc/qubes/policy.d/80-whonix.policy:21:whonix.SdwdateStatus +         @tag:anon-gateway @default          deny   notify=no
/etc/qubes/policy.d/80-whonix.policy:22:whonix.SdwdateStatus +         @anyvm            @anyvm            deny
/etc/qubes/policy.d/80-whonix.policy:24:whonix.NewStatus     *         @tag:anon-vm      @tag:anon-gateway allow  autostart=no
/etc/qubes/policy.d/80-whonix.policy:25:whonix.NewStatus     *         @anyvm            @anyvm            deny
/etc/qubes/policy.d/80-whonix.policy:27:whonix.GatewayCommand +restart @tag:anon-gateway @tag:anon-vm      allow  autostart=no
/etc/qubes/policy.d/80-whonix.policy:28:whonix.GatewayCommand +stop    @tag:anon-gateway @tag:anon-vm      allow  autostart=no
/etc/qubes/policy.d/80-whonix.policy:29:whonix.GatewayCommand +showlog @tag:anon-gateway @tag:anon-vm      allow  autostart=no
/etc/qubes/policy.d/80-whonix.policy:30:whonix.GatewayCommand *        @anyvm            @anyvm            deny
/etc/qubes/policy.d/80-whonix.policy:35:qubes.OpenInVM        *        @tag:anon-vm      @dispvm           ask    default_target=@dispvm
/etc/qubes/policy.d/80-whonix.policy:36:qubes.OpenInVM        *        @tag:anon-vm      @tag:anon-vm      ask
/etc/qubes/policy.d/80-whonix.policy:37:qubes.OpenInVM        *        @tag:anon-vm      @default          ask
/etc/qubes/policy.d/80-whonix.policy:38:qubes.OpenInVM        *        @tag:anon-vm      @anyvm            deny
/etc/qubes/policy.d/80-whonix.policy:40:qubes.OpenURL         *        @tag:anon-vm      @dispvm           ask    default_target=@dispvm
/etc/qubes/policy.d/80-whonix.policy:41:qubes.OpenURL         *        @tag:anon-vm      @tag:anon-vm      ask
/etc/qubes/policy.d/80-whonix.policy:42:qubes.OpenURL         *        @tag:anon-vm      @default          ask
/etc/qubes/policy.d/80-whonix.policy:43:qubes.OpenURL         *        @tag:anon-vm      @anyvm            deny
/etc/qubes/policy.d/80-whonix.policy:45:qubes.StartApp        *        @tag:anon-vm      @dispvm           ask    default_target=@dispvm
/etc/qubes/policy.d/80-whonix.policy:46:qubes.StartApp        *        @tag:anon-vm      @tag:anon-vm      ask
/etc/qubes/policy.d/80-whonix.policy:47:qubes.StartApp        *        @tag:anon-vm      @default          ask
/etc/qubes/policy.d/80-whonix.policy:48:qubes.StartApp        *        @tag:anon-vm      @anyvm            deny
/etc/qubes/policy.d/90-default.policy:34:qubes.GetDate           *           @tag:anon-vm    @anyvm      deny
/etc/qubes/policy.d/90-default.policy:35:qubes.GetDate           *           @anyvm          @anyvm      allow target=dom0
/etc/qubes/policy.d/90-default.policy:48:qubes.OpenInVM          *           @anyvm          @dispvm     allow
/etc/qubes/policy.d/90-default.policy:49:qubes.OpenInVM          *           @anyvm          @anyvm      ask
/etc/qubes/policy.d/90-default.policy:52:qubes.OpenURL           *           @anyvm          @dispvm     allow
/etc/qubes/policy.d/90-default.policy:53:qubes.OpenURL           *           @anyvm          @anyvm      ask
/etc/qubes/policy.d/90-default.policy:59:qubes.StartApp          *           @anyvm          @dispvm     allow
/etc/qubes/policy.d/90-default.policy:60:qubes.StartApp          *           @anyvm          @anyvm      ask
/etc/qubes/policy.d/90-default.policy:71:# Upgrade all TemplateVMs through sys-whonix.
/etc/qubes/policy.d/90-default.policy:72:#qubes.UpdatesProxy     *    @type:TemplateVM        @default    allow target=sys-whonix
/etc/qubes/policy.d/90-default.policy:73:# Upgrade Whonix TemplateVMs through sys-whonix.
/etc/qubes/policy.d/90-default.policy:74:qubes.UpdatesProxy      *   @tag:whonix-updatevm    @default    allow target=sys-whonix
/etc/qubes/policy.d/90-default.policy:76:qubes.UpdatesProxy      *   @tag:whonix-updatevm    @anyvm      deny
$ qvm-start sys-whonix
Error: Starting qube failed: sys-whonix: Domain is already running
(rc=1)
UP sys-whonix xid=4
$ qvm-clone debian-13-xfce e2e-u36v-kstpl
e2e-u36v-kstpl: Cloning private volume
e2e-u36v-kstpl: Cloning root volume
(rc=0)
$ qvm-features e2e-u36v-kstpl kicksecure 1
(rc=0)
template used for case K: e2e-u36v-kstpl
$ qvm-create --class AppVM --template whonix-workstation-18 --label purple e2e-u36v-ws
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label green --property netvm= --property maxmem=1500 e2e-u36v-fed
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label blue --property netvm= --property maxmem=1500 e2e-u36v-peer
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 e2e-u36v-ks
(rc=0)
$ qvm-create --class AppVM --template whonix-workstation-18 --label purple --property template_for_dispvms=True e2e-u36v-wsdvm
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-fdvm
(rc=0)
$ qvm-create --class DispVM --template e2e-u36v-wsdvm --label purple e2e-u36v-wsnd
(rc=0)
STATE [01-0-created] e2e-u36v-ws power=Halted xid=none
    prefs: active_template          D  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  whonix-workstation-18
    prefs: template_for_dispvms     D  False
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
STATE [01-0-created] e2e-u36v-fed power=Halted xid=none
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
STATE [01-0-created] e2e-u36v-peer power=Halted xid=none
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
STATE [01-0-created] e2e-u36v-ks power=Halted xid=none
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
STATE [01-0-created] e2e-u36v-wsdvm power=Halted xid=none
    prefs: active_template          D  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  whonix-workstation-18
    prefs: template_for_dispvms     -  True
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
STATE [01-0-created] e2e-u36v-fdvm power=Halted xid=none
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     -  True
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
STATE [01-0-created] e2e-u36v-wsnd power=Halted xid=none
    prefs: active_template          D  e2e-u36v-wsdvm
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-wsdvm
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
== 01-A1: e2e-u36v-ws running on its original template
$ qvm-start e2e-u36v-ws
(rc=0)
UP e2e-u36v-ws xid=6
STATE [A1] e2e-u36v-ws power=Running xid=6
    prefs: active_template          D  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  whonix-workstation-18
    prefs: template_for_dispvms     D  False
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
[e2e-u36v-ws as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
18
VERSION_ID="13" ID=debian 
whonix-workstation-18
aa871966-0e1b-4883-b272-6d560227825f
package qubes-core-agent is not installed
qubes-core-agent	4.4.2-1+deb13u1+devel33
(rc=0)
$ qvm-volume info e2e-u36v-ws:root source
qubes_dom0/vm-whonix-workstation-18-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-ws -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:43]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:38]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:48]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: ask (6 targets offered, @dispvm offered: False, default: @dispvm:whonix-workstation-18-dvm) [/etc/qubes/policy.d/80-whonix.policy:40]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:24]
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
y
guest_rc=0
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
guest_rc=0
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
guest_rc=127
(rc=0)
2026-12-17T16:25:58+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate: e2e-u36v-ws -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:34
2026-12-17T16:25:59+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck+: e2e-u36v-ws -> sys-whonix: allowed to sys-whonix
2026-12-17T16:26:00+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect+: e2e-u36v-ws -> sys-whonix: allowed to sys-whonix
2026-12-17T16:26:00+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.WindowIconUpdater+: e2e-u36v-ws -> dom0: allowed to dom0
2026-12-17T16:26:00+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus+: e2e-u36v-ws -> sys-whonix: allowed to sys-whonix
== 01-A2: first template change while it runs: whonix-workstation-18 -> fedora-44-xfce
$ qvm-prefs e2e-u36v-ws template fedora-44-xfce
(rc=0)
STATE [A2] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
[e2e-u36v-ws as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
18
VERSION_ID="13" ID=debian 
whonix-workstation-18
aa871966-0e1b-4883-b272-6d560227825f
package qubes-core-agent is not installed
qubes-core-agent	4.4.2-1+deb13u1+devel33
(rc=0)
$ qvm-volume info e2e-u36v-ws:root source
qubes_dom0/vm-whonix-workstation-18-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-ws -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:53]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:49]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:60]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: allow target=@dispvm:whonix-workstation-18-dvm [/etc/qubes/policy.d/90-default.policy:52]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:25]
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
2026-12-17T16:26:03+00:00
guest_rc=0
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
2026-12-17T16:26:02+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:26:03+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate+: e2e-u36v-ws -> @default: allowed to dom0
2026-12-17T16:26:03+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:26:03+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:26:03+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:9
2026-12-17T16:26:04+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:25
# END 01-B1 (leave e2e-u36v-ws running; next: 01-B-prompt1.sh, or 01-B2.sh if the dialog check is skipped)
```

#### proof-raw/01/01-B-prompt1-B-u36v.log

```text
# 01-A3 part 1: confirmation dialog for a call from the qube while the change is pending
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:26:56Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
2    0 root -     7859 user-early    hvc1 no -
3    0 root -     8272 manager-early -    no -
4    0 root -     7140 user          -    no -
5 1000 user seat0 8121 user          tty1 no -
6 1000 user -     8416 manager       -    no -
8715 /usr/bin/python3 /usr/bin/qrexec-policy-agent
STATE [A3] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
DIALOG window id: 60817416
Operation execution
# END 01-A3 part 1 (take the screenshot now, then run 01-B-prompt2.sh)
```

#### proof-raw/01/01-B-prompt2-B-u36v.log

```text
# 01-A3 part 2: close the dialog without allowing, then record the call result
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:27:42Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
DIALOG window id before closing: 60817416
DIALOG windows left after Escape: 0
CALL output:
guest_rc=126
Request refused
2026-12-17T16:27:08+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:09+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:10+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:11+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:12+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:13+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:14+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:15+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:16+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:17+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:18+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:19+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:20+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:21+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:22+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:23+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:24+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:25+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:26+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:27+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:28+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:29+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:30+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:32+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:33+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:34+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:35+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:36+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:37+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:38+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:39+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:40+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:41+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:42+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:43+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:44+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:44+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.OpenURL: e2e-u36v-ws -> e2e-u36v-peer: denied: denied by the user /etc/qubes/policy.d/90-default.policy:53
2026-12-17T16:27:45+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:46+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:27:47+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
STATE [A3-after] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
# END 01-A3 part 2
```

#### proof-raw/01/01-B2-B-u36v.log

```text
# 01-B2: later steps of case A, then cases B, K and N
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:28:35Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
template used for case K: e2e-u36v-kstpl
== 01-A4: qubesd restart while the change is pending
$ systemctl restart qubesd
(rc=0)
QUBESD_AFTER_RESTART [A4]: active; Result=success NRestarts=0 ActiveState=active 
2026-12-17T16:28:37+00:00 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
STATE [A4] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-ws -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:43]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:38]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:48]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: ask (6 targets offered, @dispvm offered: False, default: @dispvm:whonix-workstation-18-dvm) [/etc/qubes/policy.d/80-whonix.policy:40]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:24]
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
y
guest_rc=0
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
guest_rc=0
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
guest_rc=127
(rc=0)
2026-12-17T16:28:37+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck+: e2e-u36v-ws -> sys-whonix: allowed to sys-whonix
2026-12-17T16:28:37+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect+: e2e-u36v-ws -> sys-whonix: allowed to sys-whonix
2026-12-17T16:28:37+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate: e2e-u36v-ws -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:34
2026-12-17T16:28:38+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck+: e2e-u36v-ws -> sys-whonix: allowed to sys-whonix
2026-12-17T16:28:38+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect+: e2e-u36v-ws -> sys-whonix: allowed to sys-whonix
2026-12-17T16:28:38+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus+: e2e-u36v-ws -> sys-whonix: allowed to sys-whonix
== 01-A5: second change while it runs: -> debian-13-xfce
$ qvm-prefs e2e-u36v-ws template debian-13-xfce
(rc=0)
STATE [A5] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  debian-13-xfce
    prefs: template_for_dispvms     D  False
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-ws -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:43]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:38]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:48]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: ask (6 targets offered, @dispvm offered: False, default: @dispvm:whonix-workstation-18-dvm) [/etc/qubes/policy.d/80-whonix.policy:40]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:24]
== 01-A6: change back to the template it runs: -> whonix-workstation-18
$ qvm-prefs e2e-u36v-ws template whonix-workstation-18
(rc=0)
STATE [A6] e2e-u36v-ws power=Running xid=6
    prefs: active_template          D  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  whonix-workstation-18
    prefs: template_for_dispvms     D  False
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-ws -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:43]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:38]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:48]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: ask (6 targets offered, @dispvm offered: False, default: @dispvm:whonix-workstation-18-dvm) [/etc/qubes/policy.d/80-whonix.policy:40]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:24]
== 01-A7: first change again: -> fedora-44-xfce
$ qvm-prefs e2e-u36v-ws template fedora-44-xfce
(rc=0)
STATE [A7] e2e-u36v-ws power=Running xid=6
    prefs: active_template          -  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-ws -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:53]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:49]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:60]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: allow target=@dispvm:whonix-workstation-18-dvm [/etc/qubes/policy.d/90-default.policy:52]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:25]
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
2026-12-17T16:28:41+00:00
guest_rc=0
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
2026-12-17T16:28:40+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:28:41+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate+: e2e-u36v-ws -> @default: allowed to dom0
2026-12-17T16:28:41+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:28:41+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:28:41+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:9
2026-12-17T16:28:41+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:25
== 01-A8: shutdown
$ qvm-shutdown --wait --timeout 180 e2e-u36v-ws
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
STATE [A8] e2e-u36v-ws power=Halted xid=none
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
$ qvm-volume info e2e-u36v-ws:root source
qubes_dom0/vm-fedora-44-xfce-root
(rc=0)
== 01-A9: next start
$ qvm-start e2e-u36v-ws
(rc=0)
UP e2e-u36v-ws xid=7
STATE [A9] e2e-u36v-ws power=Running xid=7
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
[e2e-u36v-ws as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
ID=fedora VERSION_ID=44 
fedora-44-xfce
793f9375-7594-4b9e-bf3f-829bfb2802bf
qubes-core-agent-4.4.2-1.42.fc44.x86_64
(rc=0)
$ qvm-volume info e2e-u36v-ws:root source
qubes_dom0/vm-fedora-44-xfce-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-ws -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
POLICY qubes.OpenURL e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:53]
POLICY qubes.OpenInVM e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:49]
POLICY qubes.StartApp e2e-u36v-ws -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:60]
POLICY qubes.OpenURL e2e-u36v-ws -> @dispvm: allow target=@dispvm:whonix-workstation-18-dvm [/etc/qubes/policy.d/90-default.policy:52]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
POLICY whonix.NewStatus e2e-u36v-ws -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:25]
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
2026-12-17T16:29:26+00:00
guest_rc=0
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-ws as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
2026-12-17T16:29:26+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate+: e2e-u36v-ws -> @default: allowed to dom0
2026-12-17T16:29:27+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:29:28+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:9
2026-12-17T16:29:29+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus: e2e-u36v-ws -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:25
== 01-A10: restore the original template while halted
$ qvm-shutdown --wait --timeout 180 e2e-u36v-ws
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-prefs e2e-u36v-ws template whonix-workstation-18
(rc=0)
STATE [A10] e2e-u36v-ws power=Halted xid=none
    prefs: active_template          D  whonix-workstation-18
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  whonix-workstation-18
    prefs: template_for_dispvms     D  False
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
== 01-B1: e2e-u36v-fed running on fedora-44-xfce
$ qvm-start e2e-u36v-fed
(rc=0)
UP e2e-u36v-fed xid=8
STATE [B1] e2e-u36v-fed power=Running xid=8
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
[e2e-u36v-fed as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
ID=fedora VERSION_ID=44 
fedora-44-xfce
37741ff4-90e5-4323-b983-bddd903328b5
qubes-core-agent-4.4.2-1.42.fc44.x86_64
(rc=0)
$ qvm-volume info e2e-u36v-fed:root source
qubes_dom0/vm-fedora-44-xfce-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-fed -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
POLICY qubes.OpenURL e2e-u36v-fed -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:53]
POLICY qubes.OpenInVM e2e-u36v-fed -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:49]
POLICY qubes.StartApp e2e-u36v-fed -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:60]
POLICY qubes.OpenURL e2e-u36v-fed -> @dispvm: allow target=@dispvm:default-dvm [/etc/qubes/policy.d/90-default.policy:52]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-fed -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-fed -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
POLICY whonix.NewStatus e2e-u36v-fed -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:25]
[e2e-u36v-fed as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
2026-12-17T16:30:10+00:00
guest_rc=0
(rc=0)
[e2e-u36v-fed as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-fed as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-fed as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
2026-12-17T16:30:10+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate+: e2e-u36v-fed -> @default: allowed to dom0
2026-12-17T16:30:11+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-fed -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:30:12+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect: e2e-u36v-fed -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:9
2026-12-17T16:30:12+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus: e2e-u36v-fed -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:25
== 01-B2: first template change while it runs: fedora-44-xfce -> whonix-workstation-18
$ qvm-prefs e2e-u36v-fed template whonix-workstation-18
(rc=0)
STATE [B2] e2e-u36v-fed power=Running xid=8
    prefs: active_template          -  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  whonix-workstation-18
    prefs: template_for_dispvms     D  False
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;gui-events-max-delay 100;
[e2e-u36v-fed as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
ID=fedora VERSION_ID=44 
fedora-44-xfce
37741ff4-90e5-4323-b983-bddd903328b5
qubes-core-agent-4.4.2-1.42.fc44.x86_64
(rc=0)
$ qvm-volume info e2e-u36v-fed:root source
qubes_dom0/vm-fedora-44-xfce-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-fed -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
POLICY qubes.OpenURL e2e-u36v-fed -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:43]
POLICY qubes.OpenInVM e2e-u36v-fed -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:38]
POLICY qubes.StartApp e2e-u36v-fed -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:48]
POLICY qubes.OpenURL e2e-u36v-fed -> @dispvm: ask (7 targets offered, @dispvm offered: False, default: @dispvm:default-dvm) [/etc/qubes/policy.d/80-whonix.policy:40]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-fed -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-fed -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
POLICY whonix.NewStatus e2e-u36v-fed -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:24]
[e2e-u36v-fed as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-fed as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
y
guest_rc=0
(rc=0)
[e2e-u36v-fed as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
guest_rc=0
(rc=0)
[e2e-u36v-fed as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
guest_rc=127
(rc=0)
2026-12-17T16:30:14+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate: e2e-u36v-fed -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:34
2026-12-17T16:30:15+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck+: e2e-u36v-fed -> sys-whonix: allowed to sys-whonix
2026-12-17T16:30:15+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect+: e2e-u36v-fed -> sys-whonix: allowed to sys-whonix
2026-12-17T16:30:15+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus+: e2e-u36v-fed -> sys-whonix: allowed to sys-whonix
[sys-whonix as root]$ journalctl --no-pager -o short-iso --since -10min | grep -E 'e2e-u36v-fed' | tail -20
(rc=0)
== 01-B3: change back while it runs: -> fedora-44-xfce
$ qvm-prefs e2e-u36v-fed template fedora-44-xfce
(rc=0)
STATE [B3] e2e-u36v-fed power=Running xid=8
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;gui-events-max-delay 100;
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-fed -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
POLICY qubes.OpenURL e2e-u36v-fed -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:53]
POLICY qubes.OpenInVM e2e-u36v-fed -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:49]
POLICY qubes.StartApp e2e-u36v-fed -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:60]
POLICY qubes.OpenURL e2e-u36v-fed -> @dispvm: allow target=@dispvm:default-dvm [/etc/qubes/policy.d/90-default.policy:52]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-fed -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-fed -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
POLICY whonix.NewStatus e2e-u36v-fed -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:25]
== 01-B4: shutdown
$ qvm-shutdown --wait --timeout 180 e2e-u36v-fed
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
STATE [B4] e2e-u36v-fed power=Halted xid=none
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;gui-events-max-delay 100;
== 01-K1: e2e-u36v-ks running on fedora-44-xfce
$ qvm-start e2e-u36v-ks
(rc=0)
UP e2e-u36v-ks xid=9
STATE [K1] e2e-u36v-ks power=Running xid=9
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
[e2e-u36v-ks as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
ID=fedora VERSION_ID=44 
fedora-44-xfce
f4277373-274a-4bbc-99ec-a8a73bc26ae2
qubes-core-agent-4.4.2-1.42.fc44.x86_64
(rc=0)
$ qvm-volume info e2e-u36v-ks:root source
qubes_dom0/vm-fedora-44-xfce-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ks -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-ks -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
[e2e-u36v-ks as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
== 01-K2: first change while it runs: -> e2e-u36v-kstpl
$ qvm-prefs e2e-u36v-ks template e2e-u36v-kstpl
(rc=0)
STATE [K2] e2e-u36v-ks power=Running xid=9
    prefs: active_template          -  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-kstpl
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
[e2e-u36v-ks as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
ID=fedora VERSION_ID=44 
fedora-44-xfce
f4277373-274a-4bbc-99ec-a8a73bc26ae2
qubes-core-agent-4.4.2-1.42.fc44.x86_64
(rc=0)
$ qvm-volume info e2e-u36v-ks:root source
qubes_dom0/vm-fedora-44-xfce-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ks -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-ks -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
[e2e-u36v-ks as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
y
guest_rc=0
(rc=0)
== 01-K3: shutdown, then start on e2e-u36v-kstpl
$ qvm-shutdown --wait --timeout 180 e2e-u36v-ks
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
STATE [K3] e2e-u36v-ks power=Halted xid=none
    prefs: active_template          D  e2e-u36v-kstpl
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-kstpl
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
$ qvm-start e2e-u36v-ks
(rc=0)
UP e2e-u36v-ks xid=10
STATE [K4] e2e-u36v-ks power=Running xid=10
    prefs: active_template          D  e2e-u36v-kstpl
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-kstpl
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
[e2e-u36v-ks as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
VERSION_ID="13" ID=debian 
e2e-u36v-kstpl
518b6180-dbec-4080-8a80-ab93c179a822
package qubes-core-agent is not installed
qubes-core-agent	4.4.2-1+deb13u1+devel43
(rc=0)
$ qvm-volume info e2e-u36v-ks:root source
qubes_dom0/vm-e2e-u36v-kstpl-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ks -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-ks -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
[e2e-u36v-ks as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
y
guest_rc=0
(rc=0)
== 01-K5: first change while it runs: -> fedora-44-xfce
$ qvm-prefs e2e-u36v-ks template fedora-44-xfce
(rc=0)
STATE [K5] e2e-u36v-ks power=Running xid=10
    prefs: active_template          -  e2e-u36v-kstpl
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
[e2e-u36v-ks as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
VERSION_ID="13" ID=debian 
e2e-u36v-kstpl
518b6180-dbec-4080-8a80-ab93c179a822
package qubes-core-agent is not installed
qubes-core-agent	4.4.2-1+deb13u1+devel43
(rc=0)
$ qvm-volume info e2e-u36v-ks:root source
qubes_dom0/vm-e2e-u36v-kstpl-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY sdwdate-gui.ConnectCheck e2e-u36v-ks -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-ks -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
[e2e-u36v-ks as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
guest_rc=126
Request refused
(rc=0)
== 01-K6: shutdown
$ qvm-shutdown --wait --timeout 180 e2e-u36v-ks
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
STATE [K6] e2e-u36v-ks power=Halted xid=none
    prefs: active_template          D  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  fedora-44-xfce
    prefs: template_for_dispvms     D  False
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
== 01-N1: named disposable e2e-u36v-wsnd running on e2e-u36v-wsdvm
$ qvm-start e2e-u36v-wsnd
(rc=0)
UP e2e-u36v-wsnd xid=11
STATE [N1] e2e-u36v-wsnd power=Running xid=11
    prefs: active_template          D  e2e-u36v-wsdvm
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-wsdvm
    tags: anon-vm audiovm-dom0 guivm-dom0 sdwdate-gui-client 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
[e2e-u36v-wsnd as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
18
VERSION_ID="13" ID=debian 
e2e-u36v-wsdvm
c719e724-c730-47eb-9c63-f5bf448253b1
package qubes-core-agent is not installed
qubes-core-agent	4.4.2-1+deb13u1+devel33
(rc=0)
$ qvm-volume info e2e-u36v-wsnd:root source
qubes_dom0/vm-whonix-workstation-18-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-wsnd -> @default: deny [/etc/qubes/policy.d/90-default.policy:34]
POLICY qubes.OpenURL e2e-u36v-wsnd -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:43]
POLICY qubes.OpenInVM e2e-u36v-wsnd -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:38]
POLICY qubes.StartApp e2e-u36v-wsnd -> e2e-u36v-peer: deny [/etc/qubes/policy.d/80-whonix.policy:48]
POLICY qubes.OpenURL e2e-u36v-wsnd -> @dispvm: ask (6 targets offered, @dispvm offered: False, default: @dispvm:whonix-workstation-18-dvm) [/etc/qubes/policy.d/80-whonix.policy:40]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-wsnd -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:7]
POLICY sdwdate-gui.Connect e2e-u36v-wsnd -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:6]
POLICY whonix.NewStatus e2e-u36v-wsnd -> sys-whonix: allow target=sys-whonix [/etc/qubes/policy.d/80-whonix.policy:24]
[e2e-u36v-wsnd as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-wsnd as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
y
guest_rc=0
(rc=0)
[e2e-u36v-wsnd as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
guest_rc=0
(rc=0)
[e2e-u36v-wsnd as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
guest_rc=127
(rc=0)
2026-12-17T16:32:29+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate: e2e-u36v-wsnd -> @default: denied: denied by policy /etc/qubes/policy.d/90-default.policy:34
2026-12-17T16:32:31+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck+: e2e-u36v-wsnd -> sys-whonix: allowed to sys-whonix
2026-12-17T16:32:31+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect+: e2e-u36v-wsnd -> sys-whonix: allowed to sys-whonix
2026-12-17T16:32:32+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.WindowIconUpdater+: e2e-u36v-wsnd -> dom0: allowed to dom0
2026-12-17T16:32:32+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus+: e2e-u36v-wsnd -> sys-whonix: allowed to sys-whonix
== 01-N2: first change while it runs: -> e2e-u36v-fdvm
$ qvm-prefs e2e-u36v-wsnd template e2e-u36v-fdvm
(rc=0)
STATE [N2] e2e-u36v-wsnd power=Running xid=11
    prefs: active_template          -  e2e-u36v-wsdvm
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-fdvm
    tags: audiovm-dom0 guivm-dom0 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
[e2e-u36v-wsnd as root]$ cat /etc/whonix_version 2>/dev/null; grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\n' ' '; echo; qubesdb-read /qubes-base-template; cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-agent 2>/dev/null || dpkg-query -W qubes-core-agent 2>/dev/null
18
VERSION_ID="13" ID=debian 
e2e-u36v-wsdvm
c719e724-c730-47eb-9c63-f5bf448253b1
package qubes-core-agent is not installed
qubes-core-agent	4.4.2-1+deb13u1+devel33
(rc=0)
$ qvm-volume info e2e-u36v-wsnd:root source
qubes_dom0/vm-whonix-workstation-18-root
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.GetDate e2e-u36v-wsnd -> @default: allow target=dom0 [/etc/qubes/policy.d/90-default.policy:35]
POLICY qubes.OpenURL e2e-u36v-wsnd -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:53]
POLICY qubes.OpenInVM e2e-u36v-wsnd -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:49]
POLICY qubes.StartApp e2e-u36v-wsnd -> e2e-u36v-peer: ask (25 targets offered, e2e-u36v-peer offered: True, default: None) [/etc/qubes/policy.d/90-default.policy:60]
POLICY qubes.OpenURL e2e-u36v-wsnd -> @dispvm: allow target=@dispvm:whonix-workstation-18-dvm [/etc/qubes/policy.d/90-default.policy:52]
POLICY sdwdate-gui.ConnectCheck e2e-u36v-wsnd -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:10]
POLICY sdwdate-gui.Connect e2e-u36v-wsnd -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:9]
POLICY whonix.NewStatus e2e-u36v-wsnd -> sys-whonix: deny [/etc/qubes/policy.d/80-whonix.policy:25]
[e2e-u36v-wsnd as user]$ printf '%s' '' | timeout 30 qrexec-client-vm @default qubes.GetDate; echo guest_rc=$?
2026-12-17T16:32:35+00:00
guest_rc=0
(rc=0)
[e2e-u36v-wsnd as user]$ printf '%s' '' | timeout 20 qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-wsnd as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix sdwdate-gui.Connect; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
[e2e-u36v-wsnd as user]$ printf '%s' '' | timeout 8 qrexec-client-vm sys-whonix whonix.NewStatus; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
2026-12-17T16:32:34+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-wsnd -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:32:35+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-wsnd -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:32:35+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.GetDate+: e2e-u36v-wsnd -> @default: allowed to dom0
2026-12-17T16:32:35+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-wsnd -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:32:36+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.ConnectCheck: e2e-u36v-wsnd -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:10
2026-12-17T16:32:36+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: sdwdate-gui.Connect: e2e-u36v-wsnd -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:9
2026-12-17T16:32:36+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: whonix.NewStatus: e2e-u36v-wsnd -> sys-whonix: denied: denied by policy /etc/qubes/policy.d/80-whonix.policy:25
== 01-N3: shutdown
$ qvm-shutdown --wait --timeout 180 e2e-u36v-wsnd
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
STATE [N3] e2e-u36v-wsnd power=Halted xid=none
    prefs: active_template          D  e2e-u36v-fdvm
    prefs: default_dispvm           -  whonix-workstation-18-dvm
    prefs: netvm                    -  sys-whonix
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-fdvm
    tags: audiovm-dom0 guivm-dom0 
    features: gui-events-max-delay 100;menu-items systemcheck.desktop janondisttorbrowser.desktop anondist-torbrowser_update.desktop pcmanfm-qt.desktop lxqt-config.desktop qterminal.desktop;
# END 01-B2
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

### Recorded output

#### proof-raw/02/02-B-path1-B-u36v.log

```text
# 02-B path 1: dom0 asks for a disposable of a running disposable template with a pending template change
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:33:40Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
== P1-0: baseline
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-dvm1
(rc=0)
XML /var/lib/qubes/qubes.xml: no qube stores an active_template property
$ systemctl restart qubesd
(rc=0)
QUBESD_AFTER_RESTART [P1-0-baseline]: active; Result=success NRestarts=0 ActiveState=active 
2026-12-17T16:33:42+00:00 dom0 qubes.UpdateAppMenusFor+e2e-u36v-dvm1-dom0[17796]: Traceback (most recent call last):
2026-12-17T16:33:42+00:00 dom0 qubes.UpdateAppMenusFor+e2e-u36v-dvm1-dom0[17796]: FileNotFoundError: [Errno 2] No such file or directory
2026-12-17T16:33:42+00:00 dom0 qubes.UpdateAppMenusFor+e2e-u36v-dvm1-dom0[17796]: Traceback (most recent call last):
2026-12-17T16:33:42+00:00 dom0 qubes.UpdateAppMenusFor+e2e-u36v-dvm1-dom0[17796]:     raise qubesadmin.exc.QubesDaemonCommunicationError(
2026-12-17T16:33:42+00:00 dom0 qubes.UpdateAppMenusFor+e2e-u36v-dvm1-dom0[17796]: qubesadmin.exc.QubesDaemonCommunicationError: Failed to connect to qubesd service: [Errno 2] No such file or directory
2026-12-17T16:33:42+00:00 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
== P1-1: start e2e-u36v-dvm1 and change its template while it runs
$ qvm-start e2e-u36v-dvm1
(rc=0)
UP e2e-u36v-dvm1 xid=12
$ qvm-prefs e2e-u36v-dvm1 template debian-13-xfce
(rc=0)
STATE [P1-1] e2e-u36v-dvm1 power=Running xid=12
    prefs: active_template          -  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  debian-13-xfce
    prefs: template_for_dispvms     -  True
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
== P1-2: ask for a new disposable of e2e-u36v-dvm1
$ timeout 420 qvm-run -p --no-gui --dispvm=e2e-u36v-dvm1 grep -E ^ID= /etc/os-release
@dispvm:e2e-u36v-dvm1: Got empty response from qubesd. See journalctl in dom0 for details.
Traceback (most recent call last):
  File "/usr/bin/qvm-run", line 8, in <module>
    sys.exit(main())
             ~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_run.py", line 476, in main
    dispvm.cleanup()
    ~~~~~~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 570, in cleanup
    self.kill()
    ~~~~~~~~~^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 149, in kill
    self.qubesd_call(self._method_dest, "admin.vm.Kill")
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 107, in qubesd_call
    return self.app.qubesd_call(dest, method, arg, payload,
           ~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        payload_stream)
        ^^^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/app.py", line 989, in qubesd_call
    return self._parse_qubesd_response(return_data)
           ~~~~~~~~~~~~~~~~~~~~~~~~~~~^^^^^^^^^^^^^
  File "/usr/lib/python3.13/site-packages/qubesadmin/base.py", line 141, in _parse_qubesd_response
    raise exc_class(format_string, *args)
qubesadmin.exc.QubesVMNotStartedError: Domain is powered off: 'disp3642'
(rc=1)
new disposables: disp3642 
STATE [P1-2-new] disp3642 power=Halted xid=none
    prefs: active_template          -  fedora-44-xfce
    prefs: default_dispvm           D  fedora-44-xfce
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-dvm1
    tags: audiovm-dom0 disp-created-by-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
2026-12-17T16:34:17+00:00 dom0 qubesd[17983]: INFO vm.DispVM.disp3642[17983]: Creating directory: /var/lib/qubes/appvms/disp3642
2026-12-17T16:34:17+00:00 dom0 qubesd[17983]: INFO appmenus[17983]: Updating appmenus for 'disp3642' in 'dom0'
2026-12-17T16:34:17+00:00 dom0 qubesd[17983]: INFO appmenus[17983]: Updating appmenus for 'disp3642' in 'dom0'
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: INFO vm.DispVM.disp3642[17983]: Failed start, will kill the disposable
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: INFO vm.DispVM.disp3642[17983]: Begin kill
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: INFO vm.DispVM.disp3642[17983]: Failed startup of disposable with auto_cleanup=True will delete the domain
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: ERROR app[17983]: failed call b'admin.vm.Start'+b'' (b'dom0' → b'disp3642') with payload of 0 bytes due to 'unhandled exception'
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: Traceback (most recent call last):
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]:     if not template.template_for_dispvms:
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: AttributeError: 'TemplateVM' object has no attribute 'template_for_dispvms'
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: Traceback (most recent call last):
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: qubes.exc.QubesVMNotStartedError: Domain is powered off: 'disp3642'
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: Traceback (most recent call last):
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]:     if name in template.get_feat_preload():
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: AttributeError: 'TemplateVM' object has no attribute 'get_feat_preload'
2026-12-17T16:34:18+00:00 dom0 qubesd[17983]: INFO vm.DispVM.disp3642[17983]: Begin kill
== P1-3: what qubesd stored
XML /var/lib/qubes/qubes.xml: DispVM disp3642 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
XML /var/lib/qubes/qubes.xml: AppVM e2e-u36v-dvm1 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
== P1-4: qubesd restart
$ systemctl restart qubesd
Job for qubesd.service failed because the control process exited with error code.
See "systemctl status qubesd.service" and "journalctl -xeu qubesd.service" for details.
(rc=1)
QUBESD_AFTER_RESTART [P1-4]: failed; Result=exit-code NRestarts=5 ActiveState=failed 
2026-12-17T16:34:29+00:00 dom0 qubesd[18382]: Traceback (most recent call last):
2026-12-17T16:34:29+00:00 dom0 qubesd[18382]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:34:29+00:00 dom0 qubesd[18382]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:34:29+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:34:30+00:00 dom0 qubesd[18389]: Traceback (most recent call last):
2026-12-17T16:34:30+00:00 dom0 qubesd[18389]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:34:30+00:00 dom0 qubesd[18389]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:34:30+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:34:32+00:00 dom0 qubesd[18395]: Traceback (most recent call last):
2026-12-17T16:34:32+00:00 dom0 qubesd[18395]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:34:32+00:00 dom0 qubesd[18395]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:34:32+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:34:33+00:00 dom0 qubesd[18399]: Traceback (most recent call last):
2026-12-17T16:34:33+00:00 dom0 qubesd[18399]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:34:33+00:00 dom0 qubesd[18399]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:34:33+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:34:35+00:00 dom0 qubesd[18405]: Traceback (most recent call last):
2026-12-17T16:34:35+00:00 dom0 qubesd[18405]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:34:35+00:00 dom0 qubesd[18405]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:34:35+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:34:36+00:00 dom0 systemd[1]: qubesd.service: Start request repeated too quickly.
2026-12-17T16:34:36+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
# END 02-B path 1 (if qubesd is not active now, run 02-B-recover.sh before anything else)
```

#### proof-raw/02/02-B-recover-path1-B-u36v.log

```text
# 02-B recovery: remove the stored property that keeps qubesd from starting
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:35:32Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
qubesd before: failed
XML /var/lib/qubes/qubes.xml: DispVM disp3642 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
XML /var/lib/qubes/qubes.xml: AppVM e2e-u36v-dvm1 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
backup=/root/e2e/EXP-U36-VER-GPT2/qubes.xml.before-fix-1797525332; removed the stored active_template from: ['disp3642']
$ systemctl reset-failed qubesd
(rc=0)
$ systemctl start qubesd
(rc=0)
qubesd after: active
XML /var/lib/qubes/qubes.xml: AppVM e2e-u36v-dvm1 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
# END 02-B recovery
```

#### proof-raw/02/02-B-path2-B-u36v.log

```text
# 02-B path 2: a waiting preloaded disposable is used while its disposable template runs with a pending template change
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:36:09Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
== P2-pre: remove what path 1 left
$ qvm-kill disp3642
(rc=0)
$ qvm-remove -f disp3642
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-dvm1
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
STATE [P2-pre] e2e-u36v-dvm1 power=Halted xid=none
    prefs: active_template          D  debian-13-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  debian-13-xfce
    prefs: template_for_dispvms     -  True
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;
$ qvm-remove -f e2e-u36v-dvm1
(rc=0)
XML /var/lib/qubes/qubes.xml: no qube stores an active_template property
qubesd: active
== P2-0: disposable template with one preloaded disposable
$ qvm-create --class AppVM --template fedora-44-xfce --label red --property netvm= --property maxmem=1500 --property template_for_dispvms=True e2e-u36v-dvm2
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label green --property netvm= --property maxmem=1500 e2e-u36v-src
(rc=0)
$ qvm-prefs e2e-u36v-src default_dispvm e2e-u36v-dvm2
(rc=0)
$ qvm-features e2e-u36v-dvm2 preload-dispvm-max 1
(rc=0)
waiting preloaded disposable: disp3740
disp2346|DispVM|Paused|default-dvm
disp3740|DispVM|Paused|e2e-u36v-dvm2
e2e-u36v-wsnd|DispVM|Halted|e2e-u36v-fdvm
sys-firewall|DispVM|Running|default-dvm
== P2-1: start e2e-u36v-dvm2 and change its template while it runs
$ qvm-start e2e-u36v-dvm2
(rc=0)
UP e2e-u36v-dvm2 xid=14
$ qvm-prefs e2e-u36v-dvm2 template debian-13-xfce
(rc=0)
STATE [P2-1] e2e-u36v-dvm2 power=Running xid=14
    prefs: active_template          -  fedora-44-xfce
    prefs: default_dispvm           D  default-dvm
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  debian-13-xfce
    prefs: template_for_dispvms     -  True
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;preload-dispvm-max 1;preload-dispvm disp3740;
$ qvm-start e2e-u36v-src
(rc=0)
UP e2e-u36v-src xid=15
== P2-2: e2e-u36v-src uses its @dispvm
[e2e-u36v-src as user]$ printf 'grep -E ^ID= /etc/os-release\n' | timeout 180 qrexec-client-vm @dispvm qubes.VMShell; echo guest_rc=$?
ID=fedora
guest_rc=0
(rc=0)
new disposables: disp1964 
STATE [P2-2-new] disp1964 power=Halted xid=none
    prefs: active_template          -  fedora-44-xfce
    prefs: default_dispvm           D  fedora-44-xfce
    prefs: netvm                    -  None
    prefs: shutdown_timeout         D  60
    prefs: template                 -  e2e-u36v-dvm2
    tags: audiovm-dom0 guivm-dom0 
    features: menu-items qubes-run-terminal.desktop thunar.desktop org.mozilla.firefox.desktop xfce-settings-manager.desktop;preload-dispvm-in-progress 1;
2026-12-17T16:38:06+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.VMShell+: e2e-u36v-src -> @dispvm: allowed to @dispvm:e2e-u36v-dvm2
2026-12-17T16:38:13+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.WindowIconUpdater+: e2e-u36v-src -> dom0: allowed to dom0
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Requesting preloaded qube
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO vm.AppVM.e2e-u36v-dvm2[18614]: Removing qube(s) from preloaded list because qube was requested: 'disp3740'
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Libvirt event received for domain: Resumed: Unpaused
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Unpaused preloaded qube will be marked as used
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Using preloaded qube
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO appmenus[18614]: Updating appmenus for 'disp3740' in 'dom0'
2026-12-17T16:38:06+00:00 dom0 qubesd[18614]: INFO vm.AppVM.e2e-u36v-dvm2[18614]: Received preload event 'used' for dispvm 'disp3740' with a delay of 3.0 second(s)
2026-12-17T16:38:08+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Begin kill
2026-12-17T16:38:08+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Libvirt event received for domain: Halted: Destroyed
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]: INFO appmenus[18614]: Removing appmenus for 'disp3740' in 'dom0'
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp1964[18614]: Marking preloaded qube
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]: INFO appmenus[18614]: Updating appmenus for 'disp1964' in 'dom0'
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]: future: <Task finished name='Task-4726' coro=<Emitter.fire_event_async() done, defined at /usr/lib/python3.13/site-packages/qubes/events.py:283> exception=AttributeError("'TemplateVM' object has no attribute 'get_feat_preload'")>
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]: Traceback (most recent call last):
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]:   File "/usr/lib/python3.13/site-packages/qubes/vm/mix/dvmtemplate.py", line 595, in on_domain_preload_dispvm_used
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]:     dispvm = await cls.gen_disposable(appvm, preload=preload, **kwargs)
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]:     dispvm.mark_preload()
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]:   File "/usr/lib/python3.13/site-packages/qubes/vm/dispvm.py", line 1053, in mark_preload
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]:     preload_dispvm = appvm.get_feat_preload()
2026-12-17T16:38:09+00:00 dom0 qubesd[18614]: AttributeError: 'TemplateVM' object has no attribute 'get_feat_preload'
2026-12-17T16:38:10+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Removing volume root: qubes_dom0/vm-disp3740-root
2026-12-17T16:38:10+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Removing volume private: qubes_dom0/vm-disp3740-private
2026-12-17T16:38:10+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Removing volume volatile: qubes_dom0/vm-disp3740-volatile
2026-12-17T16:38:10+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Removing volume kernel: 6.18.68-1.34.fc41
2026-12-17T16:38:10+00:00 dom0 qubesd[18614]: INFO vm.DispVM.disp3740[18614]: Complete kill
== P2-3: what qubesd stored
XML /var/lib/qubes/qubes.xml: DispVM disp1964 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
XML /var/lib/qubes/qubes.xml: AppVM e2e-u36v-dvm2 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
== P2-4: qubesd restart
$ systemctl restart qubesd
Job for qubesd.service failed because the control process exited with error code.
See "systemctl status qubesd.service" and "journalctl -xeu qubesd.service" for details.
(rc=1)
QUBESD_AFTER_RESTART [P2-4]: failed; Result=exit-code NRestarts=5 ActiveState=failed 
2026-12-17T16:38:50+00:00 dom0 qubesd[21320]: Traceback (most recent call last):
2026-12-17T16:38:50+00:00 dom0 qubesd[21320]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:38:50+00:00 dom0 qubesd[21320]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:38:50+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:38:51+00:00 dom0 qubesd[21327]: Traceback (most recent call last):
2026-12-17T16:38:51+00:00 dom0 qubesd[21327]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:38:51+00:00 dom0 qubesd[21327]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:38:51+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:38:53+00:00 dom0 qubesd[21357]: Traceback (most recent call last):
2026-12-17T16:38:53+00:00 dom0 qubesd[21357]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:38:53+00:00 dom0 qubesd[21357]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:38:53+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:38:54+00:00 dom0 qubesd[21361]: Traceback (most recent call last):
2026-12-17T16:38:54+00:00 dom0 qubesd[21361]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:38:54+00:00 dom0 qubesd[21361]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:38:54+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:38:56+00:00 dom0 qubesd[21367]: Traceback (most recent call last):
2026-12-17T16:38:56+00:00 dom0 qubesd[21367]:     raise qubes.exc.QubesPropertyValueError(
2026-12-17T16:38:56+00:00 dom0 qubesd[21367]: qubes.exc.QubesPropertyValueError: template for disposable must have template_for_dispvms=True
2026-12-17T16:38:56+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
2026-12-17T16:38:57+00:00 dom0 systemd[1]: qubesd.service: Start request repeated too quickly.
2026-12-17T16:38:57+00:00 dom0 systemd[1]: qubesd.service: Failed with result 'exit-code'.
# END 02-B path 2 (if qubesd is not active now, run 02-B-recover.sh, then 02-B-clean.sh)
```

#### proof-raw/02/02-B-recover-path2-B-u36v.log

```text
# 02-B recovery: remove the stored property that keeps qubesd from starting
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:39:58Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
qubesd before: failed
XML /var/lib/qubes/qubes.xml: DispVM disp1964 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
XML /var/lib/qubes/qubes.xml: AppVM e2e-u36v-dvm2 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
backup=/root/e2e/EXP-U36-VER-GPT2/qubes.xml.before-fix-1797525599; removed the stored active_template from: ['disp1964']
$ systemctl reset-failed qubesd
(rc=0)
$ systemctl start qubesd
(rc=0)
qubesd after: active
XML /var/lib/qubes/qubes.xml: AppVM e2e-u36v-dvm2 stores active_template=fedora-44-xfce (class of fedora-44-xfce: TemplateVM)
# END 02-B recovery
```

#### proof-raw/02/02-B-clean-B-u36v.log

```text
# 02-B cleanup
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:40:25Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
$ qvm-features --unset e2e-u36v-dvm2 preload-dispvm-max
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-src
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-remove -f e2e-u36v-src
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-dvm2
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-remove -f e2e-u36v-dvm2
(rc=0)
XML /var/lib/qubes/qubes.xml: no qube stores an active_template property
$ systemctl restart qubesd
(rc=0)
QUBESD_AFTER_RESTART [02-final]: active; Result=success NRestarts=0 ActiveState=active 
2026-12-17T16:40:36+00:00 dom0 systemd[1]: Started qubesd.service - Qubes OS daemon.
disp2346|DispVM|Paused|default-dvm
e2e-u36v-wsnd|DispVM|Halted|e2e-u36v-fdvm
sys-firewall|DispVM|Running|default-dvm
# END 02-B cleanup
```

## EXP-U36-05

### Questions

Answer these questions separately for environment A and environment B. Quote the lines each answer rests on, with the name of the file each line comes from.

Part 1 concerns the named disposable `e2e-u36v-ndisp` and the two disposable templates `e2e-u36v-dvma` and `e2e-u36v-dvmc`.

1. At each checkpoint C0, C1, C2, C3 and C4, which qube does the `qvm-prefs` line show as `default_dispvm`, which qube does the `SYSINFO` line show as `default_dispvm`, and which qube does each `POLICY` line name as the target for `@dispvm`? Say at which checkpoints the three agree and at which they don't.
2. In step 05-5, which disposable template did the new disposable come from (the `e2e-origin` value it printed, and the policy daemon line of the call)? Is that the qube that `qvm-prefs` showed as `default_dispvm` before the call?
3. Which one of these descriptions fits your answers to question 1: (i) at C1 and again at C3 the `SYSINFO` `default_dispvm` differs from `qvm-prefs` and the `POLICY` target names the previous disposable template, and they agree again only after C2 or C4; (ii) `SYSINFO` and the `POLICY` target agree with `qvm-prefs` at C1 and at C3; (iii) they differ at only one of C1 and C3, or `SYSINFO` differs while the `POLICY` target doesn't?

Part 2 concerns the `qubes.NotifyUpdates` inputs sent from `e2e-u36v-upd`.

4. For each input (`1`; 4,300, 4,301 and 4,500 ASCII digits; one non-ASCII digit), give the `guest_rc`, what the qubesd journal lines after it say, whether `updates-available` was set on `e2e-u36v-tpl`, and whether qubesd was active after it.
5. Which one of these descriptions fits your answers to question 4: (i) 4,300 digits is handled (exit status 0 and `updates-available` set on `e2e-u36v-tpl`), while 4,301 and 4,500 digits fail with an unhandled error in the qubesd journal and a non-zero `guest_rc`, and qubesd stays active; (ii) every digit input is handled, or the long inputs are refused with a handled error (no traceback and no "unhandled" in the journal); (iii) neither of these?

### Recorded output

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

#### proof-raw/05/05-B-u36v.log

```text
# 05: system information for a named disposable, and qubes.NotifyUpdates input sizes
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:41:10Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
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
UP e2e-u36v-ndisp xid=16
-- C4-after-start
qvm-prefs: template=e2e-u36v-dvma default_dispvm=e2e-u36v-dvma
SYSINFO e2e-u36v-ndisp: type=DispVM default_dispvm=e2e-u36v-dvma template_for_dispvms=False tags=['audiovm-dom0', 'created-by-dom0', 'guivm-dom0']
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.OpenURL e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:52]
POLICY qubes.VMShell e2e-u36v-ndisp -> @dispvm: allow target=@dispvm:e2e-u36v-dvma [/etc/qubes/policy.d/90-default.policy:102]
== 05-5: a @dispvm call from the named disposable
[e2e-u36v-ndisp as user]$ printf 'qubesdb-read /name; qubesdb-read /vm-config/e2e-origin\n' | timeout 300 qrexec-client-vm @dispvm qubes.VMShell; echo guest_rc=$?
disp4474
dvma
guest_rc=0
(rc=0)
2026-12-17T16:41:49+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.VMShell+: e2e-u36v-ndisp -> @dispvm: allowed to @dispvm:e2e-u36v-dvma
2026-12-17T16:41:53+00:00 dom0 qrexec-policy-daemon[7350]: qrexec: qubes.WindowIconUpdater+: e2e-u36v-ndisp -> dom0: allowed to dom0
$ qvm-shutdown --wait --timeout 180 e2e-u36v-ndisp
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-remove -f e2e-u36v-ndisp
(rc=0)
== 05-6: qubes.NotifyUpdates inputs sent from a qube
$ qvm-clone fedora-44-xfce e2e-u36v-tpl
e2e-u36v-tpl: Cloning private volume
e2e-u36v-tpl: Cloning root volume
(rc=0)
$ qvm-create --class AppVM --template e2e-u36v-tpl --label gray --property netvm= --property maxmem=1000 e2e-u36v-upd
(rc=0)
Environment=LC_ALL=C.UTF-8 SYSTEMD_SLEEP_FREEZE_USER_SESSIONS=0
dom0 python 3.13.9 int_max_str_digits 4300
$ qvm-start e2e-u36v-upd
(rc=0)
UP e2e-u36v-upd xid=18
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
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: ERROR app[22691]: failed call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 4301 bytes due to 'unhandled exception'
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: Traceback (most recent call last):
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; e2e-u36v-tpl updates-available: unset
-- input: 4500 ASCII digits
[e2e-u36v-upd as user]$ python3 -c "import sys; sys.stdout.write('1' + '0' * (4500 - 1))" | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=$?
guest_rc=1
(rc=0)
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: ERROR app[22691]: failed call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 4301 bytes due to 'unhandled exception'
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: Traceback (most recent call last):
2026-12-17T16:43:11+00:00 dom0 qubesd[22691]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4301 digits; use sys.set_int_max_str_digits() to increase the limit
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: ERROR app[22691]: failed call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 4500 bytes due to 'unhandled exception'
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: Traceback (most recent call last):
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4500 digits; use sys.set_int_max_str_digits() to increase the limit
qubesd: active; e2e-u36v-tpl updates-available: unset
-- input: one non-ASCII digit (U+0663, UTF-8 bytes d9 a3)
[e2e-u36v-upd as user]$ printf '\331\243' | timeout 30 qrexec-client-vm dom0 qubes.NotifyUpdates; echo guest_rc=$?
guest_rc=2
(rc=0)
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: ERROR app[22691]: failed call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 4500 bytes due to 'unhandled exception'
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: Traceback (most recent call last):
2026-12-17T16:43:13+00:00 dom0 qubesd[22691]: ValueError: Exceeds the limit (4300 digits) for integer string conversion: value has 4500 digits; use sys.set_int_max_str_digits() to increase the limit
2026-12-17T16:43:14+00:00 dom0 qubesd[22691]: WARNING app[22691]: failed call b'qubes.NotifyUpdates'+b'' (b'e2e-u36v-upd' → b'dom0') with payload of 2 bytes due to ProtocolError('Update count is not a digit')
2026-12-17T16:43:14+00:00 dom0 qubesd[22691]: Traceback (most recent call last):
2026-12-17T16:43:14+00:00 dom0 qubesd[22691]:     raise ProtocolError(reason)
2026-12-17T16:43:14+00:00 dom0 qubesd[22691]: qubes.exc.ProtocolError: Update count is not a digit
qubesd: active; e2e-u36v-tpl updates-available: unset
$ qvm-shutdown --wait --timeout 180 e2e-u36v-upd
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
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

### Recorded output

#### proof-raw/06/06-B1-B-u36v.log

```text
# 06-1: qubes.Log receiver with two senders, file back end
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:44:57Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
== 06-0: qubes and the shipped policy
$ qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm=sys-firewall --property maxmem=1500 e2e-u36v-logvm
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 e2e-u36v-snd1
(rc=0)
$ qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= --property maxmem=1500 e2e-u36v-snd2
(rc=0)
$ qvm-start e2e-u36v-logvm
(rc=0)
UP e2e-u36v-logvm xid=19
$ qvm-start e2e-u36v-snd1
(rc=0)
UP e2e-u36v-snd1 xid=20
$ qvm-start e2e-u36v-snd2
(rc=0)
UP e2e-u36v-snd2 xid=21
[e2e-u36v-logvm as root]$ rpm -q qubes-core-agent qubes-utils-libs systemd glibc; sha256sum /usr/lib/qubes/vm-log; ls -la /etc/qubes-rpc/qubes.Log
qubes-core-agent-4.4.2-1.42.fc44.x86_64
qubes-utils-libs-4.4.0-1.20.fc44.x86_64
systemd-259.10-1.fc44.x86_64
glibc-2.43-10.fc44.x86_64
glibc-2.43-10.fc44.i686
34af42e69741c614ae7cd2034fb42b96fa794e09a7822f7cecadc7a1fd6ea26b  /usr/lib/qubes/vm-log
lrwxrwxrwx. 1 root root 21 Nov 29 00:00 /etc/qubes-rpc/qubes.Log -> /usr/lib/qubes/vm-log
(rc=0)
no qubes.Log line in /etc/qubes/policy.d
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.Log e2e-u36v-snd1 -> e2e-u36v-logvm: deny (no matching rule found)
[e2e-u36v-snd1 as user]$ printf '%s' 'shipped policy probe' | timeout 20 qrexec-client-vm e2e-u36v-logvm qubes.Log; echo guest_rc=$?
Request refused
guest_rc=126
(rc=0)
== 06-0b: test policy for the two senders
$ cat /etc/qubes/policy.d/29-e2e-u36v.policy
qubes.Log * e2e-u36v-snd1 e2e-u36v-logvm allow
qubes.Log * e2e-u36v-snd2 e2e-u36v-logvm allow
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.Log e2e-u36v-snd1 -> e2e-u36v-logvm: allow target=e2e-u36v-logvm [/etc/qubes/policy.d/29-e2e-u36v.policy:1]
POLICY qubes.Log e2e-u36v-snd2 -> e2e-u36v-logvm: allow target=e2e-u36v-logvm [/etc/qubes/policy.d/29-e2e-u36v.policy:2]
== 06-1: file back end, both senders at the same time, 3 runs
copied gen06.py to e2e-u36v-snd1:/tmp/gen06.py (rc=0)
copied gen06.py to e2e-u36v-snd2:/tmp/gen06.py (rc=0)
copied count06.sh to e2e-u36v-logvm:/tmp/count06.sh (rc=0)
[e2e-u36v-snd1 as user]$ python3 /tmp/gen06.py long > /tmp/s1.txt; wc -l /tmp/s1.txt
3000 /tmp/s1.txt
(rc=0)
[e2e-u36v-snd2 as user]$ python3 /tmp/gen06.py short > /tmp/s2.txt; wc -l /tmp/s2.txt
300 /tmp/s2.txt
(rc=0)
$ qvm-features e2e-u36v-logvm vm-config.log-backend file:///home/user/e2e-u36v.log
(rc=0)
[e2e-u36v-logvm as user]$ : > /home/user/e2e-u36v.log
(rc=0)
RUN 1 OK replies: e2e-u36v-snd1=3001 for 3000 lines, e2e-u36v-snd2=301 for 300 lines
[e2e-u36v-logvm as user]$ bash /tmp/count06.sh /home/user/e2e-u36v.log e2e-u36v-snd1 e2e-u36v-snd2
lines: 3300
starting with 'e2e-u36v-snd1 <': 3000
starting with 'e2e-u36v-snd2 <': 300
starting with neither: 0
S2 records anywhere: 300
S2 records inside a e2e-u36v-snd1 line: 0
examples:
(rc=0)
[e2e-u36v-logvm as user]$ : > /home/user/e2e-u36v.log
(rc=0)
RUN 2 OK replies: e2e-u36v-snd1=3001 for 3000 lines, e2e-u36v-snd2=301 for 300 lines
[e2e-u36v-logvm as user]$ bash /tmp/count06.sh /home/user/e2e-u36v.log e2e-u36v-snd1 e2e-u36v-snd2
lines: 3300
starting with 'e2e-u36v-snd1 <': 3000
starting with 'e2e-u36v-snd2 <': 300
starting with neither: 0
S2 records anywhere: 300
S2 records inside a e2e-u36v-snd1 line: 0
examples:
(rc=0)
[e2e-u36v-logvm as user]$ : > /home/user/e2e-u36v.log
(rc=0)
RUN 3 OK replies: e2e-u36v-snd1=3001 for 3000 lines, e2e-u36v-snd2=301 for 300 lines
[e2e-u36v-logvm as user]$ bash /tmp/count06.sh /home/user/e2e-u36v.log e2e-u36v-snd1 e2e-u36v-snd2
lines: 3300
starting with 'e2e-u36v-snd1 <': 3000
starting with 'e2e-u36v-snd2 <': 300
starting with neither: 0
S2 records anywhere: 300
S2 records inside a e2e-u36v-snd1 line: 0
examples:
(rc=0)
== 06-1b: write() calls for one 3,950-byte line (needs strace in the receiver)
[e2e-u36v-logvm as root]$ dnf -y -q install strace > /dev/null 2>&1; rpm -q strace
strace-7.3-1.fc44.x86_64
(rc=0)
copied strace06.sh to e2e-u36v-logvm:/tmp/strace06.sh (rc=0)
[e2e-u36v-logvm as user]$ bash /tmp/strace06.sh /home/user/e2e-u36v.log e2e-u36v-snd1
write() calls to the log file for one 3,950-byte line: 33
sizes (count, bytes):
     31 = 128
      1 = 72
      1 = 1
(rc=0)
# END 06-B1
```

#### proof-raw/06/06-B2-B-u36v.log

```text
# 06-2: file back end on a full filesystem
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:47:39Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
[e2e-u36v-logvm as root]$ mkdir -p /mnt/e2e-u36v-full && mount -t tmpfs -o size=64k,mode=1777 tmpfs /mnt/e2e-u36v-full && df -B1 /mnt/e2e-u36v-full | tail -1
tmpfs              65536     0     65536   0% /mnt/e2e-u36v-full
(rc=0)
[e2e-u36v-logvm as user]$ touch /mnt/e2e-u36v-full/e2e-u36v.log; dd if=/dev/zero of=/mnt/e2e-u36v-full/fill bs=4k 2>&1 | tail -1; df -B1 /mnt/e2e-u36v-full | tail -1; ls -la /mnt/e2e-u36v-full
65536 bytes (66 kB, 64 KiB) copied, 0.00022317 s, 294 MB/s
tmpfs              65536 65536         0 100% /mnt/e2e-u36v-full
total 68
drwxrwxrwt. 2 root root    80 Dec 17 16:47 .
drwxr-xr-x. 4 root root  4096 Dec 17 16:47 ..
-rw-r--r--. 1 user user     0 Dec 17 16:47 e2e-u36v.log
-rw-r--r--. 1 user user 65536 Dec 17 16:47 fill
(rc=0)
$ qvm-features e2e-u36v-logvm vm-config.log-backend file:///mnt/e2e-u36v-full/e2e-u36v.log
(rc=0)
[e2e-u36v-logvm as root]$ date +%s > /tmp/t62; cat /tmp/t62
1797526061
(rc=0)
[e2e-u36v-snd1 as user]$ printf 'full fs line 1 from snd1\nfull fs line 2 from snd1\n' | timeout 30 qrexec-client-vm e2e-u36v-logvm qubes.Log; echo guest_rc=$?
OK
OK
OK
guest_rc=0
(rc=0)
[e2e-u36v-snd2 as user]$ printf 'full fs line 1 from snd2\n' | timeout 30 qrexec-client-vm e2e-u36v-logvm qubes.Log; echo guest_rc=$?
OK
OK
guest_rc=0
(rc=0)
[e2e-u36v-logvm as root]$ ls -la /mnt/e2e-u36v-full/e2e-u36v.log; cat /mnt/e2e-u36v-full/e2e-u36v.log; journalctl --no-pager -o short-iso --since @$(cat /tmp/t62) | grep -E 'qubes.Log|full fs line' | tail -10
-rw-r--r--. 1 user user 0 Dec 17 16:47 /mnt/e2e-u36v-full/e2e-u36v.log
(rc=0)
== 06-2b: control after freeing space
[e2e-u36v-logvm as user]$ rm -f /mnt/e2e-u36v-full/fill; df -B1 /mnt/e2e-u36v-full | tail -1
tmpfs              65536     0     65536   0% /mnt/e2e-u36v-full
(rc=0)
[e2e-u36v-snd1 as user]$ printf 'line after freeing space\n' | timeout 30 qrexec-client-vm e2e-u36v-logvm qubes.Log; echo guest_rc=$?
OK
OK
guest_rc=0
(rc=0)
[e2e-u36v-logvm as root]$ ls -la /mnt/e2e-u36v-full/e2e-u36v.log; cat /mnt/e2e-u36v-full/e2e-u36v.log
-rw-r--r--. 1 user user 43 Dec 17 16:47 /mnt/e2e-u36v-full/e2e-u36v.log
e2e-u36v-snd1 <6> line after freeing space
(rc=0)
[e2e-u36v-logvm as root]$ umount /mnt/e2e-u36v-full
(rc=0)
# END 06-B2
```

#### proof-raw/06/06-B3-B-u36v.log

```text
# 06-3: journal back end, one sender sends many lines while a second sender sends 150
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:48:15Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
copied gen06.py to e2e-u36v-snd1:/tmp/gen06.py (rc=0)
copied gen06.py to e2e-u36v-snd2:/tmp/gen06.py (rc=0)
copied slow06.py to e2e-u36v-snd2:/tmp/slow06.py (rc=0)
copied jcount06.sh to e2e-u36v-logvm:/tmp/jcount06.sh (rc=0)
$ qvm-features --unset e2e-u36v-logvm vm-config.log-backend
(rc=0)
[e2e-u36v-snd1 as user]$ python3 /tmp/gen06.py bulk > /tmp/bulk.txt; wc -l /tmp/bulk.txt
200000 /tmp/bulk.txt
(rc=0)
[e2e-u36v-snd2 as user]$ python3 /tmp/gen06.py slow > /tmp/slow.txt; wc -l /tmp/slow.txt
150 /tmp/slow.txt
(rc=0)
[e2e-u36v-logvm as root]$ systemd-analyze cat-config systemd/journald.conf | grep -v "^#" | grep -E "RateLimit|ForwardToWall|MaxLevelWall|Storage|SystemMaxUse" || echo "journald.conf: no settings outside comments"
journald.conf: no settings outside comments
(rc=0)
-- default-journald (receiver clock 1797526097)
[e2e-u36v-logvm as root]$ for p in $(pgrep -f /usr/lib/qubes/vm-log); do echo "vm-log pid $p: $(cat /proc/$p/cgroup)"; done
(rc=0)
OK replies: e2e-u36v-snd1=200001 for 200000 lines, e2e-u36v-snd2=151 for 150 lines
[e2e-u36v-logvm as root]$ bash /tmp/jcount06.sh 1797526097 e2e-u36v-snd1 e2e-u36v-snd2
S1 lines in the journal: 35000
S2 lines in the journal: 0
missing S2 sequence numbers: 0000 0001 0002 0003 0004 0005 0006 0007 0008 0009 0010 0011 0012 0013 0014 0015 0016 0017 0018 0019 0020 0021 0022 0023 0024 0025 0026 0027 0028 0029 0030 0031 0032 0033 0034 0035 0036 0037 0038 0039 0040 0041 0042 0043 0044 0045 0046 0047 0048 0049 0050 0051 0052 0053 0054 0055 0056 0057 0058 0059 0060 0061 0062 0063 0064 0065 0066 0067 0068 0069 0070 0071 0072 0073 0074 0075 0076 0077 0078 0079 0080 0081 0082 0083 0084 0085 0086 0087 0088 0089 0090 0091 0092 0093 0094 0095 0096 0097 0098 0099 0100 0101 0102 0103 0104 0105 0106 0107 0108 0109 0110 0111 0112 0113 0114 0115 0116 0117 0118 0119 0120 0121 0122 0123 0124 0125 0126 0127 0128 0129 0130 0131 0132 0133 0134 0135 0136 0137 0138 0139 0140 0141 0142 0143 0144 0145 0146 0147 0148 0149 
journald lines about suppressed messages:
unit fields of one entry per sender:
    _UID=1000
    _SYSTEMD_OWNER_UID=1000
    _SYSTEMD_SLICE=user-1000.slice
    _SYSTEMD_SESSION=3
    _SYSTEMD_UNIT=session-3.scope
(no entry from e2e-u36v-snd2 to inspect)
(rc=0)
== 06-3b: the second sender alone
OK replies: e2e-u36v-snd2=151 for 150 lines
[e2e-u36v-logvm as root]$ bash /tmp/jcount06.sh 1797526116 e2e-u36v-snd1 e2e-u36v-snd2
S1 lines in the journal: 0
S2 lines in the journal: 0
missing S2 sequence numbers: 0000 0001 0002 0003 0004 0005 0006 0007 0008 0009 0010 0011 0012 0013 0014 0015 0016 0017 0018 0019 0020 0021 0022 0023 0024 0025 0026 0027 0028 0029 0030 0031 0032 0033 0034 0035 0036 0037 0038 0039 0040 0041 0042 0043 0044 0045 0046 0047 0048 0049 0050 0051 0052 0053 0054 0055 0056 0057 0058 0059 0060 0061 0062 0063 0064 0065 0066 0067 0068 0069 0070 0071 0072 0073 0074 0075 0076 0077 0078 0079 0080 0081 0082 0083 0084 0085 0086 0087 0088 0089 0090 0091 0092 0093 0094 0095 0096 0097 0098 0099 0100 0101 0102 0103 0104 0105 0106 0107 0108 0109 0110 0111 0112 0113 0114 0115 0116 0117 0118 0119 0120 0121 0122 0123 0124 0125 0126 0127 0128 0129 0130 0131 0132 0133 0134 0135 0136 0137 0138 0139 0140 0141 0142 0143 0144 0145 0146 0147 0148 0149 
journald lines about suppressed messages:
unit fields of one entry per sender:
(no entry from e2e-u36v-snd2 to inspect)
(rc=0)
== 06-3c: journald rate limiting switched off in the receiver
[e2e-u36v-logvm as root]$ mkdir -p /run/systemd/journald.conf.d && printf "[Journal]\nRateLimitIntervalSec=0\nRateLimitBurst=0\n" > /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && systemd-analyze cat-config systemd/journald.conf | grep -E "^RateLimit"
RateLimitIntervalSec=0
RateLimitBurst=0
(rc=0)
-- rate-limit-off (receiver clock 1797526131)
[e2e-u36v-logvm as root]$ for p in $(pgrep -f /usr/lib/qubes/vm-log); do echo "vm-log pid $p: $(cat /proc/$p/cgroup)"; done
(rc=0)
OK replies: e2e-u36v-snd1=200001 for 200000 lines, e2e-u36v-snd2=151 for 150 lines
[e2e-u36v-logvm as root]$ bash /tmp/jcount06.sh 1797526131 e2e-u36v-snd1 e2e-u36v-snd2
S1 lines in the journal: 200000
S2 lines in the journal: 150
missing S2 sequence numbers: 
journald lines about suppressed messages:
unit fields of one entry per sender:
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
(rc=0)
[e2e-u36v-logvm as root]$ rm -f /run/systemd/journald.conf.d/e2e-u36v.conf && systemctl restart systemd-journald && echo "journald drop-in removed"
journald drop-in removed
(rc=0)
# END 06-B3
```

#### proof-raw/06/06-B4-B-u36v.log

```text
# 06-4: a priority-0 line while root is logged in on the receiver's console
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:49:43Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
[e2e-u36v-logvm as root]$ who; echo "who rc=$?"; systemctl is-active serial-getty@hvc0.service
user     seat0        2026-12-17 16:45 (:0)
user     tty7         2026-12-17 16:45 (:0)
who rc=0
active
(rc=0)
[e2e-u36v-logvm as root]$ who
root     hvc0         2026-12-17 16:49
user     seat0        2026-12-17 16:45 (:0)
user     tty7         2026-12-17 16:45 (:0)
(rc=0)
[e2e-u36v-snd1 as user]$ printf '<0>e2e-u36v priority 0 test line\n' | timeout 30 qrexec-client-vm e2e-u36v-logvm qubes.Log; echo guest_rc=$?
OK
OK
guest_rc=0
(rc=0)
CONSOLE e2e-u36v-logvm: saved 62689 bytes to /root/e2e/EXP-U36-VER-GPT2/06-4-console.txt
console capture, carriage returns removed:
Fedora Linux 44 (Forty Four)
Kernel 6.18.68-1.qubes.34.fc41.x86_64 on x86_64 (hvc0)

e2e-u36v-logvm login: [  227.942747] systemd-journald[231]: Received SIGTERM from PID 1 (systemd).
[  227.944733] systemd[1]: Stopping systemd-journald.service - Journal Service...
[  227.998502] systemd[1]: systemd-journald.service: Deactivated successfully.
[  228.000228] systemd[1]: Stopped systemd-journald.service - Journal Service.
[  228.001645] systemd[1]: systemd-journald.service: Consumed 1.960s CPU time over 3min 27.992s wall clock time, 36.6M memory peak.
[  228.009835] systemd[1]: Starting systemd-journald.service - Journal Service...
[  228.070344] systemd-journald[1932]: Collecting audit messages is enabled.
[  228.085504] systemd[1]: Started systemd-journald.service - Journal Service.
[  250.761327] systemd-journald[1932]: Received SIGTERM from PID 1 (systemd).
[  250.762763] systemd[1]: Stopping systemd-journald.service - Journal Service...
[  250.990586] systemd[1]: systemd-journald.service: Deactivated successfully.
[  250.992410] systemd[1]: Stopped systemd-journald.service - Journal Service.
[  250.994765] systemd[1]: systemd-journald.service: Consumed 5.498s CPU time over 22.982s wall clock time, 111.4M memory peak.
[  251.005746] systemd[1]: Starting systemd-journald.service - Journal Service...
[  251.055516] systemd-journald[2108]: Collecting audit messages is enabled.
[  251.083274] systemd[1]: Started systemd-journald.service - Journal Service.

e2e-u36v-logvm login: root
.]3008;start=80d472da7e744218b6d58966d5bb1f88;user=root;hostname=e2e-u36v-logvm;machineid=8bfae38601fc4bfebdb01552cc732477;bootid=8250a1d913194ae4b77ee09439f3af89;pid=686;pidfdid=687;comm=login;targetuser=root;sessionid=24;type=session.\.]3008;start=d1085abf-ea7e-4a1c-901e-09a064f64540;type=shell;machineid=8bfae38601fc4bfebdb01552cc732477;user=root;hostname=e2e-u36v-logvm;bootid=8250a1d9-1319-4ae4-b77e-e09439f3af89;pid=2167;cwd=/root.\.[?2004h[root@e2e-u36v-logvm ~]# who
.[?2004l.]3008;start=555d916e-b657-4b41-9ba9-727c5dc750ef;type=command;machineid=8bfae38601fc4bfebdb01552cc732477;user=root;hostname=e2e-u36v-logvm;bootid=8250a1d9-1319-4ae4-b77e-e09439f3af89;pid=2167;cwd=/root.\root     hvc0         2026-12-17 16:49
user     seat0        2026-12-17 16:45 (:0)
user     tty7         2026-12-17 16:45 (:0)
.]3008;end=555d916e-b657-4b41-9ba9-727c5dc750ef;exit=success.\.]3008;start=d1085abf-ea7e-4a1c-901e-09a064f64540;type=shell;machineid=8bfae38601fc4bfebdb01552cc732477;user=root;hostname=e2e-u36v-logvm;bootid=8250a1d9-1319-4ae4-b77e-e09439f3af89;pid=2167;cwd=/root.\.[?2004h[root@e2e-u36v-logvm ~]# 
Broadcast message from systemd-journald@e2e-u36v-logvm (Thu 2026-12-17 16:50:04 UTC):

qubes.Log(e2e-u36v-snd1)[2244]: <0>e2e-u36v priority 0 test line

exit
.[?2004l.]3008;start=6e57de8d-1b90-4b3b-92b6-2c4097d3d136;type=command;machineid=8bfae38601fc4bfebdb01552cc732477;user=root;hostname=e2e-u36v-logvm;bootid=8250a1d9-1319-4ae4-b77e-e09439f3af89;pid=2167;cwd=/root.\logout
.]3008;end=80d472da7e744218b6d58966d5bb1f88.\.[!p.]104.\.[0m.[?7h.[1G.[0J.[6n.[32766;32766H.[6n.]3008;end=f2456cd1f06a4e8a8984f348ccabd4de.\.[!p.]104.\.[0m.[?7h.[1G.[0J.[6n.[32766;32766H.[6n.[!p.]104.\.[0m.[?7h.[1G.[0J.[6n.[32766;32766H.[6n.]3008;start=ebf403e307234a35b5999d0f6e5833bb;user=root;hostname=e2e-u36v-logvm;machineid=8bfae38601fc4bfebdb01552cc732477;bootid=8250a1d913194ae4b77ee09439f3af89;pid=2259;pidfdid=2260;comm=(agetty);servicename=serial-getty@hvc0.service;invocationid=2cc72488a1d04332b3cb1e96f2c2406c;type=service.\.P+q6E616D65.\
Fedora Linux 44 (Forty Four)
Kernel 6.18.68-1.qubes.34.fc41.x86_64 on x86_64 (hvc0)

Fedora Linux 44 (Forty Four)
Kernel 6.18.68-1.qubes.34.fc41.x86_64 on x86_64 (hvc0)

e2e-u36v-logvm login: 'Broadcast message' lines in the capture: 1
dom0 console log of the receiver:
[2026-12-17 16:48:51] [  228.085504] systemd[1]: Started systemd-journald.service - Journal Service.
[2026-12-17 16:49:13] [  250.761327] systemd-journald[1932]: Received SIGTERM from PID 1 (systemd).
[2026-12-17 16:49:13] [  250.762763] systemd[1]: Stopping systemd-journald.service - Journal Service...
[2026-12-17 16:49:14] [  250.990586] systemd[1]: systemd-journald.service: Deactivated successfully.
[2026-12-17 16:49:14] [  250.992410] systemd[1]: Stopped systemd-journald.service - Journal Service.
[2026-12-17 16:49:14] [  250.994765] systemd[1]: systemd-journald.service: Consumed 5.498s CPU time over 22.982s wall clock time, 111.4M memory peak.
[2026-12-17 16:49:14] [  251.005746] systemd[1]: Starting systemd-journald.service - Journal Service...
[2026-12-17 16:49:14] [  251.055516] systemd-journald[2108]: Collecting audit messages is enabled.
[2026-12-17 16:49:14] [  251.083274] systemd[1]: Started systemd-journald.service - Journal Service.
[2026-12-17 16:49:43] 

[2026-12-17 16:49:43] e2e-u36v-logvm login: root

[2026-12-17 16:49:44] .]3008;start=80d472da7e744218b6d58966d5bb1f88;user=root;hostname=e2e-u36v-logvm;machineid=8bfae38601fc4bfebdb01552cc732477;bootid=8250a1d913194ae4b77ee09439f3af89;pid=686;pidfdid=687;comm=login;targetuser=root;sessionid=24;type=session.\.]3008;start=d1085abf-ea7e-4a1c-901e-09a064f64540;type=shell;machineid=8bfae38601fc4bfebdb01552cc732477;user=root;hostname=e2e-u36v-logvm;bootid=8250a1d9-1319-4ae4-b77e-e09439f3af89;pid=2167;cwd=/root.\.[?2004h[root@e2e-u36v-logvm ~]# who
[2026-12-17 16:49:45] .[?2004l
.]3008;start=555d916e-b657-4b41-9ba9-727c5dc750ef;type=command;machineid=8bfae38601fc4bfebdb01552cc732477;user=root;hostname=e2e-u36v-logvm;bootid=8250a1d9-1319-4ae4-b77e-e09439f3af89;pid=2167;cwd=/root.\root     hvc0         2026-12-17 16:49
[2026-12-17 16:49:45] user     seat0        2026-12-17 16:45 (:0)
[2026-12-17 16:49:45] user     tty7         2026-12-17 16:45 (:0)
[2026-12-17 16:49:45] .]3008;end=555d916e-b657-4b41-9ba9-727c5dc750ef;exit=success.\.]3008;start=d1085abf-ea7e-4a1c-901e-09a064f64540;type=shell;machineid=8bfae38601fc4bfebdb01552cc732477;user=root;hostname=e2e-u36v-logvm;bootid=8250a1d9-1319-4ae4-b77e-e09439f3af89;pid=2167;cwd=/root.\.[?2004h[root@e2e-u36v-logvm ~]# 

[2026-12-17 16:50:04] Broadcast message from systemd-journald@e2e-u36v-logvm (Thu 2026-12-17 16:50:04 UTC):

[2026-12-17 16:50:04] 

[2026-12-17 16:50:04] qubes.Log(e2e-u36v-snd1)[2244]: <0>e2e-u36v priority 0 test line

[2026-12-17 16:50:04] 

[2026-12-17 16:50:45] exit
[2026-12-17 16:50:45] .[?2004l
.]3008;start=6e57de8d-1b90-4b3b-92b6-2c4097d3d136;type=command;machineid=8bfae38601fc4bfebdb01552cc732477;user=root;hostname=e2e-u36v-logvm;bootid=8250a1d9-1319-4ae4-b77e-e09439f3af89;pid=2167;cwd=/root.\logout
[2026-12-17 16:50:45] .]3008;end=80d472da7e744218b6d58966d5bb1f88.\.[!p.]104.\.[0m.[?7h.[1G.[0J.[6n.[32766;32766H.[6n.]3008;end=f2456cd1f06a4e8a8984f348ccabd4de.\.[!p.]104.\.[0m.[?7h.[1G.[0J.[6n.[32766;32766H.[6n.[!p.]104.\.[0m.[?7h.[1G.[0J.[6n.[32766;32766H.[6n.]3008;start=ebf403e307234a35b5999d0f6e5833bb;user=root;hostname=e2e-u36v-logvm;machineid=8bfae38601fc4bfebdb01552cc732477;bootid=8250a1d913194ae4b77ee09439f3af89;pid=2259;pidfdid=2260;comm=(agetty);servicename=serial-getty@hvc0.service;invocationid=2cc72488a1d04332b3cb1e96f2c2406c;type=service.\.P+q6E616D65.\

[2026-12-17 16:50:47] Fedora Linux 44 (Forty Four)
[2026-12-17 16:50:47] Kernel 6.18.68-1.qubes.34.fc41.x86_64 on x86_64 (hvc0)
[2026-12-17 16:50:47] 
[2026-12-17 16:50:47] Fedora Linux 44 (Forty Four)
[2026-12-17 16:50:47] Kernel 6.18.68-1.qubes.34.fc41.x86_64 on x86_64 (hvc0)
[2026-12-17 16:50:47] 
[2026-12-17 16:50:47] e2e-u36v-logvm login: [e2e-u36v-logvm as root]$ journalctl --no-pager -o short-iso -p emerg --since -5min | tail -5
2026-12-17T16:50:04+00:00 e2e-u36v-logvm qubes.Log(e2e-u36v-snd1)[2244]: <0>e2e-u36v priority 0 test line
(rc=0)
# END 06-B4
```

#### proof-raw/06/06-B5-B-u36v.log

```text
# 06-5: a relative file:// path, then cleanup of item 06
host=dom0 boot_id=53318411-0d68-4726-8fae-9c549fde4274 date=2026-12-17T16:51:32Z dom0_ksm_run=0
Qubes release 4.4.1 (Rdevel)
qubes-core-dom0-4.4.1-1.99.fc41.noarch qubes-core-qrexec-dom0-4.4.2-1.23.fc41.x86_64 python3-qubesadmin-4.4.3-1.68.fc41.noarch qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch 
$ qvm-features e2e-u36v-logvm vm-config.log-backend file://relative.log
(rc=0)
[e2e-u36v-snd1 as user]$ printf 'relative path test line\n' | timeout 30 qrexec-client-vm e2e-u36v-logvm qubes.Log; echo guest_rc=$?
OK
OK
guest_rc=0
(rc=0)
[e2e-u36v-logvm as root]$ ls -la /home/user/relative.log /relative.log 2>&1; tail -3 /home/user/relative.log 2>/dev/null; find / -xdev -name relative.log 2>/dev/null | head
ls: cannot access '/relative.log': No such file or directory
-rw-r--r--. 1 user user 42 Dec 17 16:51 /home/user/relative.log
e2e-u36v-snd1 <6> relative path test line
(rc=0)
== 06-6: cleanup
$ rm -f /etc/qubes/policy.d/29-e2e-u36v.policy
(rc=0)
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
POLICY qubes.Log e2e-u36v-snd1 -> e2e-u36v-logvm: deny (no matching rule found)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-snd1
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-snd2
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-shutdown --wait --timeout 180 e2e-u36v-logvm
/usr/lib/python3.13/site-packages/qubesadmin/tools/qvm_shutdown.py:97: FutureWarning: Call to deprecated --timeout option, use --wait instead
  warn(
(rc=0)
$ qvm-remove -f e2e-u36v-snd1 e2e-u36v-snd2 e2e-u36v-logvm
(rc=0)
# END 06-B5
```
