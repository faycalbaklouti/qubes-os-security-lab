from u36lib import *
import datetime, subprocess
header("L2 qubes.Log: flood, starvation, disk")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

def push(vm, path, content, mode="755"):
    p = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", vm, "cat > %s && chmod %s %s" % (path, mode, path)], input=content.encode(), stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=120)
    log("PUSH %s:%s rc=%d %s" % (vm, path, p.returncode, p.stdout.decode(errors="replace").strip()))

FLOOD = r'''#!/bin/bash
L=$(head -c 4000 /dev/zero | tr '\0' A)
S=$(date +%s.%N)
( timeout "$1" yes "$L" ) | qrexec-client-vm logvm qubes.Log | wc -l > /tmp/flood.oks
E=$(date +%s.%N)
echo "flood: seconds=$(echo "$E - $S" | bc) OK-replies=$(cat /tmp/flood.oks)"
'''
SEQ = r'''#!/bin/bash
for i in $(seq 1 "$1"); do echo "B-seq $i"; sleep 0.2; done | qrexec-client-vm logvm qubes.Log | wc -l > /tmp/seq.oks
echo "seq: sent=$1 OK-replies=$(cat /tmp/seq.oks)"
'''
push("work-test", "/tmp/flood.sh", FLOOD)
push("sender2", "/tmp/seq.sh", SEQ)
run("qvm-features --unset logvm vm-config.log-backend 2>&1 | tail -1")
invm("logvm", "journalctl --disk-usage; df -h / /rw /var/log | cat; systemd-analyze cat-config systemd/journald.conf 2>/dev/null | grep -v '^#' | grep -E 'RateLimit|SystemMaxUse|Storage|ForwardToWall|MaxLevelWall' ; systemctl show qubes-qrexec-agent -p ControlGroup; journalctl --rotate; journalctl --vacuum-time=1s >/dev/null 2>&1; journalctl --disk-usage")
log("--- A: journald back end. sender2 sends 150 numbered lines (5 per second) while work-test floods for 25 s")
p_seq = subprocess.Popen(["qvm-run", "--no-gui", "-p", "-u", "user", "sender2", "/tmp/seq.sh 150"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
time.sleep(3)
invm("work-test", "/tmp/flood.sh 25", timeout=200, user="user")
out, _ = p_seq.communicate(timeout=200)
log("sender2:", out.decode(errors="replace").strip())
time.sleep(5)
invm("logvm", "journalctl -b --no-pager -t 'qubes.Log(sender2)' --since '-120s' | grep -c 'B-seq'; journalctl -b --no-pager -t 'qubes.Log(work-test)' --since '-120s' | grep -c AAAA; journalctl -b --no-pager --since '-120s' | grep -i -E 'suppress|rate.?limit|dropped|missed' | tail -8; journalctl --disk-usage; df -h / | tail -1; journalctl -b --no-pager -t 'qubes.Log(sender2)' --since '-120s' | grep 'B-seq' | sed -e 's/.*B-seq //' | tr '\\n' ' ' | cut -c1-700", timeout=200)
log("--- B: file back end, private volume almost full")
run("qvm-features logvm vm-config.log-backend file:///home/user/flood-log.txt")
invm("logvm", "rm -f /home/user/flood-log.txt /home/user/qubes-log.txt /home/user/relative.log; df -B1M /rw | tail -1; A=$(df -B1M --output=avail /rw | tail -1); fallocate -l $((A-120))M /home/user/filler.bin; df -h /rw | tail -1", timeout=200)
p_seq = subprocess.Popen(["qvm-run", "--no-gui", "-p", "-u", "user", "sender2", "/tmp/seq.sh 150"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
time.sleep(3)
invm("work-test", "/tmp/flood.sh 25", timeout=200, user="user")
out, _ = p_seq.communicate(timeout=200)
log("sender2:", out.decode(errors="replace").strip())
time.sleep(3)
invm("logvm", "df -h /rw | tail -1; ls -la /home/user/flood-log.txt; grep -c '^work-test ' /home/user/flood-log.txt; grep -c '^sender2 .*B-seq' /home/user/flood-log.txt; grep '^sender2 .*B-seq' /home/user/flood-log.txt | sed -e 's/.*B-seq //' | tr '\\n' ' ' | cut -c1-500; echo; tail -c 200 /home/user/flood-log.txt | cat -v | tail -2; journalctl -b --no-pager --since '-90s' | grep -i -E 'space|qubes.Log' | grep -v AAAA | tail -5", timeout=200)
log("--- after the disk is full: one more line from each sender")
invm("work-test", "echo 'after-full from work-test' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
invm("sender2", "echo 'after-full from sender2' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
invm("logvm", "grep -c 'after-full' /home/user/flood-log.txt; journalctl -b --no-pager --since '-30s' | grep -c 'after-full'; rm -f /home/user/filler.bin /home/user/flood-log.txt; df -h /rw | tail -1")
run("qvm-features --unset logvm vm-config.log-backend")
