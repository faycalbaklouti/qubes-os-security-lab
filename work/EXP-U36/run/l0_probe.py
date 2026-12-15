from u36lib import *
header("L0 is qubes.Log installed in the lab templates, and what does the policy say")
run("qvm-start work-test", 600)
invm("work-test", "rpm -q qubes-core-agent qubes-core-qrexec qubes-utils-libs qubes-db 2>&1; ls -la /etc/qubes-rpc/qubes.Log /usr/lib/qubes/vm-log 2>&1; sha256sum /usr/lib/qubes/vm-log 2>&1; cat /etc/qubes/rpc-config/qubes.Log 2>&1 | head; ls /etc/qubes/rpc-config/ | head -40")
invm("work-test", "ldd /usr/lib/qubes/vm-log 2>&1 | head -12; rpm -qf /usr/lib/qubes/vm-log 2>&1; rpm -ql qubes-core-agent | grep -i -E 'log' | head")
run("grep -rn 'qubes.Log' /etc/qubes/policy.d/ /etc/qubes-rpc/ /etc/qubes/policy.d/include/ 2>&1 | head -20")
run("ls /etc/qubes/policy.d/")
run("grep -n 'qubes.Log\\|^\\*\\|@anyvm *@anyvm' /etc/qubes/policy.d/90-default.policy | head -20; tail -5 /etc/qubes/policy.d/90-default.policy")
from u36pol import poleval
for src, tgt in (("work-test", "personal"), ("work-test", "sys-net"), ("work-test", "@default"), ("work-test", "dom0"), ("sys-net", "work-test"), ("work-test", "@dispvm")):
    log("POLICY %s -> %s qubes.Log : %s" % (src, tgt, poleval(src, tgt, "qubes.Log")))
run("qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep -i log; qvm-features dom0 2>&1 | head -20; qubes-prefs | grep -i log")
run("rpm -qa | grep -i -E 'sys-log|qubes-log' ; ls /srv/formulas/base/virtual-machines-formula/qvm/ 2>/dev/null | grep -i log; grep -rl 'sys-log\\|qubes.Log\\|log-backend' /srv/formulas /srv/salt /usr/lib/python3.13/site-packages/qubes /usr/lib/python3.13/site-packages/qubesadmin /usr/lib/python3.13/site-packages/qrexec /etc/qubes 2>/dev/null | head -20")
