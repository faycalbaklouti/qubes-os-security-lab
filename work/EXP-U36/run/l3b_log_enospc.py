from u36lib import *
import datetime, subprocess, time

header("L3b qubes.Log: 4000-byte concurrent file interleaving, true ENOSPC, and logvm down")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

log("--- 0: observe wedged logvm before qubesd restart, then restart qubesd")
show("0a wedged logvm before restart", "logvm")
run("xl list logvm 2>&1 || true")
run("systemctl restart qubesd")
time.sleep(3)
app.domains.clear_cache()
show("0b logvm after qubesd restart", "logvm")

run("printf 'qubes.Log * work-test logvm allow\nqubes.Log * sender2 logvm allow\nqubes.Log * @anyvm @anyvm deny\n' > /etc/qubes/policy.d/30-u36-log.policy")

log("--- 1: logvm halted, policy allow (default autostart=yes)")
invm("work-test", "echo 'while-down-autostart' | qrexec-client-vm logvm qubes.Log; echo rc=$?", timeout=180, user="user")
show("1a logvm after autostart call", "logvm")
invm("logvm", "journalctl -b --no-pager -t 'qubes.Log(work-test)' | grep 'while-down-autostart' | tail -3")

log("--- 2: file:// concurrent 4000-byte unbuffered fprintf interleaving")
run("qvm-start --skip-if-running sender2")
run("qvm-features logvm vm-config.log-backend file:///home/user/interleave2.log")
invm("logvm", "rm -f /home/user/interleave2.log")

w_flood_py = (
    "import subprocess, time\n"
    "p = subprocess.Popen(['qrexec-client-vm', 'logvm', 'qubes.Log'], stdin=subprocess.PIPE, stdout=subprocess.PIPE)\n"
    "line = (b'A' * 3950) + b'\\n'\n"
    "t0 = time.time()\n"
    "sent = 0\n"
    "while time.time() - t0 < 8.0:\n"
    "    try:\n"
    "        p.stdin.write(line)\n"
    "        sent += 1\n"
    "        if sent % 64 == 0:\n"
    "            p.stdin.flush()\n"
    "    except BrokenPipeError:\n"
    "        break\n"
    "p.stdin.close()\n"
    "oks = p.stdout.read().count(b'OK\\n')\n"
    "p.wait()\n"
    "print(f'w_flood sent={sent} oks={oks} rc={p.returncode}')\n"
)
s2_seq_py = (
    "import subprocess, time\n"
    "p = subprocess.Popen(['qrexec-client-vm', 'logvm', 'qubes.Log'], stdin=subprocess.PIPE, stdout=subprocess.PIPE)\n"
    "for i in range(1, 151):\n"
    "    p.stdin.write(f'S2-SEQ-{i:04d}-END\\n'.encode())\n"
    "    p.stdin.flush()\n"
    "    time.sleep(0.04)\n"
    "p.stdin.close()\n"
    "oks = p.stdout.read().count(b'OK\\n')\n"
    "p.wait()\n"
    "print(f's2_seq sent=150 oks={oks} rc={p.returncode}')\n"
)
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "work-test", "cat > /tmp/w_flood.py"], input=w_flood_py.encode(), timeout=60)
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "sender2", "cat > /tmp/s2_seq.py"], input=s2_seq_py.encode(), timeout=60)

p_s2 = subprocess.Popen(["qvm-run", "--no-gui", "-p", "-u", "user", "sender2", "python3 /tmp/s2_seq.py"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
time.sleep(0.5)
invm("work-test", "python3 /tmp/w_flood.py", timeout=120, user="user")
out_s2, _ = p_s2.communicate(timeout=120)
log("sender2 result:", out_s2.decode(errors="replace").strip())
time.sleep(2)

icheck_py = (
    "import re\n"
    "clean_s2 = 0\n"
    "spliced_s2 = []\n"
    "found_nums = set()\n"
    "total = 0\n"
    "with open('/home/user/interleave2.log', 'r', errors='replace') as f:\n"
    "    for idx, line in enumerate(f, 1):\n"
    "        total += 1\n"
    "        for m in re.finditer(r'S2-SEQ-(\\d{4})-END', line):\n"
    "            found_nums.add(int(m.group(1)))\n"
    "        if re.fullmatch(r'sender2 <6> S2-SEQ-\\d{4}-END\\n', line):\n"
    "            clean_s2 += 1\n"
    "        elif 'S2-SEQ-' in line or ('sender2' in line):\n"
    "            pos = line.find('sender2')\n"
    "            if pos < 0: pos = line.find('S2-SEQ-')\n"
    "            spliced_s2.append((idx, len(line), line[max(0,pos-20):pos+45]))\n"
    "missing = sorted(set(range(1, 151)) - found_nums)\n"
    "print(f'total_lines={total} clean_s2={clean_s2} spliced_lines={len(spliced_s2)} found_s2_tokens={len(found_nums)} missing_tokens={missing[:20]}')\n"
    "for item in spliced_s2[:8]:\n"
    "    print('SPLICED:', repr(item))\n"
)
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "logvm", "cat > /tmp/icheck2.py"], input=icheck_py.encode(), timeout=60)
invm("logvm", "ls -lh /home/user/interleave2.log; python3 /tmp/icheck2.py; rm -f /home/user/interleave2.log")

log("--- 3: file:// true ENOSPC (0 bytes available to uid 1000)")
run("qvm-features logvm vm-config.log-backend file:///home/user/enospc2.log")
fill2_py = (
    "import os\n"
    "for p in ('/home/user/enospc2.log', '/home/user/filler2.bin'):\n"
    "    if os.path.exists(p): os.unlink(p)\n"
    "fd = os.open('/home/user/filler2.bin', os.O_WRONLY | os.O_CREAT, 0o644)\n"
    "st = os.statvfs('/home/user')\n"
    "chunk = b'X' * (1024 * 1024)\n"
    "sz = max(0, st.f_bavail * st.f_frsize - 64 * 1024)\n"
    "if sz > 0:\n"
    "    os.posix_fallocate(fd, 0, sz)\n"
    "os.lseek(fd, sz, os.SEEK_SET)\n"
    "while True:\n"
    "    try:\n"
    "        os.write(fd, b'X' * 4096)\n"
    "    except OSError:\n"
    "        break\n"
    "while True:\n"
    "    try:\n"
    "        os.write(fd, b'X')\n"
    "    except OSError as e:\n"
    "        print('filled to exact byte, final err:', e)\n"
    "        break\n"
    "os.close(fd)\n"
    "open('/home/user/enospc2.log', 'a').close()\n"
    "os.chown('/home/user/enospc2.log', 1000, 1000)\n"
)
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "logvm", "cat > /tmp/fill2.py"], input=fill2_py.encode(), timeout=60)
invm("logvm", "python3 /tmp/fill2.py; df -B1 /rw | tail -1; ls -la /home/user/enospc2.log")
invm("work-test", "printf 'enospc-drop-w1\nenospc-drop-w2\n' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
invm("sender2", "printf 'enospc-drop-s1\nenospc-drop-s2\n' | qrexec-client-vm logvm qubes.Log; echo rc=$?", user="user")
invm("logvm", "ls -la /home/user/enospc2.log; wc -c /home/user/enospc2.log; journalctl -b --no-pager --since '-45s' | grep -c 'enospc-drop' || true; journalctl -b --no-pager --since '-45s' | grep 'qubes.Log' | tail -6 || true; rm -f /home/user/filler2.bin /home/user/enospc2.log; df -h /rw | tail -1")
run("qvm-features --unset logvm vm-config.log-backend")

log("--- 4: logvm killed cleanly, then policy autostart=no")
run("qvm-kill logvm")
time.sleep(2)
show("4a logvm killed state", "logvm")
run("printf 'qubes.Log * work-test logvm allow autostart=no\nqubes.Log * @anyvm @anyvm deny\n' > /etc/qubes/policy.d/30-u36-log.policy")
invm("work-test", "echo 'while-killed-noautostart' | qrexec-client-vm logvm qubes.Log; echo rc=$?", timeout=60, user="user")
show("4b logvm still halted", "logvm")

log("--- 5: logvm running, killed mid-stream while sender writes lines")
run("printf 'qubes.Log * work-test logvm allow\nqubes.Log * @anyvm @anyvm deny\n' > /etc/qubes/policy.d/30-u36-log.policy")
run("qvm-start logvm")
mid_py = (
    "import subprocess, time\n"
    "p = subprocess.Popen(['qrexec-client-vm', 'logvm', 'qubes.Log'], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)\n"
    "first = p.stdout.readline()\n"
    "oks = 1 if first == b'OK\\n' else 0\n"
    "for i in range(1, 30):\n"
    "    try:\n"
    "        p.stdin.write(f'mid-{i}\\n'.encode())\n"
    "        p.stdin.flush()\n"
    "        r = p.stdout.readline()\n"
    "        if r == b'OK\\n': oks += 1\n"
    "        else: break\n"
    "    except BrokenPipeError:\n"
    "        break\n"
    "    time.sleep(0.4)\n"
    "try: p.stdin.close()\n"
    "except Exception: pass\n"
    "rc = p.wait(timeout=15)\n"
    "err = p.stderr.read().decode(errors='replace').strip()\n"
    "print(f'midstream oks={oks} rc={rc} err={err!r}')\n"
)
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "work-test", "cat > /tmp/mid.py"], input=mid_py.encode(), timeout=60)
p_mid = subprocess.Popen(["qvm-run", "--no-gui", "-p", "-u", "user", "work-test", "python3 /tmp/mid.py"], stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
time.sleep(3)
run("qvm-kill logvm")
out_mid, _ = p_mid.communicate(timeout=60)
log("5 sender midstream result:", out_mid.decode(errors="replace").strip())

run("rm -f /etc/qubes/policy.d/30-u36-log.policy")
run("qvm-kill sender2 2>&1 || true")
journal(since)
