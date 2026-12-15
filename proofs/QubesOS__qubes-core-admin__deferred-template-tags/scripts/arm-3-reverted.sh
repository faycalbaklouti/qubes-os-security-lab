#!/bin/bash
D=/root/deferred-template-test
START=$(date '+%Y-%m-%d %H:%M:%S')
t() { printf '$ %s\n' "$1"; bash -c "$1" 2>&1; local rc=$?; [ $rc -eq 0 ] || echo "[exit status $rc]"; }
show() { t "qvm-ls --raw-data --fields NAME,STATE,TEMPLATE $1"; t "qvm-prefs $1 active_template"; t "qvm-tags $1 | xargs"; }
guest() { t "qvm-run --pass-io --no-gui $1 '$2'"; }
settle() { for i in $(seq 1 60); do [ "$(qvm-prefs $1 active_template 2>/dev/null)" = "$(qvm-prefs $1 template 2>/dev/null)" ] && [ "$(qvm-ls --raw-data --fields STATE $1)" = Halted ] && return 0; sleep 1; done; echo "(active_template still differs from template 60 s after shutdown)"; }
pol() { python3 $D/pol.py "$@" 2>&1 | grep -v 'compat-4.0 directive'; }
events_start() { python3 -u $D/events.py "$@" > $D/events.log 2>&1 & EVPID=$!; for i in $(seq 1 50); do grep -q LISTENING $D/events.log 2>/dev/null && break; sleep 0.2; done; }
events_stop() { sleep 1; kill $EVPID 2>/dev/null; wait $EVPID 2>/dev/null; echo "events seen by an Admin API client:"; grep -v LISTENING $D/events.log | sed 's/^/  /'; }

cat > $D/pol.py <<'PY'
import pathlib
import sys

from qrexec import utils as qutils
from qrexec.policy import parser


def poleval(source, target, service):
    policy = parser.FilePolicy(policy_path=pathlib.Path("/etc/qubes/policy.d"))
    request = parser.Request(
        service, "+", source, target, system_info=qutils.get_system_info()
    )
    try:
        res = policy.evaluate(request)
    except parser.AccessDenied as err:
        return "deny (%s)" % err
    where = "%s:%s" % (res.rule.filepath.name, res.rule.lineno)
    if isinstance(res, parser.AllowResolution):
        return "allow, target %s (%s)" % (res.target, where)
    return "ask (%s)" % where


for spec in sys.argv[2:]:
    target, service = spec.split(":", 1)
    print("policy: %s -> %s %s: %s" % (sys.argv[1], target, service, poleval(sys.argv[1], target, service)))
PY
cat > $D/events.py <<'PY'
import asyncio
import sys

import qubesadmin
import qubesadmin.events

names = sys.argv[1:]


def show(subject, event, **kwargs):
    if subject is None or subject.name not in names:
        return
    detail = " ".join("%s=%s" % (k, kwargs[k]) for k in ("newvalue", "oldvalue", "tag", "feature", "value") if k in kwargs)
    print(subject.name, event, detail, flush=True)


async def main():
    dispatcher = qubesadmin.events.EventsDispatcher(qubesadmin.Qubes())
    for event in ("property-set:template", "property-set:active_template", "property-reset:active_template", "domain-tag-add:*", "domain-tag-delete:*", "domain-feature-set:gui-events-max-delay"):
        dispatcher.add_handler(event, show)
    dispatcher.add_handler("connection-established", lambda *_a, **_k: print("LISTENING", flush=True))
    await dispatcher.listen_for_events()


asyncio.run(main())
PY

echo "==== arm 3, fix reverted: qubes-core-dom0 built from main fb2b66d8, the same source without the fix"
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), $(date -u +%FT%TZ), $(cat /etc/qubes-release)"
t "rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure"
t "cd /usr/lib/python3.13/site-packages && sha256sum qubes/vm/appvm.py qubes/vm/dispvm.py"
t "systemctl is-active qubesd"

echo
echo "=== A. Whonix-Workstation qube anon-whonix: template changed to fedora-44-xfce while it runs"
t "qvm-start anon-whonix"
show anon-whonix
guest anon-whonix "qubesdb-read /qubes-base-template"
guest anon-whonix "qrexec-client-vm @default qubes.GetDate"
echo "--- A2. the change"
events_start anon-whonix
t "qvm-prefs anon-whonix template fedora-44-xfce"
events_stop
show anon-whonix
guest anon-whonix "qubesdb-read /qubes-base-template"
pol anon-whonix @default:qubes.GetDate personal:qubes.OpenURL personal:qubes.OpenInVM @dispvm:qubes.OpenURL sys-whonix:sdwdate-gui.Connect
guest anon-whonix "qrexec-client-vm @default qubes.GetDate"
echo "--- A3. back to the template in use"
t "qvm-prefs anon-whonix template whonix-workstation-18"
show anon-whonix
guest anon-whonix "qrexec-client-vm @default qubes.GetDate"
echo "--- A4. change again, then shut down and start: the new template applies"
t "qvm-prefs anon-whonix template fedora-44-xfce"
t "qvm-shutdown --wait anon-whonix"
settle anon-whonix
show anon-whonix
t "qvm-start anon-whonix"
guest anon-whonix "qubesdb-read /qubes-base-template; grep ^ID= /etc/os-release"
t "qvm-shutdown --wait anon-whonix"
settle anon-whonix
echo "--- A5. halted qube: a template change applies at once"
t "qvm-prefs anon-whonix template whonix-workstation-18"
show anon-whonix

echo
echo "=== B. Fedora qube work: template changed to whonix-workstation-18 while it runs"
t "qvm-start work"
show work
t "qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'"
guest work "grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template"
guest work "qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck"
guest work "qrexec-client-vm @default qubes.GetDate"
echo "--- B1b. a value that is not a template is refused, nothing is deferred"
t "qvm-prefs work template sys-net"
show work
echo "--- B2. the change"
events_start work
t "qvm-prefs work template whonix-workstation-18"
events_stop
show work
t "qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'"
guest work "grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template"
pol work sys-whonix:sdwdate-gui.Connect sys-whonix:sdwdate-gui.ConnectCheck sys-whonix:whonix.NewStatus @default:qubes.GetDate
guest work "qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck"
guest work "qrexec-client-vm @default qubes.GetDate"
echo "--- B3. back to the template in use"
t "qvm-prefs work template fedora-44-xfce"
show work
t "qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'"
echo "--- B4. change again, then shut down: the new template applies"
t "qvm-prefs work template whonix-workstation-18"
t "qvm-shutdown --wait work"
settle work
show work
t "qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'"
echo "--- B5. halted qube: a template change applies at once"
t "qvm-prefs work template fedora-44-xfce"
show work
t "qvm-features --unset work gui-events-max-delay"

echo
echo "=== C. Kicksecure tag: work changed to a Debian template that carries the kicksecure feature"
t "qvm-features debian-13-xfce kicksecure 1"
t "qvm-start work"
show work
guest work "qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck"
echo "--- C2. the change"
t "qvm-prefs work template debian-13-xfce"
show work
guest work "grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template"
guest work "qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck"
echo "--- C2b. a second change while it still runs"
t "qvm-prefs work template whonix-workstation-18"
show work
guest work "qrexec-client-vm sys-whonix sdwdate-gui.ConnectCheck"
echo "--- C3. back to the template in use"
t "qvm-prefs work template fedora-44-xfce"
show work

echo
echo "=== F. qubesd restarts while a change is pending (work is still running)"
t "qvm-prefs work template whonix-workstation-18"
show work
t "grep -c 'name=\"active_template\"' /var/lib/qubes/qubes.xml"
t "systemctl restart qubesd; systemctl is-active qubesd"
for i in $(seq 1 60); do qvm-ls --raw-data --fields NAME work >/dev/null 2>&1 && break; sleep 1; done
show work
t "qvm-prefs work template fedora-44-xfce"
show work
t "qvm-shutdown --wait work"
settle work
t "qvm-features --unset work gui-events-max-delay; qvm-features --unset debian-13-xfce kicksecure"

echo
echo "=== D. Named disposable test-disp: template changed to whonix-workstation-18-dvm while it runs"
t "qvm-create --class DispVM --template default-dvm --label red test-disp"
t "qvm-prefs test-disp auto_cleanup"
t "qvm-start test-disp"
show test-disp
guest test-disp "qrexec-client-vm @default qubes.GetDate"
echo "--- D2. the change"
t "qvm-prefs test-disp template whonix-workstation-18-dvm"
show test-disp
guest test-disp "qubesdb-read /qubes-base-template"
guest test-disp "qrexec-client-vm @default qubes.GetDate"
echo "--- D3. shut down: the new template applies"
t "qvm-shutdown --wait test-disp"
settle test-disp
show test-disp
t "qvm-remove --force test-disp"

echo
echo "=== E. Unnamed disposable: the change is refused while it runs"
qvm-run --dispvm=default-dvm --no-gui 'sleep 300' >/dev/null 2>&1 &
for i in $(seq 1 120); do DISP=$(qvm-ls --raw-data --fields NAME,CLASS,STATE | grep -E '^disp[0-9]+\|DispVM\|Running' | head -1 | cut -d'|' -f1); [ -n "$DISP" ] && [ "$(qvm-prefs $DISP auto_cleanup 2>/dev/null)" = True ] && [ "$(qvm-features $DISP preload-dispvm-in-progress 2>/dev/null)" = "" ] && [ "$(qvm-ls --raw-data --fields NAME default-dvm >/dev/null 2>&1; qvm-features default-dvm preload-dispvm 2>/dev/null | tr ' ' '\n' | grep -c -x "$DISP")" = 0 ] && break; DISP=; sleep 2; done
echo "(started an unnamed disposable from default-dvm: ${DISP:-none found})"
t "qvm-prefs $DISP auto_cleanup"
t "qvm-prefs $DISP template whonix-workstation-18-dvm"
show $DISP
t "qvm-kill $DISP"

echo
echo "=== G. Disposable template test-dvm (halted) with a running named disposable: template changed"
t "qvm-create --class AppVM --template fedora-44-xfce --label red test-dvm"
t "qvm-prefs test-dvm template_for_dispvms True"
t "qvm-create --class DispVM --template test-dvm --label red test-disp2"
t "qvm-start test-disp2"
show test-dvm
show test-disp2
guest test-disp2 "grep ^ID= /etc/os-release"
echo "--- G2. the change"
t "qvm-prefs test-dvm template debian-13-xfce"
show test-dvm
show test-disp2
echo "--- G3. shut down and start the disposable: it runs the new template"
t "qvm-shutdown --wait test-disp2"
t "qvm-start test-disp2"
guest test-disp2 "grep ^ID= /etc/os-release"
t "qvm-shutdown --wait test-disp2"
t "qvm-remove --force test-disp2 test-dvm"

echo "=== Z. end state and qubesd log"
show anon-whonix
show work
t "qvm-features work | grep gui-events-max-delay || echo '(gui-events-max-delay is not set)'"
t "journalctl -u qubesd --since '$START' --no-pager | grep -E 'Traceback|unhandled exception' | wc -l"
t "journalctl -u qubesd --since '$START' --no-pager -p err | grep -v -- '-- No entries --' | tail -5"
echo "==== end of arm 3, fix reverted $(date -u +%FT%TZ)"
