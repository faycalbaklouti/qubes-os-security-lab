from u36lib import *
from u36pol import poleval
import datetime
header("W1/W2 first template change on a running qube, Whonix tags")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

def pol(src):
    for tgt, svc in (("@default", "qubes.GetDate"), ("@dispvm", "qubes.OpenURL"), ("personal", "qubes.OpenURL"), ("personal", "qubes.OpenInVM"), ("sys-whonix", "whonix.NewStatus"), ("sys-whonix", "sdwdate-gui.Connect")):
        log("POLICY %s -> %s %s : %s" % (src, tgt, svc, poleval(src, tgt, svc)))

vm = "work-test"
run("qvm-prefs %s template fedora-44-xfce" % vm)
show("W1.0 halted, template fedora", vm)
run("qvm-start %s" % vm, 600)
show("W1.1 running fedora", vm)
pol(vm)
log("--- W1: first change while running: fedora -> whonix-workstation-18")
run("qvm-prefs %s template whonix-workstation-18" % vm)
show("W1.2 running fedora, template set to whonix-workstation-18", vm)
invm(vm, "grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template")
pol(vm)
invm(vm, "qrexec-client-vm @default qubes.GetDate; echo rc=$?", user="user")
run("qvm-shutdown --wait %s" % vm, 300)
time.sleep(3)
show("W1.3 halted after shutdown", vm)
run("qvm-prefs %s template fedora-44-xfce" % vm)
show("W1.4 halted, template back to fedora", vm)

vm = "anon-whonix"
log("--- W2: running Whonix workstation, first change: whonix-workstation-18 -> fedora-44-xfce")
show("W2.0 halted", vm)
run("qvm-start %s" % vm, 900)
show("W2.1 running Whonix workstation", vm)
invm(vm, "grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template")
pol(vm)
invm(vm, "qrexec-client-vm @default qubes.GetDate; echo rc=$?", user="user")
run("qvm-prefs %s template fedora-44-xfce" % vm)
show("W2.2 running Whonix workstation, template set to fedora", vm)
invm(vm, "grep ^ID= /etc/os-release; qubesdb-read /qubes-base-template")
pol(vm)
invm(vm, "qrexec-client-vm @default qubes.GetDate; echo rc=$?", user="user")
run("qvm-shutdown --wait %s" % vm, 300)
time.sleep(3)
show("W2.3 halted after shutdown", vm)
pol(vm)
run("qvm-prefs %s template whonix-workstation-18" % vm)
show("W2.4 halted, template back to whonix-workstation-18", vm)
journal(since, "Traceback|Error|rror:|xception|denied|GetDate")
