# u63lib.py - EXP-U63 helpers for dom0 test scripts (written for this lane from the finding reports)
import datetime, shlex, subprocess, time

def now():
    return datetime.datetime.now(datetime.timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ')

def log(msg):
    print(f'[{now()}] {msg}', flush=True)

def run(cmd, timeout=240, show=True):
    t0 = time.time()
    try:
        p = subprocess.run(cmd, shell=True, capture_output=True, text=True, timeout=timeout)
        rc, out = p.returncode, (p.stdout + p.stderr).rstrip()
    except subprocess.TimeoutExpired as e:
        rc, out = 'TIMEOUT', ((e.stdout or b'').decode(errors='replace') + (e.stderr or b'').decode(errors='replace')).rstrip()
    if show:
        print(f'$ {cmd}\n{out}\n  -> rc={rc} ({time.time()-t0:.1f}s)', flush=True)
    return rc, out

def header(title):
    print(f'# {title}', flush=True)
    run("echo host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ); "
        "echo 'env: nested Qubes OS R4.4 dev lab (private overlay), KSM on at L0, dom0 KSM off'; "
        "rpm -q qubes-core-dom0 qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure qubes-core-qrexec-dom0")

def qstate(vm, label=''):
    import qubesadmin
    app = qubesadmin.Qubes()
    d = app.domains[vm]
    st = {'vm': vm, 'power': d.get_power_state(), 'template': str(d.template)}
    if hasattr(d, 'active_template'):
        st['active_template'] = str(d.active_template)
        st['active_template_is_default'] = d.property_is_default('active_template')
    try:
        st['xid'] = d.xid
    except Exception as e:
        st['xid'] = repr(e)
    st['tags'] = sorted(t for t in d.tags if not t.startswith('created-by-'))
    st['gui-events-max-delay'] = d.features.get('gui-events-max-delay', None)
    print(f'STATE {label}: {st}', flush=True)
    return st

def guest(vm, cmd, timeout=90, user='user'):
    return run(f'qvm-run -p --no-autostart -u {user} {vm} {shlex.quote(cmd)}', timeout=timeout)

def guest_os(vm):
    return guest(vm, "grep -E '^(ID|VERSION_ID)=' /etc/os-release | tr '\\n' ' '; echo; cat /proc/uptime")

def guest_call(src, dst, service, stdin='', timeout=30, local=''):
    feed = f'printf %s {shlex.quote(stdin)} | ' if stdin else ': | '
    rc, out = guest(src, f'{feed}timeout {timeout} qrexec-client-vm {dst} {service} {local}; echo guest_rc=$?', timeout=timeout + 60)
    return out

def pol(service, src, dst, arg='+'):
    from qrexec.policy.parser import FilePolicy, Request
    from qrexec.utils import get_system_info
    from qrexec.exc import AccessDenied
    policy = FilePolicy()
    req = Request(service, arg, src, dst, system_info=get_system_info())
    try:
        rule = policy.find_matching_rule(req)
        where = f'{rule.filepath.name}:{rule.lineno}'
    except AccessDenied as e:
        line = f'POLICY {service}{arg} {src} -> {dst}: deny (no matching rule)'
        print(line, flush=True)
        return line
    try:
        res = policy.evaluate(req)
        kind = type(res).__name__.replace('Resolution', '').lower()
        extra = ''
        tgt = getattr(res, 'target', None)
        if tgt:
            extra = f' target={tgt}'
        line = f'POLICY {service}{arg} {src} -> {dst}: {kind}{extra} [{where}]'
    except AccessDenied:
        line = f'POLICY {service}{arg} {src} -> {dst}: deny [{where}]'
    print(line, flush=True)
    return line

def pjournal(since):
    run(f"journalctl -u qubes-qrexec-policy-daemon --since @{int(since)} --no-pager -o short-iso | tail -25")

def start(vm):
    run(f'qvm-start {vm}', timeout=600)
    for _ in range(30):
        rc, _out = run(f'qvm-run -p --no-autostart {vm} true', timeout=60, show=False)
        if rc == 0:
            break
        time.sleep(5)
    log(f'{vm} up: xid={run(f"xl domid {vm}", show=False)[1]}')

def shutdown(vm):
    run(f'qvm-shutdown --wait --timeout 180 {vm}', timeout=300)


def dispvms():
    rc, out = run('qvm-ls --raw-data --fields NAME,CLASS,STATE,TEMPLATE', show=False)
    return [l.split('|') for l in out.splitlines() if '|DispVM|' in l]

def xml_report(path='/var/lib/qubes/qubes.xml'):
    from lxml import etree
    root = etree.parse(path).getroot()
    klass = {d.findtext("properties/property[@name='name']"): d.get('class') for d in root.iter('domain')}
    found = []
    for d in root.iter('domain'):
        at = d.find("properties/property[@name='active_template']")
        if at is not None:
            name = d.findtext("properties/property[@name='name']")
            line = f'XML {path}: {d.get("class")} {name} has <property name="active_template">{at.text}</property> ({at.text} is a {klass.get(at.text)})'
            print(line, flush=True)
            found.append((name, d.get('class'), at.text, klass.get(at.text)))
    if not found:
        print(f'XML {path}: no qube has an explicit active_template property', flush=True)
    return found

def qubesd_restart_check(label):
    t = time.time()
    run('systemctl restart qubesd; sleep 30; systemctl is-active qubesd; systemctl show -p NRestarts -p Result -p ActiveState qubesd', timeout=150)
    run(f"journalctl -u qubesd --since @{int(t)} --no-pager -o short-iso | grep -E 'QubesPropertyValueError|template for disposable|Failed with result|Start request repeated|Started qubesd|start-limit' | tail -12")
    rc, out = run('systemctl is-active qubesd', show=False)
    ok = out.strip() == 'active'
    print(f'QUBESD_AFTER_RESTART {label}: {"active" if ok else "NOT active: " + out.strip()}', flush=True)
    return ok

def recover_xml(path='/var/lib/qubes/qubes.xml'):
    import shutil
    from lxml import etree
    shutil.copy2(path, f'/root/u63/qubes.xml.before-recovery-{int(time.time())}')
    tree = etree.parse(path)
    root = tree.getroot()
    klass = {d.findtext("properties/property[@name='name']"): d.get('class') for d in root.iter('domain')}
    removed = []
    for d in root.iter('domain'):
        if d.get('class') != 'DispVM':
            continue
        at = d.find("properties/property[@name='active_template']")
        if at is not None and klass.get(at.text) == 'TemplateVM':
            removed.append(d.findtext("properties/property[@name='name']"))
            at.getparent().remove(at)
    tree.write(path, encoding='utf-8', xml_declaration=True, pretty_print=True)
    log(f'recovery: removed the invalid active_template property from {removed}')
    run('systemctl reset-failed qubesd; systemctl start qubesd; sleep 5; systemctl is-active qubesd', timeout=120)
    for name in removed:
        run(f'qvm-remove -f {name}', timeout=300)
    return removed
