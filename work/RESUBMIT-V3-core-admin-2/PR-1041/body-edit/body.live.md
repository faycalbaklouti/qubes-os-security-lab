The Whonix and Kicksecure extensions update the tags of a running qube at once when an administrator first switches it to or from a Whonix or Kicksecure template. The qube still runs the old system until it shuts down.

Security grounds: a compromised qube can then call qrexec services that dom0 refused before the change. I reproduced it on Qubes OS 4.4.1 (development). Right after a running Whonix-Workstation was switched to a Fedora template, it could read the dom0 clock with `qubes.GetDate`, which policy refuses for Whonix-Workstations. The test showed no Tor bypass, IP address leak or code execution. The qube is meant to get that access at its next start, when it runs the new template. Qubes OS 4.3 refuses this change while the qube runs, so it isn't affected.

The extensions update the tags in their `property-set:template` handlers, which run before the qube class records the old template as `active_template`. Record the old template in `property-pre-set:template` instead, the way the netvm handler records a deferred netvm change, so every handler of the change sees the template in use.

I installed `qubes-core-dom0` built from `main` with and without this commit. Without this commit, the call above succeeds right after the template change. With this commit, the call is still refused after the change, and the tags follow the new template at shutdown. Switching to a Whonix-Workstation template and back now leaves `gui-events-max-delay` unset. The Kicksecure case used a Debian template with the `kicksecure` feature set. The two updated unit tests fail on `main` and pass with this commit, and lint passes. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/README.md

<details><summary>Before: the installed qubes-core-dom0 4.4.1-1.96</summary>

The complete run ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/arm-1-stock.sh.log)). Lines starting with `policy:` evaluate the installed policy with the qrexec policy parser. The event lines list what an `admin.Events` client received. The policy evaluator and the event listener are defined at the top of [the script](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/scripts/arm-1-stock.sh).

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

<details><summary>After: built from main fb2b66d8 with this commit</summary>

The complete run ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/arm-2-patched.sh.log)). In A5 and B5, halted qubes still pick up a new template at once. In D, named disposables now keep their tags while they run. In E, a running disposable with `auto_cleanup` enabled still refuses the change. In F, a pending change survives a qubesd restart.

In G3, `qvm-shutdown` retried once, because the named disposable took 81 s to shut down ([journal](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/g3-journal.txt)). Section G changes the template of the halted disposable template, so the new code returns at once for that change. I repeated section G with this commit. The two shutdowns took 12 s and 8 s ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/arm-2g-repeat.sh.log)).

```text
==== arm 2, patched: qubes-core-dom0 built from main fb2b66d8 plus the fix
dom0 boot_id 6017e654-9932-4833-b107-ce10721d6aaf, 2026-12-15T10:05:34Z, Qubes release 4.4.1 (Rdevel)
$ rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure
qubes-core-dom0-4.4.1-1.fix.fc41.noarch
qubes-core-admin-addon-whonix-4.4.0-1.4.fc41.noarch
qubes-core-admin-addon-kicksecure-4.3.2-1.6.fc41.noarch
$ cd /usr/lib/python3.13/site-packages && sha256sum qubes/vm/appvm.py qubes/vm/dispvm.py
5ea6f0f30b732e2053c139981d4c8596560f67bff9c0644e1a70a7d8fb031e3b  qubes/vm/appvm.py
18943e70aaf08ab0dd52cfeee53cca64dc42aab6276d7fcce8643019934b0ab4  qubes/vm/dispvm.py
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
  anon-whonix property-set:active_template newvalue=whonix-workstation-18 oldvalue=whonix-workstation-18
  anon-whonix property-set:template newvalue=fedora-44-xfce oldvalue=whonix-workstation-18
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE anon-whonix
anon-whonix|Running|fedora-44-xfce
$ qvm-prefs anon-whonix active_template
whonix-workstation-18
$ qvm-tags anon-whonix | xargs
anon-vm audiovm-dom0 created-by-dom0 guivm-dom0 sdwdate-gui-client
$ qvm-run --pass-io --no-gui anon-whonix 'qubesdb-read /qubes-base-template'
whonix-workstation-18
policy: anon-whonix -> @default qubes.GetDate: deny (denied by policy /etc/qubes/policy.d/90-default.policy:34)
policy: anon-whonix -> personal qubes.OpenURL: deny (denied by policy /etc/qubes/policy.d/80-whonix.policy:43)
policy: anon-whonix -> personal qubes.OpenInVM: deny (denied by policy /etc/qubes/policy.d/80-whonix.policy:38)
policy: anon-whonix -> @dispvm qubes.OpenURL: ask (80-whonix.policy:40)
policy: anon-whonix -> sys-whonix sdwdate-gui.Connect: allow, target sys-whonix (80-whonix.policy:6)
$ qvm-run --pass-io --no-gui anon-whonix 'qrexec-client-vm @default qubes.GetDate'
Request refused
[exit status 126]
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
2026-12-15T10:08:58+00:00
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
  work property-set:active_template newvalue=fedora-44-xfce oldvalue=fedora-44-xfce
  work property-set:template newvalue=whonix-workstation-18 oldvalue=fedora-44-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|whonix-workstation-18
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'
(gui-events-max-delay is not set)
$ qvm-run --pass-io --no-gui work 'grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template'
ID=fedora
fedora-44-xfce
policy: work -> sys-whonix sdwdate-gui.Connect: deny (denied by policy /etc/qubes/policy.d/80-whonix.policy:9)
policy: work -> sys-whonix sdwdate-gui.ConnectCheck: deny (denied by policy /etc/qubes/policy.d/80-whonix.policy:10)
policy: work -> sys-whonix whonix.NewStatus: deny (denied by policy /etc/qubes/policy.d/80-whonix.policy:25)
policy: work -> @default qubes.GetDate: allow, target dom0 (90-default.policy:35)
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
Request refused
[exit status 126]
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T10:09:06+00:00
--- B3. back to the template in use
$ qvm-prefs work template fedora-44-xfce
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE work
work|Running|fedora-44-xfce
$ qvm-prefs work active_template
fedora-44-xfce
$ qvm-tags work | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'
(gui-events-max-delay is not set)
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
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui work 'grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template'
ID=fedora
fedora-44-xfce
$ qvm-run --pass-io --no-gui work 'qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck'
Request refused
[exit status 126]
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
audiovm-dom0 created-by-dom0 guivm-dom0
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
2026-12-15T10:10:45+00:00
--- D2. the change
$ qvm-prefs test-disp template whonix-workstation-18-dvm
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE test-disp
test-disp|Running|whonix-workstation-18-dvm
$ qvm-prefs test-disp active_template
default-dvm
$ qvm-tags test-disp | xargs
audiovm-dom0 created-by-dom0 guivm-dom0
$ qvm-run --pass-io --no-gui test-disp 'qubesdb-read /qubes-base-template'
default-dvm
$ qvm-run --pass-io --no-gui test-disp 'qrexec-client-vm @default qubes.GetDate'
2026-12-15T10:10:48+00:00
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
(started an unnamed disposable from default-dvm: disp53)
$ qvm-prefs disp53 auto_cleanup
True
$ qvm-prefs disp53 template whonix-workstation-18-dvm
qvm-prefs: error: Cannot change template while qube is running
[exit status 1]
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE disp53
disp53|Running|default-dvm
$ qvm-prefs disp53 active_template
default-dvm
$ qvm-tags disp53 | xargs
audiovm-dom0 created-by-dom0 disp-created-by-dom0 guivm-dom0
$ qvm-kill disp53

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
Error: Retrying shutdown of qubes that timed out: test-disp2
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
$ journalctl -u qubesd --since '2026-12-15 10:05:34' --no-pager | grep -E 'Traceback|unhandled exception' | wc -l
0
$ journalctl -u qubesd --since '2026-12-15 10:05:34' --no-pager -p err | grep -v -- '-- No entries --' | tail -5
==== end of arm 2, patched 2026-12-15T10:14:45Z
```

</details>

<details><summary>Reverted: built from main fb2b66d8 without this commit</summary>

The complete run ([log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/live/arm-3-reverted.sh.log)). Once timestamps and disposable names are normalized, this log differs from the one with the installed package only in the run label and the package release.

```text
==== arm 3, fix reverted: qubes-core-dom0 built from main fb2b66d8, the same source without the fix
dom0 boot_id 6017e654-9932-4833-b107-ce10721d6aaf, 2026-12-15T10:14:51Z, Qubes release 4.4.1 (Rdevel)
$ rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure
qubes-core-dom0-4.4.1-1.main.fc41.noarch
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
2026-12-15T10:15:52+00:00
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
2026-12-15T10:17:26+00:00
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
2026-12-15T10:19:44+00:00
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
(started an unnamed disposable from default-dvm: disp2674)
$ qvm-prefs disp2674 auto_cleanup
True
$ qvm-prefs disp2674 template whonix-workstation-18-dvm
qvm-prefs: error: Cannot change template while qube is running
[exit status 1]
$ qvm-ls --raw-data --fields NAME,STATE,TEMPLATE disp2674
disp2674|Running|default-dvm
$ qvm-prefs disp2674 active_template
default-dvm
$ qvm-tags disp2674 | xargs
audiovm-dom0 created-by-dom0 disp-created-by-dom0 guivm-dom0
$ qvm-kill disp2674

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
$ journalctl -u qubesd --since '2026-12-15 10:14:51' --no-pager | grep -E 'Traceback|unhandled exception' | wc -l
0
$ journalctl -u qubesd --since '2026-12-15 10:14:51' --no-pager -p err | grep -v -- '-- No entries --' | tail -5
==== end of arm 3, fix reverted 2026-12-15T10:22:35Z
```

</details>

<details><summary>Unit tests on main, with the new test, with the fix and with the fix reverted</summary>

In a Fedora 41 container with Python 3.13.9 and pytest 8.3.4, on four checkouts ([unit-checkouts.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/scripts/unit-checkouts.sh)). The output of the first three runs is complete.

`main` fb2b66d8:

```text
$ cd /work/main && QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py -p no:cacheprovider
losetup: /tmp/tmp.TWMGDgNEpt: failed to set up loop device: No such file or directory
losetup: device node /dev/loop0 (7:0) is lost. You may use mknod(1) to recover it.
running egg_info
creating test-packages/qubes.egg-info
writing test-packages/qubes.egg-info/PKG-INFO
writing dependency_links to test-packages/qubes.egg-info/dependency_links.txt
writing entry points to test-packages/qubes.egg-info/entry_points.txt
writing top-level names to test-packages/qubes.egg-info/top_level.txt
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
reading manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
adding license file 'LICENSE'
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0
rootdir: /work/main
configfile: setup.cfg
plugins: platformdirs-4.14.10
collected 42 items

qubes/tests/vm/appvm.py ......                                           [ 14%]
qubes/tests/vm/dispvm.py ....................................            [100%]

=============================== warnings summary ===============================
qubes/tests/vm/appvm.py::TC_90_AppVM::test_000_init
  /work/main/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
======================== 42 passed, 1 warning in 2.45s =========================
```

`main` with only `qubes/tests/vm/appvm.py` of this commit:

```text
$ cd /work/main-new-test && QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py -p no:cacheprovider
losetup: /tmp/tmp.zEhJc5bt6K: failed to set up loop device: No such file or directory
losetup: device node /dev/loop0 (7:0) is lost. You may use mknod(1) to recover it.
running egg_info
creating test-packages/qubes.egg-info
writing test-packages/qubes.egg-info/PKG-INFO
writing dependency_links to test-packages/qubes.egg-info/dependency_links.txt
writing entry points to test-packages/qubes.egg-info/entry_points.txt
writing top-level names to test-packages/qubes.egg-info/top_level.txt
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
reading manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
adding license file 'LICENSE'
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0
rootdir: /work/main-new-test
configfile: setup.cfg
plugins: platformdirs-4.14.10
collected 42 items

qubes/tests/vm/appvm.py ...F..                                           [ 14%]
qubes/tests/vm/dispvm.py .......F............................            [100%]

=================================== FAILURES ===================================
_________________ TC_90_AppVM.test_003_template_change_running _________________

    def test_003_template_change_running(self):
        vm = self.get_vm()
        self.assertEqual(vm.template, self.template)
        self.assertEqual(vm.template, vm.active_template)
>       defer_tpl(self=self, qube=vm, template_alt=self.template_alt)

qubes/tests/vm/appvm.py:267: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 
qubes/tests/vm/appvm.py:127: in defer_tpl
    self.assertEqual(active_seen, [template_orig] * 3)
E   AssertionError: Lists differ: [<Tem[16 chars]183458e10 name='test-inst-template-alt' qid=20[2206 chars]one>] != [<Tem[16 chars]18345b110 name='test-inst-template' qid=1 allo[2196 chars]one>]
E   
E   First differing element 0:
E   <Temp[15 chars]183458e10 name='test-inst-template-alt' qid=20[688 chars]None>
E   <Temp[15 chars]18345b110 name='test-inst-template' qid=1 allo[683 chars]None>
E   
E   Diff is 5925 characters long. Set self.maxDiff to None to see it.
____________________ TC_00_DispVM.test_007_template_change _____________________

    @mock.patch("qubes.vm.qubesvm.QubesVM.start")
    @mock.patch("os.symlink")
    @mock.patch("os.makedirs")
    def test_007_template_change(
        self,
        _mock_makedirs,
        _mock_symlink,
        mock_start,
    ):
        mock_start.side_effect = self.mock_coro
        self.appvm.template_for_dispvms = True
        self.appvm_alt.template_for_dispvms = True
        orig_getitem = self.app.domains.__getitem__
        with mock.patch.object(
            self.app, "domains", wraps=self.app.domains
        ) as mock_domains:
            mock_domains.configure_mock(
                **{
                    "get_new_unused_dispid": mock.Mock(return_value=42),
                    "__getitem__.side_effect": orig_getitem,
                }
            )
            dispvm = self.app.add_new_vm(
                qubes.vm.dispvm.DispVM, name="test-dispvm", template=self.appvm
            )
>           qubes.tests.vm.appvm.defer_tpl(
                self=self, qube=dispvm, template_alt=self.appvm_alt
            )

qubes/tests/vm/dispvm.py:378: 
_ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ 
qubes/tests/vm/appvm.py:127: in defer_tpl
    self.assertEqual(active_seen, [template_orig] * 3)
E   AssertionError: Lists differ: [<AppVM at 0x771182f93890 name='test-vm-alt' qid=3 allowed_rebo[2370 chars]ate>] != [<AppVM at 0x771182f93390 name='test-vm' qid=2 allowed_reboots_[2362 chars]ate>]
E   
E   First differing element 0:
E   <AppVM at 0x771182f93890 name='test-vm-alt' qid=3 allowed_rebo[745 chars]late>
E   <AppVM at 0x771182f93390 name='test-vm' qid=2 allowed_reboots_[741 chars]late>
E   
E   Diff is 4073 characters long. Set self.maxDiff to None to see it.
=============================== warnings summary ===============================
qubes/tests/vm/appvm.py::TC_90_AppVM::test_000_init
  /work/main-new-test/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
=========================== short test summary info ============================
FAILED qubes/tests/vm/appvm.py::TC_90_AppVM::test_003_template_change_running
FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_007_template_change - Ass...
=================== 2 failed, 40 passed, 1 warning in 2.75s ====================
```

This commit:

```text
$ cd /work/fix && QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py -p no:cacheprovider
losetup: /tmp/tmp.lFr420Z40Z: failed to set up loop device: No such file or directory
losetup: device node /dev/loop0 (7:0) is lost. You may use mknod(1) to recover it.
running egg_info
creating test-packages/qubes.egg-info
writing test-packages/qubes.egg-info/PKG-INFO
writing dependency_links to test-packages/qubes.egg-info/dependency_links.txt
writing entry points to test-packages/qubes.egg-info/entry_points.txt
writing top-level names to test-packages/qubes.egg-info/top_level.txt
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
reading manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
adding license file 'LICENSE'
writing manifest file 'test-packages/qubes.egg-info/SOURCES.txt'
============================= test session starts ==============================
platform linux -- Python 3.13.9, pytest-8.3.4, pluggy-1.5.0
rootdir: /work/fix
configfile: setup.cfg
plugins: platformdirs-4.14.10
collected 42 items

qubes/tests/vm/appvm.py ......                                           [ 14%]
qubes/tests/vm/dispvm.py ....................................            [100%]

=============================== warnings summary ===============================
qubes/tests/vm/appvm.py::TC_90_AppVM::test_000_init
  /work/fix/qubes/tests/__init__.py:516: DeprecationWarning: There is no current event loop
    self.loop = asyncio.get_event_loop()

-- Docs: https://docs.pytest.org/en/stable/how-to/capture-warnings.html
======================== 42 passed, 1 warning in 2.70s =========================
```

This commit with its two changed code files taken from `main`, cut to its summary ([complete log](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/unit/fix-reverted.txt)):

```text
$ cd /work/fix-reverted && QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests qubes/tests/vm/appvm.py qubes/tests/vm/dispvm.py -p no:cacheprovider
[... 90 lines ...]
=========================== short test summary info ============================
FAILED qubes/tests/vm/appvm.py::TC_90_AppVM::test_003_template_change_running
FAILED qubes/tests/vm/dispvm.py::TC_00_DispVM::test_007_template_change - Ass...
=================== 2 failed, 40 passed, 1 warning in 2.74s ====================
```

</details>

<details><summary>Lint and the full suite on main and on this commit</summary>

With [ci-run.sh](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/scripts/ci-run.sh) in the same container. The black and mypy output is complete. The pylint and `./run-tests` output is cut to its end, with a link to each complete log. The logs of the fix are in `fix-02e01cde`, the commit that was tested, which has the same tree as this one.

`main` fb2b66d8:

```text
$ python3 -m black -l80 --diff --check --extend-exclude artifacts/ qubes
All done! ✨ 🍰 ✨
134 files would be left unchanged.
$ mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
Collecting types-pytz
  Downloading types_pytz-2026.6.0.20261206-py3-none-any.whl.metadata (1.8 kB)
Downloading types_pytz-2026.6.0.20261206-py3-none-any.whl (10 kB)
Installing collected packages: types-pytz
Successfully installed types-pytz-2026.6.0.20261206
WARNING: Running pip as the 'root' user can result in broken permissions and conflicting behaviour with the system package manager, possibly rendering your system unusable.It is recommended to use a virtual environment instead: https://pip.pypa.io/warnings/venv. Use the --root-user-action option if you know what you are doing and want to suppress this warning.
qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
Installing missing stub packages:
/usr/bin/python3 -m pip install types-pytz


Success: no issues found in 63 source files
$ PYTHONPATH=test-packages:/work/qubes-core-qrexec python3 -m pylint qubes
[... 125 lines: the statistics tables of the report ...]
Messages by category
--------------------

+-----------+-------+---------+-----------+
|type       |number |previous |difference |
+===========+=======+=========+===========+
|convention |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|refactor   |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|warning    |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|error      |0      |NC       |NC         |
+-----------+-------+---------+-----------+



Messages
--------

+-----------+------------+
|message id |occurrences |
+===========+============+




------------------------------------
Your code has been rated at 10.00/10
$ QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests
[... 7886 lines ...]
= 14 failed, 1073 passed, 125 skipped, 3 xfailed, 1 warning, 36 errors in 306.06s (0:05:06) =
```

Complete logs: [pylint](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/ci/main-fb2b66d8/pylint.txt), [run-tests](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/ci/main-fb2b66d8/tests.txt).

This commit:

```text
$ python3 -m black -l80 --diff --check --extend-exclude artifacts/ qubes
All done! ✨ 🍰 ✨
134 files would be left unchanged.
$ mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes
qubes/api/admin.py:1846: note: By default the bodies of untyped functions are not checked, consider using --check-untyped-defs  [annotation-unchecked]
Success: no issues found in 63 source files
$ PYTHONPATH=test-packages:/work/qubes-core-qrexec python3 -m pylint qubes
[... 125 lines: the statistics tables of the report ...]
Messages by category
--------------------

+-----------+-------+---------+-----------+
|type       |number |previous |difference |
+===========+=======+=========+===========+
|convention |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|refactor   |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|warning    |0      |NC       |NC         |
+-----------+-------+---------+-----------+
|error      |0      |NC       |NC         |
+-----------+-------+---------+-----------+



Messages
--------

+-----------+------------+
|message id |occurrences |
+===========+============+




------------------------------------
Your code has been rated at 10.00/10
$ QUBES_TEST_SKIP_DEP=1 PYTHONPATH=test-packages:/work/qubes-core-qrexec ./run-tests
[... 7886 lines ...]
= 14 failed, 1073 passed, 125 skipped, 3 xfailed, 1 warning, 36 errors in 311.19s (0:05:11) =
```

Complete logs: [pylint](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/ci/fix-02e01cde/pylint.txt), [run-tests](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9f1cb76a0ee6c6879a4c73ea7de3e917b08a8e50/proofs/QubesOS__qubes-core-admin__deferred-template-tags/logs/ci/fix-02e01cde/tests.txt).

Both runs end with the same 14 failures and 36 errors, all in storage pool tests. In both logs, 37 of them can't find a `mkfs` tool, 4 can't find an unused loop device, and 9 find a test directory that already exists.

</details>

Fixes QubesOS/qubes-issues#11418

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, patch and tests by Claude Fable 5.2 with the commit message revised by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Opus 5.5.
Written with AI assistance.
