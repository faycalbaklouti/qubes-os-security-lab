### Qubes OS release

Qubes OS 4.4 (development), `qubes-core-dom0` 4.4.1-1.96

### Brief summary

The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down. The qrexec policy already uses the updated tags for calls from the old system. I reproduced it on Qubes OS 4.4.1 (development). Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations.

### Steps to reproduce

1. Start `anon-whonix`, which is based on `whonix-workstation-18`.
2. In dom0, run `qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'`.
3. Run `qvm-prefs anon-whonix template fedora-44-xfce`.
4. Run `qvm-tags anon-whonix | xargs`.
5. Run `qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'`.
6. Run the command from step 2 again.

### Expected behavior

Step 6 prints `Request refused`, as step 2 does. The qube keeps its `anon-vm` tag while it runs. Its tags follow the new template when it shuts down, and it boots the new template on its next start. A deferred template change "only applies on the next boot" (QubesOS/qubes-core-admin#870), and QubesOS/qubes-core-admin-addon-whonix#31 made the extension follow the template in use.

### Actual behavior

The tag is gone and the call succeeds, while the qube still runs Whonix. From the trace below, with `[...]` for left-out lines:

```
$ qvm-tags anon-whonix | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
[...]
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T09:58:18+00:00
```

### Additional information

The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template` ([appvm.py](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/vm/appvm.py#L61-L76)). The trace below also shows the reverse change and the Kicksecure tag.

Workaround: shut the qube down before changing its template. Qubes OS 4.3 refuses to change the template of a running qube, so it isn't affected. The early tag update isn't a security issue: only the administrator can change the template, and the same policy decisions will apply when the qube starts with that template.

QubesOS/qubes-issues#11372 is related but covers another code path (preloaded disposables). cc @ben-grande, since this is about deferred template changes.

<details><summary>Trace on Qubes OS 4.4.1 (development) with the installed packages</summary>

The complete run ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/arm-1-stock.sh.log)). Section A switches a running Whonix-Workstation to a Fedora template. Section B switches a running Fedora qube to the Whonix-Workstation template, and section C switches it to a template with the `kicksecure` feature. The later sections cover disposables and a qubesd restart. Lines starting with `policy:` show how the installed policy evaluates a call after the change, using the qrexec policy parser. In A, opening URLs and files in `personal` evaluates to `ask`. With the `anon-vm` tag, the Whonix policy denies both ([lines 38 and 43](https://github.com/QubesOS/qubes-core-admin-addon-whonix/blob/cc2b3689c8e0b1f7776dd377043887e4b9302dff/qubes-rpc-policy/80-whonix.policy#L32-L43)). The event lines list what an `admin.Events` client received. The policy evaluator and the event listener are defined at the top of [the script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/scripts/arm-1-stock.sh). The full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md

```text
==== arm 1, stock: qubes-core-dom0 as installed from the Qubes OS 4.4 development repository
dom0 boot_id 6017e654-9932-4833-b107-ce10721d6aaf, 2026-12-15T09:57:03Z, Qubes release 4.4.1 (Rdevel)
$ rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure
qubes-core-dom0-4.4.1-1.96.fc41.noarch
qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch
qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch
$ cd /usr/lib/python3.13/site-packages && sha256sum qubes/vm/appvm.py qubes/vm/dispvm.py
4638f4d5e3529b35fcbbd81cf4888edc8739074e70964db69e86704356bf332a  qubes/vm/appvm.py
3cb67c1cb2e26f4e0be6b1392179e5df984425248e0518c843da0d2fccbc88fc  qubes/vm/dispvm.py
$ systemctl is-active qubesd
active

=== A. Whonix-Workstation qube anon-whonix: template changed to fedora-44-xfce while it runs
$ qvm-start anon-whonix
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE anon-whonix
anon-whonix|Running|whonix-workstation-18
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
Request refused
[exit status 126]
--- A2. the change
$ qvm-prefs anon-whonix template fedora-44-xfce
events seen by an Admin API client:
  anon-whonix domain-tag-delete:sdwdate-gui-client tag=sdwdate-gui-client
  anon-whonix domain-tag-delete:anon-vm tag=anon-vm
  anon-whonix property-set:active_template newvalue=whonix-workstation-18 oldvalue=fedora-44-xfce
  anon-whonix property-set:template newvalue=fedora-44-xfce oldvalue=whonix-workstation-18
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE anon-whonix
anon-whonix|Running|fedora-44-xfce
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
policy: anon-whonix -> @default qubes.GetDate: allow, target dom0 (90-default.policy:35)
policy: anon-whonix -> personal qubes.OpenURL: ask (90-default.policy:53)
policy: anon-whonix -> personal qubes.OpenInVM: ask (90-default.policy:49)
policy: anon-whonix -> @dispvm qubes.OpenURL: allow, target @dispvm:whonix-workstation-18-dvm (90-default.policy:52)
policy: anon-whonix -> sys-whonix sdwdate-gui.Connect: deny (denied by policy /etc/qubes/policy.d/80-whonix.policy:9)
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T09:58:18+00:00
--- A3. back to the template in use
$ qvm-prefs anon-whonix template whonix-workstation-18
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE anon-whonix
anon-whonix|Running|whonix-workstation-18
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
Request refused
[exit status 126]
--- A4. change again, then shut down and start: the new template applies
$ qvm-prefs anon-whonix template fedora-44-xfce
$ qvm-shutdown --wait anon-whonix
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE anon-whonix
anon-whonix|Halted|fedora-44-xfce
$ qvm-prefs anon-whonix active_template
fedora-44-xfce
$ qvm-tags anon-whonix | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-start anon-whonix
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template; grep ^ID= /etc/os-release'
fedora-44-xfce
ID=fedora
$ qvm-shutdown --wait anon-whonix
--- A5. halted qube: a template change applies at once
$ qvm-prefs anon-whonix template whonix-workstation-18
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE anon-whonix
anon-whonix|Halted|whonix-workstation-18
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client

=== B. Fedora qube work: template changed to whonix-workstation-18 while it runs
$ qvm-start work
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'
(gui-events-max-delay is not set)
$ qvm-run --pass-io --no-gui work 'grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template'
ID=fedora
fedora-44-xfce
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
Request refused
[exit status 126]
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T10:00:12+00:00
--- B1b. a value that is not a template is refused, nothing is deferred
$ qvm-prefs work template sys-net
qvm-prefs: error: wrong VM class: domains['sys-net'] is of type AppVM and not TemplateVM
[exit status 1]
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
--- B2. the change
$ qvm-prefs work template whonix-workstation-18
events seen by an Admin API client:
  work domain-tag-add:anon-vm tag=anon-vm
  work domain-tag-add:sdwdate-gui-client tag=sdwdate-gui-client
  work domain-feature-set:gui-events-max-delay feature=gui-events-max-delay value=100
  work property-set:active_template newvalue=fedora-44-xfce oldvalue=whonix-workstation-18
  work property-set:template newvalue=whonix-workstation-18 oldvalue=fedora-44-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|whonix-workstation-18
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'
gui-events-max-delay  100
$ qvm-run --pass-io --no-gui work 'grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template'
ID=fedora
fedora-44-xfce
policy: work -> sys-whonix sdwdate-gui.Connect: allow, target sys-whonix (80-whonix.policy:6)
policy: work -> sys-whonix sdwdate-gui.ConnectCheck: allow, target sys-whonix (80-whonix.policy:7)
policy: work -> sys-whonix whonix.NewStatus: allow, target sys-whonix (80-whonix.policy:24)
policy: work -> @default qubes.GetDate: deny (denied by policy /etc/qubes/policy.d/90-default.policy:34)
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
y
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm @default qubes.GetDate'
Request refused
[exit status 126]
--- B3. back to the template in use
$ qvm-prefs work template fedora-44-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'
gui-events-max-delay  100
--- B4. change again, then shut down: the new template applies
$ qvm-prefs work template whonix-workstation-18
$ qvm-shutdown --wait work
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Halted|whonix-workstation-18
$ qvm-prefs work active_template
whonix-workstation-18
$ qvm-tags work | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'
gui-events-max-delay  100
--- B5. halted qube: a template change applies at once
$ qvm-prefs work template fedora-44-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Halted|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-features --unset work gui-events-max-delay

=== C. Kicksecure tag: work changed to a Debian template that carries the kicksecure feature
$ qvm-features debian-13-xfce kicksecure 1
$ qvm-start work
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
Request refused
[exit status 126]
--- C2. the change
$ qvm-prefs work template debian-13-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|debian-13-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui work 'grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template'
ID=fedora
fedora-44-xfce
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
y
--- C2b. a second change while it still runs
$ qvm-prefs work template whonix-workstation-18
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|whonix-workstation-18
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
Request refused
[exit status 126]
--- C3. back to the template in use
$ qvm-prefs work template fedora-44-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0

=== F. qubesd restarts while a change is pending (work is still running)
$ qvm-prefs work template whonix-workstation-18
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|whonix-workstation-18
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ grep -c 'name="active_template"' /var/lib/qubes/qubes.xml
1
$ systemctl restart qubesd; systemctl is-active qubesd
active
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|whonix-workstation-18
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-prefs work template fedora-44-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-shutdown --wait work
$ qvm-features --unset work gui-events-max-delay; qvm-features --unset debian-13-xfce kicksecure

=== D. Named disposable test-disp: template changed to whonix-workstation-18-dvm while it runs
$ qvm-create --class DispVM --template default-dvm --label red test-disp
$ qvm-prefs test-disp auto_cleanup
False
$ qvm-start test-disp
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE test-disp
test-disp|Running|default-dvm
$ qvm-prefs test-disp active_template
default-dvm
$ qvm-tags test-disp | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui test-disp 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T10:02:16+00:00
--- D2. the change
$ qvm-prefs test-disp template whonix-workstation-18-dvm
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE test-disp
test-disp|Running|whonix-workstation-18-dvm
$ qvm-prefs test-disp active_template
default-dvm
$ qvm-tags test-disp | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui test-disp 'qubesdb-read /qubes-base-template'
default-dvm
$ qvm-run --pass-io --no-gui test-disp 'qrexec-client-vm @default qubes.GetDate'
Request refused
[exit status 126]
--- D3. shut down: the new template applies
$ qvm-shutdown --wait test-disp
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE test-disp
test-disp|Halted|whonix-workstation-18-dvm
$ qvm-prefs test-disp active_template
whonix-workstation-18-dvm
$ qvm-tags test-disp | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-remove --force test-disp

=== E. Unnamed disposable: the change is refused while it runs
(started an unnamed disposable from default-dvm: disp8755)
$ qvm-prefs disp8755 auto_cleanup
True
$ qvm-prefs disp8755 template whonix-workstation-18-dvm
qvm-prefs: error: Cannot change template while qube is running
[exit status 1]
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE disp8755
disp8755|Running|default-dvm
$ qvm-prefs disp8755 active_template
default-dvm
$ qvm-tags disp8755 | xargs
audiovm-dom0 created-by-dom0 disp-created-by-dom0 guivm-dom0
$ qvm-kill disp8755

=== G. Disposable template test-dvm (halted) with a running named disposable: template changed
$ qvm-create --class AppVM --template fedora-44-xfce --label red test-dvm
$ qvm-prefs test-dvm template_for_dispvms True
$ qvm-create --class DispVM --template test-dvm --label red test-disp2
$ qvm-start test-disp2
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE test-dvm
test-dvm|Halted|fedora-44-xfce
$ qvm-prefs test-dvm active_template
fedora-44-xfce
$ qvm-tags test-dvm | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE test-disp2
test-disp2|Running|test-dvm
$ qvm-prefs test-disp2 active_template
test-dvm
$ qvm-tags test-disp2 | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui test-disp2 'grep ^ID= /etc/os-release'
ID=fedora
--- G2. the change
$ qvm-prefs test-dvm template debian-13-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE test-dvm
test-dvm|Halted|debian-13-xfce
$ qvm-prefs test-dvm active_template
debian-13-xfce
$ qvm-tags test-dvm | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE test-disp2
test-disp2|Running|test-dvm
$ qvm-prefs test-disp2 active_template
test-dvm
$ qvm-tags test-disp2 | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
--- G3. shut down and start the disposable: it runs the new template
$ qvm-shutdown --wait test-disp2
$ qvm-start test-disp2
$ qvm-run --pass-io --no-gui test-disp2 'grep ^ID= /etc/os-release'
ID=debian
$ qvm-shutdown --wait test-disp2
$ qvm-remove --force test-disp2 test-dvm
=== Z. end state and qubesd log
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE anon-whonix
anon-whonix|Halted|whonix-workstation-18
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Halted|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'
(gui-events-max-delay is not set)
$ journalctl -u qubesd --since '2026-12-15 09:57:03' --no-pager | grep -E 'Traceback|unhandled exception' | wc -l
0
$ journalctl -u qubesd --since '2026-12-15 09:57:03' --no-pager -p err | grep -v -- '-- No entries --' | tail -5
==== end of arm 1, stock 2026-12-15T10:05:27Z
```

</details>

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
