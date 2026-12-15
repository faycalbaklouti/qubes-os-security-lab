from u36lib import *
import datetime, json, subprocess, time

header("L3 qubes.Log: journald JSON, concurrent file interleaving, disk full ENOSPC, logvm down")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

log("--- 1: journald JSON check of PRIORITY, SYSLOG_IDENTIFIER, _UID, _SYSTEMD_UNIT")
run("qvm-features --unset logvm vm-config.log-backend 2>&1 | tail -1")
invm("work-test", "printf 'plain line\n<0>emerg line\n<3>err line\n<7>debug line\n<191>pri191 line\n' | qrexec-client-vm logvm qubes.Log", user="user")
py_jcheck = (
    "import sys, json\n"
    "for line in sys.stdin:\n"
    "    d = json.loads(line)\n"
    "    if 'qubes.Log(work-test)' in str(d.get('SYSLOG_IDENTIFIER', '')):\n"
    "        print(d.get('PRIORITY'), d.get('SYSLOG_IDENTIFIER'), d.get('_UID'), d.get('_COMM'), d.get('_SYSTEMD_UNIT'), repr(d.get('MESSAGE')))\n"
)
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "logvm", "cat > /tmp/jcheck.py"], input=py_jcheck.encode(), timeout=60)
invm("logvm", "journalctl -b --no-pager -o json --since '-30s' | python3 /tmp/jcheck.py | tail -10")

log("--- 2: file:// concurrent unbuffered fprintf mid-line interleaving")
run("qvm-features logvm vm-config.log-backend file:///home/user/interleave.log")
invm("logvm", "rm -f /home/user/interleave.log")
seq_script = "for i in $(seq 1 120); do echo S2-MARK-$i; sleep 0.1; done | qrexec-client-vm logvm qubes.Log | wc -l"
flood_script = "L=$(head -c 3900 /dev/zero | tr '\\0' A); (timeout 10 yes $L) | qrexec-client-vm logvm qubes.Log | wc -l"
p_s2 = subprocess.Popen(["qvm-run", "--no-gui", "-p", "-u", "user", "sender2", seq_script], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
time.sleep(1)
invm("work-test", flood_script, timeout=120, user="user")
out_s2, _ = p_s2.communicate(timeout=120)
log("sender2 OK count:", out_s2.decode(errors="replace").strip())
time.sleep(2)
py_icheck = (
    "import re\n"
    "clean_s2 = 0\n"
    "corrupted_s2 = []\n"
    "bad_prefix = []\n"
    "total_lines = 0\n"
    "with open('/home/user/interleave.log', 'r', errors='replace') as f:\n"
    "    for idx, line in enumerate(f, 1):\n"
    "        total_lines += 1\n"
    "        if line.startswith('sender2 <6> S2-MARK-'):\n"
    "            if re.fullmatch(r'sender2 <6> S2-MARK-\\d+\\n', line):\n"
    "                clean_s2 += 1\n"
    "            else:\n"
    "                corrupted_s2.append((idx, line[:80], line[-80:]))\n"
    "        elif 'S2-MARK-' in line or 'sender2' in line:\n"
    "            corrupted_s2.append((idx, line[:80], line[-80:]))\n"
    "        elif not line.startswith('work-test <6> AAAA'):\n"
    "            bad_prefix.append((idx, line[:100]))\n"
    "print(f'total_lines={total_lines} clean_s2={clean_s2} corrupted_s2={len(corrupted_s2)} bad_prefix={len(bad_prefix)}')\n"
    "for item in corrupted_s2[:6]:\n"
    "    print('CORRUPT_S2:', repr(item))\n"
    "for item in bad_prefix[:6]:\n"
    "    print('BAD_PREFIX:', repr(item))\n"
)
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "logvm", "cat > /tmp/icheck.py"], input=py_icheck.encode(), timeout=60)
invm("logvm", "ls -la /home/user/interleave.log; python3 /tmp/icheck.py; rm -f /home/user/interleave.log")

log("--- 3: file:// real disk full (ENOSPC)")
run("qvm-features logvm vm-config.log-backend file:///home/user/enospc.log")
py_fill = (
    "import os\n"
    "st = os.statvfs('/rw')\n"
    "avail = st.f_bavail * st.f_frsize\n"
    "keep = 1024 * 1024\n"
    "sz = max(0, avail - keep)\n"
    "with open('/home/user/filler.bin', 'wb') as f:\n"
    "    f.truncate(0)\n"
    "os.posix_fallocate(os.open('/home/user/filler.bin', os.O_WRONLY | os.O_CREAT, 0o644), 0, sz)\n"
    "st2 = os.statvfs('/rw')\n"
    "print(f'before={avail} allocated={sz} after_avail={st2.f_bavail * st2.f_frsize}')\n"
)
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "logvm", "cat > /tmp/fill.py"], input=py_fill.encode(), timeout=60)
invm("logvm", "rm -f /home/user/enospc.log /home/user/filler.bin; python3 /tmp/fill.py; df -h /rw | tail -1")
invm("work-test", "L=$(head -c 3900 /dev/zero | tr '\\0' Z); for i in $(seq 1 600); do echo $L; done | qrexec-client-vm logvm qubes.Log | wc -l", timeout=120, user="user")
invm("logvm", "df -h /rw | tail -1; ls -la /home/user/enospc.log; touch /home/user/enospc-probe 2>&1 || true")
invm("work-test", "printf 'after-enospc-w1\nafter-enospc-w2\n' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
invm("sender2", "printf 'after-enospc-s1\nafter-enospc-s2\n' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
invm("logvm", "grep -c 'after-enospc' /home/user/enospc.log || true; journalctl -b --no-pager --since '-60s' | grep -c 'after-enospc' || true; journalctl -b --no-pager --since '-60s' | grep -i -E 'space|qubes.Log' | tail -6; rm -f /home/user/filler.bin /home/user/enospc.log /home/user/enospc-probe; df -h /rw | tail -1")
run("qvm-features --unset logvm vm-config.log-backend")

log("--- 4: what senders do when logvm is down")
run("qvm-shutdown --wait logvm")
log("4a: policy allow (default autostart=yes), logvm halted")
invm("work-test", "echo 'while-down-autostart' | qrexec-client-vm logvm qubes.Log; echo rc=$?", timeout=180, user="user")
show("4a logvm state", "logvm")
invm("logvm", "journalctl -b --no-pager -t 'qubes.Log(work-test)' --since '-60s' | grep 'while-down-autostart' | tail -3")

log("4b: policy allow autostart=no, logvm halted")
run("qvm-shutdown --wait logvm")
run("printf 'qubes.Log * work-test logvm allow autostart=no\nqubes.Log * sender2 logvm allow autostart=no\nqubes.Log * @anyvm @anyvm deny\n' > /etc/qubes/policy.d/30-u36-log.policy")
invm("work-test", "echo 'while-down-noautostart' | qrexec-client-vm logvm qubes.Log; echo rc=$?", timeout=60, user="user")
show("4b logvm state", "logvm")

log("4c: logvm killed mid-stream")
run("printf 'qubes.Log * work-test logvm allow\nqubes.Log * sender2 logvm allow\nqubes.Log * @anyvm @anyvm deny\n' > /etc/qubes/policy.d/30-u36-log.policy")
run("qvm-start logvm")
p_mid = subprocess.Popen(["qvm-run", "--no-gui", "-p", "-u", "user", "work-test",
                          "(for i in $(seq 1 40); do echo mid-$i; sleep 0.5; done) | qrexec-client-vm logvm qubes.Log; echo rc=$?"],
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
time.sleep(4)
run("qvm-kill logvm")
out_mid, _ = p_mid.communicate(timeout=60)
log("4c sender after logvm kill:", out_mid.decode(errors="replace").replace("\n", " | "))

run("rm -f /etc/qubes/policy.d/30-u36-log.policy")
run("qvm-shutdown --wait sender2 2>&1 || true")
journal(since)
