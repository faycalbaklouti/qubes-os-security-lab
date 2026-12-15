from u36lib import *
import datetime, subprocess
header("L1 qubes.Log: identity, sanitising, priorities, back ends")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

def push(vm, path, content, mode="755"):
    p = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", vm, "cat > %s && chmod %s %s" % (path, mode, path)], input=content.encode(), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
    log("PUSH %s:%s rc=%d %s" % (vm, path, p.returncode, p.stdout.decode(errors="replace").strip()))

for name in ("logvm", "sender2"):
    if name not in app.domains:
        run("qvm-create --class AppVM --template fedora-44-xfce --label green %s" % name)
        run("qvm-prefs %s netvm ''" % name)
        run("qvm-prefs %s maxmem 0" % name)
POL = "/etc/qubes/policy.d/30-u36-log.policy"
open(POL, "w").write("qubes.Log * work-test logvm allow\nqubes.Log * sender2 logvm allow\nqubes.Log * @anyvm @anyvm deny\n")
run("cat %s" % POL)
for name in ("logvm", "work-test", "sender2"):
    run("qvm-start --skip-if-running %s" % name, 600)
invm("logvm", "rpm -q qubes-core-agent systemd; systemctl is-active systemd-journald; qubesdb-read /vm-config/log-backend 2>&1; id user")

SEND = r'''#!/bin/bash
# sends the test lines to the log qube and prints what comes back
{
  printf 'plain line from %s\n' "$(hostname)"
  printf '<3>priority 3 line\n'
  printf '<0>priority 0 line\n'
  printf '<191>priority 191 line\n'
  printf '<999>priority 999 line\n'
  printf '<1234>four digits\n'
  printf '<-1>negative\n'
  printf 'esc \033[31mred\033[0m bell \007 cr \r overwritten tab \t end\n'
  printf 'sender2 <6> a line that imitates another qube\n'
  printf 'qubes.Log(sender2)[1]: imitates the syslog tag\n'
  printf 'invalid utf8 \377\376 and overlong \300\257 end\n'
  printf 'nul \000 after nul\n'
  printf 'utf8 ok: \316\262 \360\237\231\202 rlo \342\200\256 txt\n'
  printf 'crlf line\r\n'
  printf '\n'
  printf 'no newline at end'
} | QREXEC_REMOTE_DOMAIN=sender2 qrexec-client-vm logvm qubes.Log
echo "rc=$?"
'''
push("work-test", "/tmp/send.sh", SEND)
push("sender2", "/tmp/send.sh", SEND)
log("--- syslog back end (default): sender work-test")
invm("logvm", "nohup script -qfc 'sleep 40' /tmp/tty-user.log >/dev/null 2>&1 & sleep 2; echo started", user="user")
invm("work-test", "/tmp/send.sh", user="user")
time.sleep(4)
invm("logvm", "journalctl -b --no-pager -o json --since '-90s' | python3 -c 'import sys,json\nfor l in sys.stdin:\n    d=json.loads(l)\n    if \"qubes.Log\" in str(d.get(\"SYSLOG_IDENTIFIER\",\"\")):\n        print(d.get(\"PRIORITY\"), d.get(\"SYSLOG_IDENTIFIER\"), d.get(\"_UID\"), d.get(\"_COMM\"), d.get(\"_SYSTEMD_UNIT\"), repr(d.get(\"MESSAGE\")))'")
time.sleep(36)
invm("logvm", "cat -v /tmp/tty-user.log | head -20; echo ---; journalctl -b --no-pager --since '-120s' | grep -i -E 'broadcast|wall' | head")
log("--- a qube without an allow rule")
invm("logvm", "echo x | qrexec-client-vm work-test qubes.Log; echo rc=$?", user="user")
log("--- file back end")
run("qvm-features logvm vm-config.log-backend file:///home/user/qubes-log.txt")
invm("logvm", "qubesdb-read /vm-config/log-backend")
invm("work-test", "/tmp/send.sh", user="user")
invm("sender2", "/tmp/send.sh", user="user")
invm("logvm", "ls -la /home/user/qubes-log.txt; cat -v /home/user/qubes-log.txt")
log("--- file back end with a path that cannot be opened, and an unknown value")
run("qvm-features logvm vm-config.log-backend file:///nonexistent-dir/x.log")
invm("work-test", "echo 'line with bad path' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
run("qvm-features logvm vm-config.log-backend 'bogus %s %n value'")
invm("work-test", "echo 'line with bogus backend' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
run("qvm-features logvm vm-config.log-backend file://relative.log")
invm("work-test", "echo 'line with relative path' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
invm("logvm", "journalctl -b --no-pager --since '-60s' | grep -E 'qubes.Log' | tail -12; ls -la /home/user/relative.log ~user/relative.log /relative.log 2>&1 | head")
log("--- stderr back end")
run("qvm-features logvm vm-config.log-backend stderr")
invm("work-test", "echo '<3>line for stderr' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
run("qvm-features --unset logvm vm-config.log-backend")
invm("logvm", "qubesdb-read /vm-config/log-backend; echo rc=$?")
journal(since, "Traceback|rror|xception|denied|qubes.Log")
