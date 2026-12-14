#!/usr/bin/env python3
"""Summarize logs/runs/*/result.json into logs/summary.md and logs/summary.json."""
import collections
import glob
import json
import os
import re

W = os.environ.get('W', '/srv/lanes/USBIP-YL-V3/w')
TAGS = ['base', 'yl-v3']
TESTS = ['uvc-normal', 'uvc-ctl-f0', 'uvc-ctl-f1', 'uvc-bad-f0', 'uvc-bad-f1',
         'sg-ok', 'sg-bad', 'uac-normal', 'uac-ctl-end', 'uac-bad-end', 'uvc-np-less']
runs = collections.defaultdict(list)
for p in sorted(glob.glob(f'{W}/logs/runs/*/result.json')):
    r = json.load(open(p))
    runs[(r['tag'], r['test'])].append(r)


def cell(rs, test):
    out = []
    for r in sorted(rs, key=lambda x: x['rep']):
        bits = []
        k = len(r.get('kasan', []))
        sites = sorted({re.sub(r'\+0x[0-9a-f]+/0x[0-9a-f]+', '', s.split(' in ', 1)[-1]) for s in r.get('kasan', [])})
        bits.append(f"KASAN {k}" + (f" ({', '.join(sites)})" if k else ''))
        st = {s: n for s, n in r.get('iso_status_counts', {}).items() if s not in ('0', '-2', '-104', '-108')}
        if st:
            bits.append('URB ' + ','.join(f'{s}x{n}' for s, n in st.items()))
        if test.startswith('uvc'):
            m = re.search(r'got=(\d+) good=(\d+) bad=(\d+)', ' '.join(r.get('uvccap', [])))
            if m:
                bits.append(f'frames {m.group(2)}/{m.group(1)} ok')
            offs = [o for o in r.get('decode_offsets', {}) if o not in ('0', '512')]
            bits.append('decoder at +4097: ' + ('yes' if offs else 'no'))
            if r.get('reattach'):
                ra = ' '.join(r['reattach'])
                m2 = re.search(r'REATTACH_UVCCAP_DONE got=(\d+) good=(\d+)', ra)
                if m2:
                    bits.append(f'reattach {m2.group(2)}/{m2.group(1)} ok')
                elif 'SKIPPED' in ra:
                    bits.append('no reset')
        if test.startswith('sg'):
            m = re.search(r'status=(-?\d+) actual_length=(\d+).*sg0=([0-9a-f]{4})\S* sg1=([0-9a-f]{4})', ' '.join(r.get('isosg', [])))
            if m:
                bits.append(f'status {m.group(1)}, {m.group(2)} B, sg0 {m.group(3)}.., sg1 {m.group(4)}..')
        if test.startswith('uac'):
            m = re.search(r'bytes=(\d+) breaks=(\d+)', ' '.join(r.get('uaccap', [])))
            if m:
                bits.append(f'capture {m.group(1)} B, {m.group(2)} breaks')
            if any('read error' in u for u in r.get('uaccap', [])):
                bits.append('read EIO (device reset)')
        bad = [re.sub(r'^.* C Z', 'Z', e) for e in r.get('iso_err_completions', [])]
        if bad:
            bits.append('usbmon ' + bad[0][:60])
        vm = [re.sub(r'^\[\s*[\d.]+\]\s*', '', v) for v in r.get('vhci_msgs', [])]
        if vm:
            bits.append('vhci: ' + vm[0][:70])
        if r.get('timed_out') or not r.get('guest_end'):
            bits.append('INCOMPLETE')
        out.append(f"r{r['rep']}: " + '; '.join(bits))
    return '<br>'.join(out)


lines = ['| test | ' + ' | '.join(TAGS) + ' |', '|---|' + '---|' * len(TAGS)]
summary = {}
for t in TESTS:
    row = [t]
    for g in TAGS:
        rs = runs.get((g, t), [])
        row.append(cell(rs, t) if rs else 'not run')
        summary[f'{g}__{t}'] = rs
    lines.append('| ' + ' | '.join(row) + ' |')
open(f'{W}/logs/summary.md', 'w').write('\n'.join(lines) + '\n')
json.dump({k: [{x: r.get(x) for x in ('rep', 'kasan', 'iso_status_counts', 'decode_offsets', 'uvccap', 'reattach', 'isosg', 'uaccap', 'vhci_msgs', 'guest_start', 'md5', 'timed_out', 'guest_end')} for r in v] for k, v in summary.items()},
          open(f'{W}/logs/summary.json', 'w'), indent=1)
print('\n'.join(lines))
