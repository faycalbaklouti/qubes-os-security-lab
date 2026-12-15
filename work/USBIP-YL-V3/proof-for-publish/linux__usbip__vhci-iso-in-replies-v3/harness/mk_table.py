#!/usr/bin/env python3
import json
import os
import re
import sys

W = os.environ.get('W', '/srv/lanes/USBIP-YL-V3/w')
res = json.load(open(f'{W}/logs/results.json'))
REPS = [int(x) for x in (sys.argv[1] if len(sys.argv) > 1 else '1,2,3').split(',')]
CASES = [
    ('uvc-bad-f0', 'UVC reply, frame 0 at offset 4097 (1024-byte buffer)'),
    ('uvc-bad-f1', 'UVC reply, frame 1 at offset 4097'),
    ('uac-bad-end', 'UAC1 capture reply, frame 0 at offset 100 of a 100-byte buffer, 4 bytes'),
    ('sg-ok', 'SG ISO IN, no padding (Yongjin\'s request)'),
    ('sg-bad', 'SG ISO IN reply at offset 4097'),
    ('uvc-np-less', 'UVC reply carrying 1 of the 2 submitted packets (new for v3)'),
    ('uvc-normal', 'UVC streaming, full and short packets, 40 frames'),
    ('uvc-ctl-f0', 'UVC 4-byte packet in frame 0 (control)'),
    ('uvc-ctl-f1', 'UVC 4-byte packet in frame 1 (control)'),
    ('uac-normal', 'UAC1 capture, normal'),
    ('uac-ctl-end', 'UAC1 4-byte packet at its submitted offset (control)'),
]


def runs(tag, test):
    return [res[f'{tag}__{test}__r{k}'] for k in REPS if f'{tag}__{test}__r{k}' in res]


def frames_of(line):
    m = re.search(r' C Z[io]:\S+ (-?\d+):\d+:\d+:\d+ (\d+) (.*?) (\d+) =', line)
    if not m:
        return None, None
    return int(m.group(1)), m.group(3).split()


def cell(tag, test):
    rs = runs(tag, test)
    n = len(rs)
    if not n:
        return 'not run'
    bad = [r for r in rs if r.get('timed_out') or not r.get('guest_end') or r.get('error')]
    kas = sum(1 for r in rs if r.get('kasan'))
    kas_sites = sorted({re.sub(r'\+0x[0-9a-f]+/0x[0-9a-f]+', '', s.split(' in ', 1)[-1]).replace(' [', ' [') for r in rs for s in r.get('kasan', [])})
    out = []
    eproto = 0
    zeroed = 0
    descs = set()
    for r in rs:
        errs = r.get('iso_err_completions', [])
        if errs:
            st, fr = frames_of(errs[0])
            if st == -71:
                eproto += 1
                descs.add(' '.join(fr))
                if fr and all(f.split(':')[0] == '-71' and f.split(':')[2] == '0' for f in fr):
                    zeroed += 1
    if test == 'uvc-np-less':
        dc = [r.get('iso_desc_counts', {}) for r in rs]
        one_c = sum(1 for d in dc if d.get('C:0:0:1'))
        one_s = sum(1 for d in dc if d.get('S:-115::1'))
        ecs = sorted({k.split(':')[2] for d in dc for k in d if k.startswith('C:-71:')})
        kept = sum(1 for r in rs if 'SKIPPED' in ' '.join(r.get('reattach', [])))
        ra = [re.search(r'REATTACH_UVCCAP_DONE got=(\d+) good=(\d+)', ' '.join(r.get('reattach', []))) for r in rs]
        ok_ra = sum(1 for m in ra if m and m.group(1) == m.group(2) and int(m.group(1)) >= 5)
        frames = [re.search(r'got=(\d+) good=(\d+)', ' '.join(r.get('uvccap', []))) for r in rs]
        if one_c:
            fr = sorted({f'{m.group(2)}/{m.group(1)}' for m in frames if m})
            out.append(f'status 0 with 1 packet {one_c}/{n}, URB resubmitted with 1 packet {one_s}/{n}, '
                       f'connection kept {kept}/{n}, frames intact ' + ', '.join(fr))
        if eproto:
            out.append(f'-EPROTO {eproto}/{n}, frames `{" | ".join(sorted(descs))}`, error_count {",".join(ecs)}, '
                       f'fresh attach 5/5 frames {ok_ra}/{n}')
    elif test.startswith('uvc'):
        dec = sum(1 for r in rs if any(o not in ('0', '512') for o in r.get('decode_offsets', {})))
        frames = [re.search(r'got=(\d+) good=(\d+)', ' '.join(r.get('uvccap', []))) for r in rs]
        if eproto:
            out.append(f'-EPROTO {eproto}/{n}, frames `{" | ".join(sorted(descs))}`')
        if dec:
            out.append(f'decoder at +4097 {dec}/{n}')
        elif test.startswith('uvc-bad'):
            out.append(f'decoder at +4097 0/{n}')
        pad = sum(1 for r in rs if any('pad_iso: bad dst' in v for v in r.get('vhci_msgs', [])))
        if pad:
            out.append(f'`pad_iso: bad dst` {pad}/{n}')
        ra = [re.search(r'REATTACH_UVCCAP_DONE got=(\d+) good=(\d+)', ' '.join(r.get('reattach', []))) for r in rs]
        ok_ra = sum(1 for m in ra if m and m.group(1) == m.group(2) and int(m.group(1)) >= 5)
        if test.startswith('uvc-bad') and eproto:
            out.append(f'fresh attach 5/5 frames {ok_ra}/{n}')
        if not test.startswith('uvc-bad'):
            fr = sorted({f'{m.group(2)}/{m.group(1)}' for m in frames if m})
            out.append('frames intact ' + ', '.join(fr))
    elif test.startswith('sg'):
        sts = [re.search(r'status=(-?\d+) actual_length=(\d+)', ' '.join(r.get('isosg', []))) for r in rs]
        combos = sorted({f'status {m.group(1)}, {m.group(2)} bytes' for m in sts if m})
        out.append('; '.join(combos) + f' {n}/{n}' if len(combos) == 1 else ' / '.join(combos))
    elif test.startswith('uac'):
        if eproto:
            out.append(f'-EPROTO {eproto}/{n}, frame `{" | ".join(sorted(descs))}`')
        caps = [re.search(r'bytes=(\d+) breaks=(\d+)', ' '.join(r.get('uaccap', []))) for r in rs]
        if not test.endswith('bad-end') or not eproto:
            brk = sorted({m.group(2) for m in caps if m})
            out.append('capture continuous' if brk == ['0'] else f'capture breaks per run {",".join(str(int(m.group(2))) for m in caps if m)}')
    tested = sum(1 for r in rs if any('vhci_urb_dequeue' not in k for k in r.get('kasan', [])))
    deq = sum(1 for r in rs if any('vhci_urb_dequeue' in k for k in r.get('kasan', [])))
    sites = sorted({x for x in kas_sites if 'vhci_urb_dequeue' not in x})
    out.append(f'KASAN {tested}/{n}' + (f' ({", ".join(s.split(" [")[0] for s in sites)})' if tested else ''))
    if deq:
        out.append(f'dequeue UAF {deq}/{n}')
    if bad:
        out.append(f'INCOMPLETE {len(bad)}/{n}')
    return '; '.join(out)


lines = ['| Case | Mainline `09a36f3815fa` | With v3 |', '|---|---|---|']
for test, label in CASES:
    lines.append(f'| {label} | {cell("base", test)} | {cell("yl-v3", test)} |')
print('\n'.join(lines))
