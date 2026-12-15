#!/usr/bin/python3
import os
import pathlib
import subprocess
import sys
import time

D = pathlib.Path("/root/completion-20261212/EXP-U40/misc")
D.mkdir(parents=True, exist_ok=True)
POLICY = pathlib.Path("/etc/qubes/policy.d/29-e2e-exp-u40-misc.policy")
LOG = open(D / "misc-run.log", "a")


def log(*a):
    print(" ".join(str(x) for x in a), file=LOG, flush=True)


def sh(cmd, timeout=900):
    r = subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)
    log("+", cmd, f"rc={r.returncode}", r.stdout.strip()[-3000:], ("ERR:" + r.stderr.strip()[-800:]) if r.stderr.strip() else "")
    return r


def vm(name, cmd, user="user", timeout=600, inp=None):
    r = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", user, name, cmd], text=True,
                       capture_output=True, timeout=timeout, input=inp)
    log(f"+ [{name}/{user}] {cmd[:200]} rc={r.returncode}\n{r.stdout.rstrip()[-4000:]}"
        + (f"\nSTDERR: {r.stderr.strip()[-800:]}" if r.stderr.strip() else ""))
    return r


def wait_up(name, limit=1500):
    t0 = time.time()
    while time.time() - t0 < limit:
        sh(f"qvm-start --skip-if-running {name}", timeout=limit)
        if subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", name, "true"],
                          capture_output=True, timeout=300).returncode == 0:
            log(f"{name} up after {time.time() - t0:.0f}s")
            return True
        time.sleep(10)
    return False


def create(name, tpl, mem=500):
    if sh(f"qvm-check -q {name}").returncode != 0:
        sh(f"qvm-create -t {tpl} -l red --property netvm= --property memory={mem} --property maxmem=0 "
           f"--property qrexec_timeout=900 {name}")


def header(phase):
    log(f"\n===== {phase} {time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} dom0_boot_id="
        f"{pathlib.Path('/proc/sys/kernel/random/boot_id').read_text().strip()}")


WATCH = r"""
for i in $(seq 1 600); do
  p=$(pgrep -f /usr/lib/qubes/qfile-unpacker | head -1)
  if [ -n "$p" ]; then
    echo "pid=$p"; cat /proc/$p/attr/current 2>/dev/null; echo
    ps -o pid,user,label,args -p $p 2>/dev/null || ps -o pid,user,args -p $p
    cat /proc/$p/attr/apparmor/current 2>/dev/null
    break
  fi
  sleep 0.05
done
"""


def unpacker():
    header("unpacker confinement during qvm-copy")
    src = "e2e-exp-u40-cpsrc"
    create(src, "fedora-44-xfce", 600)
    wait_up(src)
    vm(src, "head -c 400000000 /dev/zero > /home/user/u40-big.bin; ls -la /home/user/u40-big.bin")
    for tpl in sys.argv[2:] or ["fedora-44-xfce", "debian-13-xfce"]:
        dst = "e2e-exp-u40-cpdst"
        sh(f"qvm-kill {dst}; qvm-remove -f {dst}")
        create(dst, tpl, 800)
        wait_up(dst)
        POLICY.write_text(f"qubes.Filecopy * {src} {dst} allow\n")
        vm(dst, "grep PRETTY /etc/os-release; cat /sys/kernel/security/lsm; getenforce 2>/dev/null; "
                "(aa-status 2>/dev/null | grep -i -E 'qfile|qubes' || echo 'no qubes AppArmor profile loaded'); "
                "ls -Z /usr/lib/qubes/qfile-unpacker 2>/dev/null; id -Z 2>/dev/null; "
                "cat /proc/$(pgrep -o -f qrexec-agent)/attr/current 2>/dev/null; echo", user="root")
        watcher = subprocess.Popen(["qvm-run", "--no-gui", "-p", "-u", "root", dst, WATCH],
                                   text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        time.sleep(3)
        vm(src, f"qvm-copy-to-vm {dst} /home/user/u40-big.bin 2>&1 | tail -2", timeout=900)
        out, err = watcher.communicate(timeout=900)
        log(f"[{tpl}] unpacker context during copy:\n{out}\n{err[-300:]}")
        vm(dst, "ls -laZ /home/user/QubesIncoming/*/u40-big.bin 2>/dev/null || ls -la /home/user/QubesIncoming/*/")
        sh(f"qvm-kill {dst}; qvm-remove -f {dst}")
    POLICY.unlink(missing_ok=True)
    sh(f"qvm-kill {src}; qvm-remove -f {src}")


def unicopy():
    header("qvm-copy of Unicode 16 file names into Fedora and Debian targets")
    src = "e2e-exp-u40-usrc"
    create(src, os.environ.get("U40_UNISRC", "fedora-44-xfce"), 500)
    wait_up(src)
    sender_deb = os.environ.get("U40_UNISRC_DEB")
    if sender_deb:
        subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", src, "cat > /var/tmp/sender-lib.deb"],
                       input=pathlib.Path(sender_deb).read_bytes(), capture_output=True, timeout=300)
        vm(src, "sha256sum /var/tmp/sender-lib.deb; dpkg -i /var/tmp/sender-lib.deb 2>&1 | tail -2", user="root")
    vm(src, "grep PRETTY /etc/os-release; (dpkg-query -W libqubes-pure0 2>/dev/null || rpm -q qubes-utils-libs); "
            "sha256sum /usr/lib/libqubes-pure.so.0 /usr/lib64/libqubes-pure.so.0 2>/dev/null")
    names = {"plain": "u40-plain.txt", "tje": "u40-\u1c89-tje.txt", "cjkexti": "u40-\U0002ebf0-cjkexti.txt",
             "outlined_digit": "u40-\U0001ccf0-digit.txt"}
    script = "import os\n" + "".join(
        f"open(os.path.expanduser('~/{n}'), 'w').write('x\\n')\n" for n in names.values())
    vm(src, "python3 -", inp=script)
    vm(src, "ls ~ | grep u40- | od -c | head -8")
    for tpl in sys.argv[2:] or ["fedora-44-xfce", "debian-13-xfce"]:
        dst = "e2e-exp-u40-udst"
        sh(f"qvm-kill {dst}; qvm-remove -f {dst}")
        create(dst, tpl, 500)
        wait_up(dst)
        POLICY.write_text(f"qubes.Filecopy * {src} {dst} allow\n")
        vm(dst, "grep PRETTY /etc/os-release; (dpkg-query -W libqubes-pure0 2>/dev/null || rpm -q qubes-utils-libs); "
                "cat /etc/qubes/rpc-config/qubes.Filecopy 2>/dev/null", user="root")
        for key, n in names.items():
            vm(src, f"/usr/lib/qubes/qubes-fs-tree-check --allow-symlinks --allow-directories --machine -- ~/{n} "
                    ">/dev/null 2>&1; echo sender_check_rc=$? '(0: qubes.Filecopy, 2: qubes.Filecopy+allow-all-names)'")
            r = vm(src, f"qvm-copy-to-vm {dst} ~/{n} > /tmp/cp.out 2>&1; echo rc=$?; tail -2 /tmp/cp.out")
            log(f"[{tpl}] {key}: {r.stdout.strip()!r}")
        vm(dst, "ls -la ~/QubesIncoming/*/ 2>&1 | od -c | head -20")
        sh(f"qvm-kill {dst}; qvm-remove -f {dst}")
    POLICY.unlink(missing_ok=True)
    sh(f"qvm-kill {src}; qvm-remove -f {src}")


def connectudp():
    header("PR #703 qubes.ConnectUDP Debian package between two Debian qubes (runtime install)")
    tpl = sys.argv[2] if len(sys.argv) > 2 else "debian-13-xfce"
    a, b = "e2e-exp-u40-ka", "e2e-exp-u40-kb"
    for n in (a, b):
        create(n, tpl, 500)
        wait_up(n)
    deb = pathlib.Path("/root/completion-20261212/EXP-U40/artifacts/pr703/qubes-core-agent_4.3.48-1_amd64.deb").read_bytes()
    for n in (a, b):
        r = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", n,
                            "cat > /var/tmp/pr703.deb && dpkg -i /var/tmp/pr703.deb 2>&1 | tail -2; "
                            "dpkg-query -W qubes-core-agent; ls -l /usr/bin/qvm-connect-udp /etc/qubes-rpc/qubes.ConnectUDP; "
                            "sha256sum /usr/bin/qvm-connect-udp /usr/lib/qubes/connect-udp-service"],
                           input=deb, capture_output=True, timeout=600)
        log(f"[{n}] install pr703:", r.stdout.decode(errors="replace"), r.stderr.decode(errors="replace")[-400:])
    POLICY.write_text(f"qubes.ConnectUDP +53 {a} {b} allow\nqubes.ConnectUDP * {a} {b} deny\n")
    server = ("import socket\ns=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)\ns.bind(('127.0.0.1',53))\n"
              "while True:\n    d,addr=s.recvfrom(4096)\n    s.sendto(b'echo:'+d,addr)\n")
    vm(b, "cat > /tmp/echo.py && (setsid python3 /tmp/echo.py > /tmp/echo.log 2>&1 &) ; sleep 2; ss -lunp | grep ':53 '",
       user="root", inp=server)
    client = ("import socket,sys\ns=socket.socket(socket.AF_INET,socket.SOCK_DGRAM)\ns.settimeout(10)\nok=0\n"
              "for i in range(20):\n    s.sendto(f'q{i}'.encode(),('127.0.0.1',int(sys.argv[1])))\n"
              "    try:\n        d,_=s.recvfrom(4096)\n        ok+= d==f'echo:q{i}'.encode()\n    except OSError as e:\n        print('err',e)\n"
              "print('answered',ok,'of 20')\n")
    vm(a, "cat > /tmp/cl.py", inp=client)
    vm(a, f"(setsid qvm-connect-udp 1053:{b}:53 > /tmp/cu53.log 2>&1 &); sleep 5; python3 /tmp/cl.py 1053; cat /tmp/cu53.log | tail -3",
       timeout=600)
    vm(a, f"(setsid qvm-connect-udp 15353:{b}:5353 > /tmp/cu5353.log 2>&1 &); sleep 5; python3 /tmp/cl.py 15353; "
          "sleep 3; cat /tmp/cu5353.log | tail -3; pgrep -a qvm-connect-udp", timeout=600)
    POLICY.unlink(missing_ok=True)
    for n in (a, b):
        sh(f"qvm-kill {n}; qvm-remove -f {n}")


def k1():
    header("EXP-U21 finding-01 (K1) on Debian qubes")
    tpl = sys.argv[2] if len(sys.argv) > 2 else "debian-13-xfce"
    a, b = "e2e-exp-u40-ka", "e2e-exp-u40-kb"
    for n in (a, b):
        create(n, tpl, 400)
        wait_up(n)
    POLICY.write_text(f"u21.Zero * {a} {b} allow\n")
    vm(b, "mkdir -p /usr/local/etc/qubes-rpc && printf '#!/bin/sh\\nexec cat /dev/zero\\n' > /usr/local/etc/qubes-rpc/u21.Zero "
          "&& chmod 755 /usr/local/etc/qubes-rpc/u21.Zero && ls -l /usr/local/etc/qubes-rpc/u21.Zero", user="root")
    vm(a, "grep PRETTY /etc/os-release; dpkg-query -W qubes-core-qrexec libqrexec-utils4 2>/dev/null || rpm -q qubes-core-qrexec-vm qubes-core-qrexec-libs; "
          "sha256sum $(command -v qrexec-client-vm) /usr/lib/x86_64-linux-gnu/libqrexec-utils.so.* /usr/lib64/libqrexec-utils.so.* 2>/dev/null")
    vm(a, "rm -f /tmp/k1.rc /tmp/k1.err; (sh -c '( qrexec-client-vm " + b + " u21.Zero < /dev/null 2>/tmp/k1.err; "
          "echo \"qrexec-client-vm exit status $?\" > /tmp/k1.rc ) | (sleep 3; exit 0)' >/dev/null 2>&1 &) ; sleep 8; "
          "pgrep -a qrexec-client-vm")
    log(f"killing {b} at {time.strftime('%H:%M:%S', time.gmtime())}")
    sh(f"qvm-kill {b}")
    for wait in (30, 60, 90):
        time.sleep(30)
        r = vm(a, "ps -o pid,stat,etime,wchan:24,args -C qrexec-client-vm 2>/dev/null; cat /tmp/k1.rc 2>/dev/null || echo no-exit-status-yet")
        log(f"[k1 +{wait}s after kill] {r.stdout.strip()}")
    POLICY.unlink(missing_ok=True)
    for n in (a, b):
        sh(f"qvm-kill {n}; qvm-remove -f {n}")


if __name__ == "__main__":
    globals()[sys.argv[1]]()
    log(f"===== done {sys.argv[1:]} {time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())}")
