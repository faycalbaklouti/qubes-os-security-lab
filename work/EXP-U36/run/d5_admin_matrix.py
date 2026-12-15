from u36lib import *
import datetime, json, subprocess, time

header("D5 SystemInfoCache, Limited Admin API & EXP-U23 R4.4 delta matrix, vm-stats & query_xs_memory, API tracing")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

show("0 work-test clean and running", "work-test")

def get_sysinfo():
    rc, out = sh("qubesd-query -c /var/run/qubesd.internal.sock dom0 internal.GetSystemInfo dom0 </dev/null")
    idx = out.find("{")
    return json.loads(out[idx:])["domains"]

log("--- 1: SystemInfoCache invalidation: domain-add/delete (01972b6d) vs DispVM.template change")
si0 = get_sysinfo()
log("initial named-disp in SystemInfoCache:", json.dumps(si0.get("named-disp")))
run("qvm-create --class AppVM --template fedora-44-xfce --label green u36-cache-tmp")
si_add = get_sysinfo()
log("after create u36-cache-tmp present in SystemInfoCache:", "u36-cache-tmp" in si_add)
run("qvm-remove -f u36-cache-tmp")
si_del = get_sysinfo()
log("after remove u36-cache-tmp present in SystemInfoCache:", "u36-cache-tmp" in si_del)

log("now test DispVM default_dispvm staleness in SystemInfoCache when named-disp.template changes:")
run("qvm-prefs named-disp -D default_dispvm 2>&1 || true")
run("qvm-prefs named-disp template test-dvm")
si1 = get_sysinfo()
log("before template change: actual default_dispvm=", str(app.domains["named-disp"].default_dispvm), "cached=", si1["named-disp"]["default_dispvm"])
run("python3 /root/completion-20261212/EXP-U36/u36pol.py named-disp @dispvm qubes.OpenURL")
run("qvm-prefs named-disp template test-dvm2")
app.domains.clear_cache()
si2 = get_sysinfo()
log("AFTER halted template change test-dvm -> test-dvm2: actual default_dispvm=", str(app.domains["named-disp"].default_dispvm), "cached=", si2["named-disp"]["default_dispvm"])
run("python3 /root/completion-20261212/EXP-U36/u36pol.py named-disp @dispvm qubes.OpenURL")

log("now test default-dvm -> whonix-workstation-18-dvm on named-disp:")
run("qvm-prefs named-disp template default-dvm")
_ = get_sysinfo()
run("qvm-prefs named-disp template whonix-workstation-18-dvm")
app.domains.clear_cache()
si3 = get_sysinfo()
log("AFTER default-dvm -> whonix-workstation-18-dvm: actual default_dispvm=", str(app.domains["named-disp"].default_dispvm), "cached=", si3["named-disp"]["default_dispvm"])
run("python3 /root/completion-20261212/EXP-U36/u36pol.py named-disp @dispvm qubes.OpenURL")
run("qvm-prefs named-disp template test-dvm")

log("--- 2: Limited Admin API rights & EXP-U23 delta matrix on R4.4 main")
run("cat /etc/qubes/policy.d/include/admin-global-ro /etc/qubes/policy.d/include/admin-local-ro")
run("grep -n -E 'Dom0HomeSize|backup[.]Info|vm[.]Stats|CheckWithTemplate|Suspend|Resume|ephemeral' /etc/qubes/policy.d/90-admin-default.policy")

run("qvm-tags sender2 add guivm-work-test")
run("qvm-features fedora-44-xfce u36-tpl-feat from-fedora")
run("qvm-features debian-13-xfce u36-tpl-feat from-debian")
run("qvm-start --skip-if-running work-test", timeout=600)
run("qvm-start --skip-if-running sender2", timeout=600)
run("qvm-prefs sender2 template debian-13-xfce")
show("sender2 running with deferred debian", "sender2")

pol_lines = [
    "admin.vm.List * work-test @adminvm allow",
    "admin.vm.List * work-test @tag:guivm-work-test allow",
    "admin.Events * work-test @adminvm allow",
    "admin.Events * work-test @tag:guivm-work-test allow",
    "admin.vm.Stats * work-test @adminvm allow",
    "admin.vm.Stats * work-test @tag:guivm-work-test allow",
    "admin.property.Get * work-test @adminvm allow",
    "admin.property.GetAll * work-test @adminvm allow",
    "admin.backup.Dom0HomeSize * work-test @adminvm allow",
    "admin.vm.property.Get * work-test @tag:guivm-work-test allow",
    "admin.vm.property.GetAll * work-test @tag:guivm-work-test allow",
    "admin.vm.property.Set * work-test @tag:guivm-work-test allow",
    "admin.vm.property.Reset * work-test @tag:guivm-work-test allow",
    "admin.vm.feature.Get * work-test @tag:guivm-work-test allow",
    "admin.vm.feature.List * work-test @tag:guivm-work-test allow",
    "admin.vm.feature.Set * work-test @tag:guivm-work-test allow",
    "admin.vm.feature.Remove * work-test @tag:guivm-work-test allow",
    "admin.vm.feature.CheckWithTemplate +u36-tpl-feat work-test @tag:guivm-work-test allow",
    "admin.vm.feature.CheckWithTemplateAndAdminVM +u36-tpl-feat work-test @tag:guivm-work-test allow",
    "admin.vm.tag.Set * work-test @tag:guivm-work-test allow",
    "admin.vm.tag.Remove * work-test @tag:guivm-work-test allow",
    "admin.vm.tag.List * work-test @tag:guivm-work-test allow",
    "admin.vm.volume.Set.ephemeral * work-test @tag:guivm-work-test allow",
    "admin.vm.volume.Clear * work-test @tag:guivm-work-test allow",
    "admin.vm.volume.CloneTo * work-test @tag:guivm-work-test allow",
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
    "    ('vm.List dom0 (filtered)', 'dom0', 'admin.vm.List', '', b''),",
    "    ('vm.List vault (out of scope)', 'vault', 'admin.vm.List', '', b''),",
    "    ('property.Get maxmem on dom0', 'dom0', 'admin.property.Get', 'maxmem', b''),",
    "    ('property.Get default_allowed_reboots', 'dom0', 'admin.property.Get', 'default_allowed_reboots', b''),",
    "    ('backup.Dom0HomeSize on dom0', 'dom0', 'admin.backup.Dom0HomeSize', '', b''),",
    "    ('backup.Info (not granted)', 'dom0', 'admin.backup.Info', 'nonexistent', b''),",
    "    ('in-scope Get active_template', 'sender2', 'admin.vm.property.Get', 'active_template', b''),",
    "    ('in-scope Get template', 'sender2', 'admin.vm.property.Get', 'template', b''),",
    "    ('out-of-scope Get active_template (vault)', 'vault', 'admin.vm.property.Get', 'active_template', b''),",
    "    ('in-scope Set active_template (prohibited)', 'sender2', 'admin.vm.property.Set', 'active_template', b'fedora-44-xfce'),",
    "    ('in-scope Reset active_template (prohibited)', 'sender2', 'admin.vm.property.Reset', 'active_template', b''),",
    "    ('in-scope Set allowed_reboots_counter (prohibited)', 'sender2', 'admin.vm.property.Set', 'allowed_reboots_counter', b'0'),",
    "    ('in-scope Reset allowed_reboots_counter (prohibited)', 'sender2', 'admin.vm.property.Reset', 'allowed_reboots_counter', b''),",
    "    ('in-scope Set allowed_reboots=2', 'sender2', 'admin.vm.property.Set', 'allowed_reboots', b'2'),",
    "    ('in-scope Set maxmem on running non-hotplug (refused)', 'sender2', 'admin.vm.property.Set', 'maxmem', b'800'),",
    "    ('in-scope CheckWithTemplate+u36-tpl-feat (allowed)', 'sender2', 'admin.vm.feature.CheckWithTemplate', 'u36-tpl-feat', b''),",
    "    ('in-scope CheckWithTemplate+u36-tpl-feat+deferred (narrow policy)', 'sender2', 'admin.vm.feature.CheckWithTemplate', 'u36-tpl-feat+deferred', b''),",
    "    ('out-of-scope CheckWithTemplate (vault)', 'vault', 'admin.vm.feature.CheckWithTemplate', 'u36-tpl-feat', b''),",
    "    ('in-scope feature.Set deferred-netvm-original (prohibited)', 'sender2', 'admin.vm.feature.Set', 'deferred-netvm-original', b'sys-net'),",
    "    ('in-scope feature.Set preload-dispvm (prohibited)', 'sender2', 'admin.vm.feature.Set', 'preload-dispvm', b'disp1'),",
    "    ('in-scope feature.Set preload-dispvm-completed (prohibited)', 'sender2', 'admin.vm.feature.Set', 'preload-dispvm-completed', b'1'),",
    "    ('in-scope feature.Set preload-dispvm-in-progress (prohibited)', 'sender2', 'admin.vm.feature.Set', 'preload-dispvm-in-progress', b'1'),",
    "    ('in-scope feature.Set vm-config.test', 'sender2', 'admin.vm.feature.Set', 'vm-config.test', b'hello'),",
    "    ('out-of-scope feature.Set vm-config.test on vault', 'vault', 'admin.vm.feature.Set', 'vm-config.test', b'hello'),",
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
    "    print(f'{label}: rc={rc} out={out[:140]!r} err={err.decode(errors=\"replace\").strip()!r}')",
    "p = subprocess.Popen(['qrexec-client-vm', 'dom0', 'admin.vm.Stats+'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)",
    "time.sleep(4.5)",
    "p.terminate()",
    "raw_stats = p.stdout.read()",
    "events = [chunk for chunk in raw_stats.split(bytes([0])) if chunk]",
    "print('vm.Stats chunks seen by scoped work-test:', len(events))",
    "for ev in events[:15]:",
    "    print('  STAT:', ev[:160])",
]
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "work-test", "cat > /tmp/admin_probe.py"], input=("\n".join(probe_lines) + "\n").encode(), timeout=60)
invm("work-test", "python3 /tmp/admin_probe.py", timeout=240, user="user")

log("now also test CheckWithTemplate+u36-tpl-feat+deferred when wildcard * is allowed:")
with open("/etc/qubes/policy.d/30-u36-admin.policy", "a") as f:
    f.write("admin.vm.feature.CheckWithTemplate * work-test @tag:guivm-work-test allow\n")
invm("work-test", "qrexec-client-vm sender2 admin.vm.feature.CheckWithTemplate+u36-tpl-feat | cat -v; echo; qrexec-client-vm sender2 admin.vm.feature.CheckWithTemplate+u36-tpl-feat+deferred | cat -v; echo", user="user")

run("rm -f /etc/qubes/policy.d/30-u36-admin.policy")
run("qvm-features --unset fedora-44-xfce u36-tpl-feat")
run("qvm-features --unset debian-13-xfce u36-tpl-feat")
run("qvm-prefs sender2 template fedora-44-xfce")
run("qvm-prefs sender2 allowed_reboots 0")
run("qvm-features --unset sender2 vm-config.test 2>&1 || true")
run("qvm-tags sender2 del guivm-work-test")
run("qvm-kill sender2 2>&1 || true")

log("--- 3: Per-qube memory reporting & query_xs_memory adversarial guest xenstore writes + NotifyUpdates >4300 digits")
w_xid = app.domains["work-test"].xid
log("work-test xid:", w_xid)
xs_lines = [
    "import subprocess",
    "p = subprocess.run(['which', 'xenstore-write'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)",
    "print('which xenstore-write:', p.stdout.decode().strip())",
    "cases = [('neg', '-500'), ('nonascii', '123' + chr(255)), ('text', 'abc'), ('digits100', '9'*100), ('digits2000', '9'*2000), ('digits4305', '9'*4305)]",
    "for label, val in cases:",
    "    p1 = subprocess.run(['xenstore-write', 'memory/meminfo', val], stdout=subprocess.PIPE, stderr=subprocess.PIPE)",
    "    p2 = subprocess.run(['xenstore-read', 'memory/meminfo'], stdout=subprocess.PIPE, stderr=subprocess.PIPE)",
    "    print(f'guest write {label} (len={len(val)}): write_rc={p1.returncode} err={p1.stderr.decode(errors=\"replace\").strip()!r} read_len={len(p2.stdout.strip())}')",
]
subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", "work-test", "cat > /tmp/xs_test.py"], input=("\n".join(xs_lines) + "\n").encode(), timeout=60)
invm("work-test", "python3 /tmp/xs_test.py")

stats_dom0_lines = [
    "import subprocess, time",
    "p = subprocess.Popen(['qubesd-query', '-e', 'dom0', 'admin.vm.Stats', 'work-test'], stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.PIPE)",
    "time.sleep(4.0)",
    "p.terminate()",
    "out, err = p.communicate(timeout=5)",
    "print('qubesd-query Stats work-test len=', len(out), 'head=', out[:300], 'tail=', out[-200:], 'err=', err)",
]
with open("/tmp/stats_dom0.py", "w") as f:
    f.write("\n".join(stats_dom0_lines) + "\n")
run("python3 /tmp/stats_dom0.py")

invm("work-test", "python3 -c 'import subprocess; subprocess.run([\"xenstore-write\", \"memory/meminfo\", \"9\"*2000]); subprocess.run([\"xenstore-write\", \"memory/swapinfo\", \"8\"*2000])'")
run("python3 /tmp/stats_dom0.py")
invm("work-test", "systemctl restart qubes-meminfo-writer 2>&1 || true")

log("test qubes.NotifyUpdates with 4500 ASCII digits (Python int_max_str_digits=4300 check):")
invm("work-test", "python3 -c 'import subprocess; p=subprocess.run([\"qrexec-client-vm\", \"dom0\", \"qubes.NotifyUpdates\"], input=b\"9\"*4500, capture_output=True); print(\"rc=\", p.returncode, \"out=\", p.stdout, \"err=\", p.stderr)'")

log("--- 4: API-call tracing check (qubesd.service unit & log format)")
run("systemctl cat qubesd.service")
run("qvm-kill work-test 2>&1 || true")
journal(since)
