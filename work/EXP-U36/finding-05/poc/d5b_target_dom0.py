from u36lib import *
import datetime, subprocess, time

header("D5b Scoped Admin API with target=dom0 and guest XenStore memory/meminfo with maxmem=500")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

run("qvm-prefs work-test maxmem 500")
run("qvm-start --skip-if-running work-test", timeout=600)
run("qvm-tags sender2 add guivm-work-test")
run("qvm-features fedora-44-xfce u36-tpl-feat from-fedora")
run("qvm-features debian-13-xfce u36-tpl-feat from-debian")
run("qvm-start --skip-if-running sender2", timeout=600)
run("qvm-prefs sender2 template debian-13-xfce")

pol_lines = [
    "admin.vm.List * work-test @adminvm allow target=dom0",
    "admin.vm.List * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.Stats * work-test @adminvm allow target=dom0",
    "admin.vm.Stats * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.property.Get * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.property.GetAll * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.property.Set * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.property.Reset * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.feature.Get * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.feature.List * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.feature.Set * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.feature.Remove * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.feature.CheckWithTemplate +u36-tpl-feat work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.feature.CheckWithTemplateAndAdminVM +u36-tpl-feat work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.tag.Set * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.tag.Remove * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.volume.Set.ephemeral * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.volume.Clear * work-test @tag:guivm-work-test allow target=dom0",
    "admin.vm.volume.CloneTo * work-test @tag:guivm-work-test allow target=dom0",
]
with open("/etc/qubes/policy.d/30-u36-admin.policy", "w") as f:
    f.write("\n".join(pol_lines) + "\n")

probe_lines = [
    "import subprocess, time",
    "def qcall(dest, service, arg='', payload=b''):",
    "    svc = service + ('+' + arg if arg is not None else '')",
    "    p = subprocess.run(['qrexec-client-vm', dest, svc], input=payload, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=20)",
    "    return p.returncode, p.stdout, p.stderr",
    "tests = [",
    "    ('in-scope Get active_template', 'sender2', 'admin.vm.property.Get', 'active_template', b''),",
    "    ('in-scope Get template', 'sender2', 'admin.vm.property.Get', 'template', b''),",
    "    ('in-scope Set active_template (prohibited)', 'sender2', 'admin.vm.property.Set', 'active_template', b'fedora-44-xfce'),",
    "    ('in-scope Reset active_template (prohibited)', 'sender2', 'admin.vm.property.Reset', 'active_template', b''),",
    "    ('in-scope Set allowed_reboots_counter (prohibited)', 'sender2', 'admin.vm.property.Set', 'allowed_reboots_counter', b'0'),",
    "    ('in-scope Reset allowed_reboots_counter (prohibited)', 'sender2', 'admin.vm.property.Reset', 'allowed_reboots_counter', b''),",
    "    ('in-scope Set allowed_reboots=2', 'sender2', 'admin.vm.property.Set', 'allowed_reboots', b'2'),",
    "    ('in-scope Set maxmem on running non-hotplug (refused)', 'sender2', 'admin.vm.property.Set', 'maxmem', b'800'),",
    "    ('in-scope CheckWithTemplate+u36-tpl-feat (allowed)', 'sender2', 'admin.vm.feature.CheckWithTemplate', 'u36-tpl-feat', b''),",
    "    ('in-scope CheckWithTemplate+u36-tpl-feat+deferred (narrow policy)', 'sender2', 'admin.vm.feature.CheckWithTemplate', 'u36-tpl-feat+deferred', b''),",
    "    ('in-scope feature.Set deferred-netvm-original (prohibited)', 'sender2', 'admin.vm.feature.Set', 'deferred-netvm-original', b'sys-net'),",
    "    ('in-scope feature.Set preload-dispvm (prohibited)', 'sender2', 'admin.vm.feature.Set', 'preload-dispvm', b'disp1'),",
    "    ('in-scope feature.Set preload-dispvm-completed (prohibited)', 'sender2', 'admin.vm.feature.Set', 'preload-dispvm-completed', b'1'),",
    "    ('in-scope feature.Set preload-dispvm-in-progress (prohibited)', 'sender2', 'admin.vm.feature.Set', 'preload-dispvm-in-progress', b'1'),",
    "    ('in-scope feature.Set vm-config.test', 'sender2', 'admin.vm.feature.Set', 'vm-config.test', b'hello'),",
    "    ('in-scope tag.Set guivm-dom0 (protected)', 'sender2', 'admin.vm.tag.Set', 'guivm-dom0', b''),",
    "    ('in-scope tag.Set audiovm-dom0 (protected)', 'sender2', 'admin.vm.tag.Set', 'audiovm-dom0', b''),",
    "    ('in-scope tag.Set relayvm-dom0 (protected)', 'sender2', 'admin.vm.tag.Set', 'relayvm-dom0', b''),",
    "    ('in-scope tag.Set created-by-dom0 (protected)', 'sender2', 'admin.vm.tag.Set', 'created-by-dom0', b''),",
    "    ('in-scope volume.Set.ephemeral volatile True while running', 'sender2', 'admin.vm.volume.Set.ephemeral', 'volatile', b'True'),",
    "    ('in-scope volume.Clear private while running (refused on main)', 'sender2', 'admin.vm.volume.Clear', 'private', b''),",
    "    ('in-scope volume.CloneTo private while running (refused on main)', 'sender2', 'admin.vm.volume.CloneTo', 'private', b''),",
    "]",
    "for label, dest, svc, arg, pay in tests:",
    "    rc, out, err = qcall(dest, svc, arg, pay)",
    "    print(f'{label}: rc={rc} out={out[:160]!r} err={err.decode(errors=\"replace\").strip()!r}')",
    "p = subprocess.Popen(['qrexec-client-vm', 'dom0', 'admin.vm.Stats+'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)",
    "time.sleep(4.0)",
    "p.terminate()",
    "raw_stats = p.stdout.read()",
    "names = set()",
    "parts = raw_stats.split(bytes([0]))",
    "for idx, tok in enumerate(parts):",
    "    if tok == b'vm-stats' and idx > 0:",
    "        names.add(parts[idx-1].decode(errors='replace'))",
    "print('vm.Stats qube names seen by scoped work-test:', sorted(names))",
]
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "work-test", "cat > /tmp/admin_probe2.py"], input=("\n".join(probe_lines) + "\n").encode(), timeout=60)
invm("work-test", "python3 /tmp/admin_probe2.py", timeout=240, user="user")

with open("/etc/qubes/policy.d/30-u36-admin.policy", "a") as f:
    f.write("admin.vm.feature.CheckWithTemplate * work-test @tag:guivm-work-test allow target=dom0\n")
invm("work-test", "qrexec-client-vm sender2 admin.vm.feature.CheckWithTemplate+u36-tpl-feat | tr '\\0' ' '; echo; qrexec-client-vm sender2 admin.vm.feature.CheckWithTemplate+u36-tpl-feat+deferred | tr '\\0' ' '; echo", user="user")

run("rm -f /etc/qubes/policy.d/30-u36-admin.policy")
run("qvm-features --unset fedora-44-xfce u36-tpl-feat")
run("qvm-features --unset debian-13-xfce u36-tpl-feat")
run("qvm-prefs sender2 template fedora-44-xfce")
run("qvm-prefs sender2 allowed_reboots 0")
run("qvm-features --unset sender2 vm-config.test 2>&1 || true")
run("qvm-tags sender2 del guivm-work-test")
run("qvm-kill sender2 2>&1 || true")

log("--- 2: Guest XenStore memory/meminfo writes with maxmem=500 (memory balancing enabled)")
xs_lines = [
    "import subprocess",
    "subprocess.run(['systemctl', 'stop', 'qubes-meminfo-writer'], stderr=subprocess.DEVNULL)",
    "cases = [('neg', '-500'), ('nonascii', '123' + chr(255)), ('text', 'abc'), ('digits100', '9'*100), ('digits2000', '9'*2000), ('digits4305', '9'*4305)]",
    "for label, val in cases:",
    "    p1 = subprocess.run(['xenstore-write', '--', 'memory/meminfo', val], stdout=subprocess.PIPE, stderr=subprocess.PIPE)",
    "    p2 = subprocess.run(['xenstore-read', 'memory/meminfo'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)",
    "    print(f'guest write {label} (len={len(val)}): write_rc={p1.returncode} err={p1.stderr.decode(errors=\"replace\").strip()!r} read_len={len(p2.stdout.strip())}')",
]
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "work-test", "cat > /tmp/xs_test2.py"], input=("\n".join(xs_lines) + "\n").encode(), timeout=60)
invm("work-test", "python3 /tmp/xs_test2.py")

run("python3 /tmp/stats_dom0.py")
invm("work-test", "python3 -c 'import subprocess; subprocess.run([\"xenstore-write\", \"--\", \"memory/meminfo\", \"9\"*2000]); subprocess.run([\"xenstore-write\", \"--\", \"memory/swapinfo\", \"8\"*2000])'")
run("python3 /tmp/stats_dom0.py")
invm("work-test", "systemctl start qubes-meminfo-writer 2>&1 || true")
run("qvm-kill work-test 2>&1 || true")
journal(since)
