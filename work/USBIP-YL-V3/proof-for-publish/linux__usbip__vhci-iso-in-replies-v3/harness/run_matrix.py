#!/usr/bin/env python3
"""Boot one throwaway KASAN guest per (kernel variant, test), attach the fake
USB/IP device through vhci_hcd, and collect the serial log. Writes
logs/runs/<tag>__<test>/{serial.log,server.jsonl,result.json} and
logs/results.json. Usage: run_matrix.py TAG[,TAG..] TEST[,TEST..] [JOBS]"""
import concurrent.futures as cf
import json
import os
import re
import socket
import subprocess
import sys
import time

W = '/srv/lanes/USBIP-YL-V3/w'
RUNS = f'{W}/logs/runs'
TESTS = {
    'uvc-normal':  dict(dev='uvc', scen='normal'),
    'uvc-ctl-f0':  dict(dev='uvc', scen='ctl-f0', at=4),
    'uvc-ctl-f1':  dict(dev='uvc', scen='ctl-f1', at=4),
    'uvc-bad-f0':  dict(dev='uvc', scen='bad-f0', at=4, reattach=True),
    'uvc-bad-f1':  dict(dev='uvc', scen='bad-f1', at=4, reattach=True),
    'sg-ok':       dict(dev='sg', scen='sg-ok', at=1),
    'sg-bad':      dict(dev='sg', scen='sg-bad', at=1),
    'uac-normal':  dict(dev='uac', scen='normal'),
    'uac-ctl-end': dict(dev='uac', scen='ctl-end', at=6),
    'uac-bad-end': dict(dev='uac', scen='bad-end', at=6),
    'uvc-np-less': dict(dev='uvc', scen='np-less', at=4, reattach=True),
}


def free_port():
    with socket.socket() as s:
        s.bind(('127.0.0.1', 0))
        return s.getsockname()[1]


def section(text, name):
    m = re.search(rf'=== {name}_BEGIN ===\n(.*?)=== {name}_END ===', text, re.S)
    return m.group(1) if m else ''


def status_counts(mon):
    counts = {}
    for m in re.finditer(r' C Z[io]:\S+ (-?\d+):', mon):
        counts[m.group(1)] = counts.get(m.group(1), 0) + 1
    return counts


def desc_counts(mon):
    counts = {}
    for m in re.finditer(r' ([SC]) Z[io]:\S+ (-?\d+):\d+:-?\d+(?::(\d+))? (\d+) ', mon):
        key = ':'.join(g or '' for g in m.groups())
        counts[key] = counts.get(key, 0) + 1
    return counts


def decode_offsets(kp):
    """Offsets of each uvc_video_decode_start() data pointer from its URB buffer."""
    offs, buf = {}, None
    for line in kp.splitlines():
        m = re.search(r'uvcdi: .*urbbuf=0x([0-9a-f]+)', line)
        if m:
            buf = int(m.group(1), 16)
            continue
        m = re.search(r'uvcds: .*data=0x([0-9a-f]+) len=(-?\d+)', line)
        if m and buf is not None:
            off = int(m.group(1), 16) - buf
            key = f'{off}/len{m.group(2)}' if off not in (0, 512) else str(off)
            offs[key] = offs.get(key, 0) + 1
    return offs


def parse(serial):
    dm = section(serial, 'DMESG')
    mon = section(serial, 'USBMON_ISO')
    res = {
        'guest_start': re.findall(r'GUEST: START .*', serial)[:1],
        'guest_end': 'GUEST: END' in serial,
        'kasan': re.findall(r'BUG: KASAN: [^\n]*', dm),
        'ubsan': re.findall(r'UBSAN: [^\n]*', dm),
        'oops': re.findall(r'(?:Oops|general protection fault|BUG: unable to handle)[^\n]*', dm),
        'vhci_msgs': re.findall(r'[^\n]*(?:recv iso|pad_iso|recv xbuf|total length of iso|ISO packets returned)[^\n]*', dm),
        'uvc_status': re.findall(r'Non-zero status \(-?\d+\) in video completion handler', dm),
        'uvccap': re.findall(r'^UVCCAP_DONE[^\n]*', serial, re.M),
        'reattach': re.findall(r'^(?:REATTACH_UVCCAP_DONE[^\n]*|GUEST: REATTACH[^\n]*)', serial, re.M),
        'isosg': re.findall(r'ISOSG (?:round|submit|timeout)[^\n]*', dm),
        'uaccap': re.findall(r'^UACCAP(?:_DONE| read error| HW_PARAMS)[^\n]*', serial, re.M),
        'iso_err_completions': [l for l in mon.splitlines()
                                if re.search(r' C Z[io]:\S+ -(?!2:|104:|108:)\d+', l)][:20],
        'iso_status_counts': status_counts(mon),
        'iso_desc_counts': desc_counts(mon),
        'decode_offsets': decode_offsets(section(serial, 'KPROBE')),
        'vattach': re.findall(r'^VATTACH[^\n]*', serial, re.M),
        'md5': re.findall(r'^[0-9a-f]{32}  \S+usbip/\S+\.ko', serial, re.M),
    }
    return res


def run_one(tag, test, rep):
    spec = TESTS[test]
    rd = f'{RUNS}/{tag}__{test}__r{rep}'
    os.makedirs(rd, exist_ok=True)
    for f in ('serial.log', 'server.jsonl', 'server.out', 'qemu.err'):
        if os.path.exists(f'{rd}/{f}'):
            os.remove(f'{rd}/{f}')
    p1 = free_port()
    p2 = free_port() if spec.get('reattach') else 0
    cmd = ['python3', f'{W}/harness/fake_usbip.py', '--port', str(p1), '--device', spec['dev'],
           '--scenario', spec['scen'], '--at', str(spec.get('at', 4)), '--log', f'{rd}/server.jsonl',
           '--accept-timeout', str(150 * int(os.environ.get('TMUL', '1')))]
    if p2:
        cmd += ['--port2', str(p2)]
    srv = subprocess.Popen(cmd, stdout=open(f'{rd}/server.out', 'w'), stderr=subprocess.STDOUT)
    time.sleep(0.5)
    append = (f'console=ttyS0,115200n8 nokaslr kasan_multi_shot panic_on_warn=0 '
              f'test={test} port={p1} port2={p2} tmul={os.environ.get("TMUL", "1")}')
    accel = os.environ.get('ACCEL', 'kvm')
    q = subprocess.Popen(['qemu-system-x86_64', '-name', f'usbipyl-{tag}-{test}', '-machine', f'q35,accel={accel}',
                          '-cpu', 'host' if accel == 'kvm' else 'max', '-smp', '2', '-m', '2048', '-no-reboot', '-display', 'none',
                          '-kernel', f'{W}/k/base/bzImage', '-initrd', f'{W}/k/{tag}/initramfs.cpio.gz',
                          '-append', append, '-netdev', 'user,id=n0', '-device', 'virtio-net-pci,netdev=n0',
                          '-serial', f'file:{rd}/serial.log', '-monitor', 'none'],
                         stdout=subprocess.DEVNULL, stderr=open(f'{rd}/qemu.err', 'w'))
    t0 = time.time()
    timed_out = False
    try:
        q.wait(timeout=int(os.environ.get('QTIMEOUT', '240')))
    except subprocess.TimeoutExpired:
        q.kill()
        timed_out = True
    srv.terminate()
    try:
        srv.wait(timeout=10)
    except subprocess.TimeoutExpired:
        srv.kill()
    serial = open(f'{rd}/serial.log', errors='replace').read() if os.path.exists(f'{rd}/serial.log') else ''
    res = dict(tag=tag, test=test, rep=rep, seconds=round(time.time() - t0, 1), timed_out=timed_out, **parse(serial))
    json.dump(res, open(f'{rd}/result.json', 'w'), indent=1)
    return res


def main():
    tags = sys.argv[1].split(',')
    tests = list(TESTS) if sys.argv[2] == 'all' else sys.argv[2].split(',')
    jobs = int(sys.argv[3]) if len(sys.argv) > 3 else 4
    reps = int(sys.argv[4]) if len(sys.argv) > 4 else 1
    os.makedirs(RUNS, exist_ok=True)
    allres = {}
    path = f'{W}/logs/results.json'
    if os.path.exists(path):
        allres = json.load(open(path))
    with cf.ThreadPoolExecutor(jobs) as ex:
        futs = {ex.submit(run_one, t, x, k): (t, x, k) for k in range(1, reps + 1) for t in tags for x in tests}
        for f in cf.as_completed(futs):
            t, x, k = futs[f]
            try:
                r = f.result()
            except Exception as e:
                r = dict(tag=t, test=x, rep=k, error=repr(e))
            allres[f'{t}__{x}__r{k}'] = r
            print(f"{t:10s} {x:12s} r{k} kasan={len(r.get('kasan', []))} uvccap={r.get('uvccap')} isosg={[s[:60] for s in r.get('isosg', [])]} "
                  f"uaccap={r.get('uaccap')} vhci={len(r.get('vhci_msgs', []))} err_compl={len(r.get('iso_err_completions', []))} "
                  f"end={r.get('guest_end')} t={r.get('seconds')}", flush=True)
            json.dump(allres, open(path, 'w'), indent=1)


if __name__ == '__main__':
    main()
