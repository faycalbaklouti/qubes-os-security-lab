#!/usr/bin/python3
# dom0 driver for EXP-INPUT-DIV-WM-20261218-ver. Run as root under
# /root/e2e/LOCK and /root/e2e/LOCK.display. Creates two throwaway qubes,
# measures which window xfwm4 focuses when an untrusted qube maps a window,
# then removes the qubes and restores the xfwm4 settings.
import json
import os
import re
import subprocess
import sys
import time

ATT, VAULT = 'e2e-wmver-att', 'e2e-wmver-vault'
TEMPLATE = 'fedora-44-xfce'
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, 'results.json')
UENV = ['sudo', '-u', 'user', 'env', 'DISPLAY=:0',
        'XAUTHORITY=/run/lightdm/user/xauthority',
        'DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus']
R = {'meta': {}, 'tests': {}}
T0 = time.time()


def log(*a):
    print('%7.2f' % (time.time() - T0), *a, flush=True)


def sh(cmd, check=True, **kw):
    p = subprocess.run(cmd, shell=isinstance(cmd, str), capture_output=True,
                       text=True, **kw)
    if check and p.returncode:
        raise RuntimeError('%r rc=%d %s' % (cmd, p.returncode, p.stderr))
    return p.stdout.strip()


def x(*args, check=True):
    return sh(UENV + ['timeout', '10'] + list(args), check=check)


def xfconf(prop, value=None):
    if value is None:
        return x('xfconf-query', '-c', 'xfwm4', '-p', '/general/' + prop)
    x('xfconf-query', '-c', 'xfwm4', '-p', '/general/' + prop, '-s', value)
    time.sleep(0.5)


def find(title_re, timeout=10.0):
    end = time.time() + timeout
    while time.time() < end:
        out = x('xdotool', 'search', '--onlyvisible', '--name', title_re,
                check=False)
        if out:
            return int(out.split()[0])
        time.sleep(0.1)
    return None


def wname(wid):
    return x('xdotool', 'getwindowname', str(wid), check=False)


def active():
    wid = x('xdotool', 'getactivewindow', check=False)
    foc = x('xdotool', 'getwindowfocus', '-f', check=False)
    return {'active': wid and hex(int(wid)), 'active_name': wid and wname(wid),
            'focus': foc and hex(int(foc)), 'focus_name': foc and wname(foc)}


def click(wid, keys=None):
    geo = x('xdotool', 'getwindowgeometry', '--shell', str(wid))
    g = dict(l.split('=') for l in geo.splitlines())
    cx = int(g['X']) + int(g['WIDTH']) // 2
    cy = int(g['Y']) + int(g['HEIGHT']) // 2
    x('xdotool', 'mousemove', str(cx), str(cy), 'click', '1')
    time.sleep(0.3)
    if keys:
        x('xdotool', 'type', '--delay', '50', keys)
        time.sleep(0.2)


def place(wid, px, py):
    x('xdotool', 'windowmove', str(wid), str(px), str(py))
    time.sleep(0.3)


def qrun(vm, cmd):
    return subprocess.Popen(['qvm-run', '-q', '-u', 'user', vm, cmd],
                            stdout=subprocess.DEVNULL,
                            stderr=subprocess.DEVNULL)


def probe(vm, title, delay, life):
    qrun(vm, 'python3 /tmp/probe.py %s %s %s' % (title, delay, life))


def guest_log(vm, title):
    return sh(['qvm-run', '-q', '-u', 'user', '--pass-io', vm,
               'cat /tmp/probe-%s.log 2>/dev/null' % title], check=False)


def wait_gone(title_re, timeout=10.0):
    end = time.time() + timeout
    while time.time() < end and find(title_re, 0.1):
        time.sleep(0.2)


def attack_trial(name, target_wid, pre_click_wid=None, type_after=False):
    """One trial: optional click on an attacker window, click+type in the
    target, then the attacker qube maps a new window; record the focus."""
    x('xfce4-screensaver-command', '--deactivate', check=False)
    if pre_click_wid:
        click(pre_click_wid)
    click(target_wid, 'a')
    before = active()
    probe(ATT, name, 1.0, 3.0)
    wid = find('%s$' % name, 15)
    time.sleep(0.8)
    after = active()
    stolen = bool(wid) and after['active'] == hex(wid)
    rec = {'target': hex(target_wid), 'before': before, 'after': after,
           'att_wid': wid and hex(wid), 'stolen': stolen}
    if type_after:
        x('xdotool', 'type', '--delay', '50', 'q')
        time.sleep(0.5)
    wait_gone('%s$' % name, 10)
    rec['guest_log'] = guest_log(ATT, name)
    rec['keys_reached_att'] = 'KEY' in rec['guest_log']
    log(name, 'stolen' if stolen else 'blocked', after['active_name'])
    return rec


def series(label, n, target_wid, **kw):
    trials = [attack_trial('%s%d' % (label, i), target_wid, **kw)
              for i in range(1, n + 1)]
    R['tests'][label] = {'trials': trials,
                         'stolen': sum(t['stolen'] for t in trials), 'n': n}
    log('==', label, '%d/%d stolen' % (R['tests'][label]['stolen'], n))


def setup_qube(vm, label):
    sh(['qvm-create', '--class', 'AppVM', '--template', TEMPLATE,
        '--label', label, vm])
    sh(['qvm-prefs', vm, 'netvm', ''])
    sh(['qvm-start', vm])
    with open(os.path.join(HERE, 'probe.py')) as f:
        subprocess.run(['qvm-run', '-q', '-u', 'user', '--pass-io', vm,
                        'cat > /tmp/probe.py'], stdin=f, check=True)
    sh(['qvm-run', '-q', '-u', 'user', '--pass-io', vm,
        "python3 -c 'import gi; gi.require_version(\"Gtk\",\"3.0\")'"])


def main():
    R['meta'] = {
        'boot_id': open('/proc/sys/kernel/random/boot_id').read().strip(),
        'hostname': sh('hostname'),
        'ksm_run': open('/sys/kernel/mm/ksm/run').read().strip(),
        'rpm': sh('rpm -q qubes-gui-daemon xfwm4 xfce4-settings-qubes').split(),
        'xfwm4_before': {p: xfconf(p) for p in
                         ('prevent_focus_stealing', 'focus_new')},
        'screensaver_before': x('xfce4-screensaver-command', '-q',
                                check=False),
        'start_utc': time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()),
    }
    log(json.dumps(R['meta']))
    term = subprocess.Popen(UENV + ['xfce4-terminal', '--disable-server',
                                    '--title=VERDOM0TERM',
                                    '--geometry=50x8+0+40'])
    try:
        x('xfce4-screensaver-command', '--deactivate', check=False)
        dterm = find('^VERDOM0TERM$', 15)
        place(dterm, 0, 40)
        setup_qube(ATT, 'red')
        setup_qube(VAULT, 'black')

        xfconf('prevent_focus_stealing', 'false')
        series('STOCK-fresh-vs-dom0term-', 2, dterm)

        xfconf('prevent_focus_stealing', 'true')
        series('FSP-fresh-vs-dom0term-', 5, dterm)

        probe(ATT, 'ATTP', 0, 900)
        attp = find('ATTP$', 15)
        place(attp, 0, 470)
        click(attp)
        series('FSP-interacted-vs-dom0term-', 5, dterm)

        probe(VAULT, 'V1', 0, 900)
        v1 = find('V1$', 15)
        place(v1, 560, 40)
        probe(VAULT, 'V2', 0, 900)
        v2 = find('V2$', 15)
        place(v2, 560, 400)
        click(v1, 'a')
        click(v2, 'a')
        series('FSP-twowin-target-v2-', 5, v2, pre_click_wid=attp)
        series('FSP-twowin-target-v1-', 5, v1, pre_click_wid=attp)
        series('FSP-twowin-target-dom0term-', 3, dterm, pre_click_wid=attp)

        sh(['qvm-run', '-q', '-u', 'user', VAULT,
            "pkill -f 'probe.py V2'"], check=False)
        wait_gone('V2$', 10)
        click(v1, 'a')
        series('FSP-afterclose-target-v1-', 5, v1, pre_click_wid=attp)
        series('FSP-afterclose-keys-', 1, v1, pre_click_wid=attp,
               type_after=True)
    finally:
        before = R['meta']['xfwm4_before']
        for p, v in before.items():
            xfconf(p, v)
        R['meta']['xfwm4_after'] = {p: xfconf(p) for p in before}
        term.terminate()
        for vm in (ATT, VAULT):
            sh(['qvm-kill', vm], check=False)
        time.sleep(3)
        for vm in (ATT, VAULT):
            sh(['qvm-remove', '-f', vm], check=False)
        R['meta']['qubes_left'] = sh("qvm-ls --raw-list | grep -c e2e-wmver "
                                     "|| true", check=False)
        if 'is active' in R['meta']['screensaver_before']:
            x('xfce4-screensaver-command', '--activate', check=False)
        R['meta']['rpm_V'] = sh('rpm -V qubes-gui-daemon xfwm4 '
                                'xfce4-settings-qubes; echo rc=$?',
                                check=False)
        R['meta']['end_utc'] = time.strftime('%Y-%m-%dT%H:%M:%SZ',
                                             time.gmtime())
        with open(OUT, 'w') as f:
            json.dump(R, f, indent=1)
        log('wrote', OUT, json.dumps(R['meta']))


if __name__ == '__main__':
    sys.exit(main())
