#!/usr/bin/env python3
"""Run every scenario of detach_test for the unpatched and patched binaries of one
libvirt tree and check the outcome against the expectation:

  unpatched: every failing detach (remove-fail, early-fail) is followed by an
             ASan heap-use-after-free; every successful detach is clean
  patched:   every scenario is clean (no ASan, UBSan or LSan output, exit 0)

Usage: run_matrix.py LABEL LOGDIR OUTJSON
"""
import concurrent.futures
import json
import os
import re
import subprocess
import sys

label, logdir, outjson = sys.argv[1:4]
W = os.environ['W16_WORK']
H = W + '/harness/out'

KINDS = ['pci', 'usbctrl', 'usbdev']
MODES = ['remove-fail', 'early-fail', 'ok']
ACTIONS = ['xml', 'retry', 'free']

ENV = dict(os.environ)
ENV['ASAN_OPTIONS'] = 'detect_leaks=1:halt_on_error=1:abort_on_error=0:symbolize=1'
ENV['UBSAN_OPTIONS'] = 'halt_on_error=1:print_stacktrace=1'
ENV['LIBVIRT_LOG_OUTPUTS'] = '4:stderr'


def classify(text, rc):
    if 'ERROR: AddressSanitizer: heap-use-after-free' in text:
        return 'asan-heap-use-after-free'
    if 'ERROR: AddressSanitizer: attempting double-free' in text:
        return 'asan-double-free'
    if 'ERROR: AddressSanitizer' in text:
        return 'asan-other'
    if 'runtime error:' in text:
        return 'ubsan'
    if 'ERROR: LeakSanitizer' in text:
        return 'lsan-leak'
    if 'RESULT FAIL' in text:
        return 'test-fail'
    if 'unexpected call to' in text:
        return 'unexpected-libxl-call'
    if 'RESULT PASS' in text and rc == 0:
        return 'clean-pass'
    return 'other(rc=%d)' % rc


def freed_by(text):
    m = re.search(r'freed by thread T0 here:\n((?:\s+#\d+ .*\n)+)', text)
    if not m:
        return []
    return [re.search(r' in (\S+)', l).group(1) for l in m.group(1).splitlines() if ' in ' in l][:6]


def first_frames(text):
    m = re.search(r'READ of size \d+ at \S+ thread T0\n((?:\s+#\d+ .*\n)+)', text)
    if not m:
        m = re.search(r'ERROR: AddressSanitizer: \S+.*\n(?:.*\n)*?((?:\s+#\d+ .*\n)+)', text)
    if not m:
        return []
    return [re.search(r' in (\S+)', l).group(1) for l in m.group(1).splitlines() if ' in ' in l][:4]


def run_case(variant, kind, mode, action):
    exe = '%s/%s-%s/detach_test' % (H, label, variant)
    log = '%s/%s-%s-%s-%s-%s.log' % (logdir, label, variant, kind, mode, action)
    p = subprocess.run([exe, kind, mode, action], env=ENV, capture_output=True, text=True, timeout=600)
    text = p.stdout + p.stderr
    open(log, 'w').write(text)
    cls = classify(text, p.returncode)
    failing = mode != 'ok'
    if variant == 'before':
        expected = failing
        ok = (cls.startswith('asan-heap-use-after-free') or cls == 'asan-double-free') if failing else cls == 'clean-pass'
    elif variant == 'mutant':
        # the fix without the success-path frees: failing detaches stay clean, successful ones leak
        expected = not failing
        ok = cls == 'lsan-leak' if not failing else cls == 'clean-pass'
    else:
        ok = cls == 'clean-pass'
        expected = False
    return {
        'label': label, 'variant': variant, 'kind': kind, 'mode': mode, 'action': action,
        'exit': p.returncode, 'result': cls, 'as_expected': ok,
        'asan_use_frames': first_frames(text) if cls.startswith('asan') else [],
        'freed_by_frames': freed_by(text) if cls.startswith('asan') else [],
        'log': log,
    }


os.makedirs(logdir, exist_ok=True)
VARIANTS = ('before', 'after', 'mutant') if os.path.exists('%s/%s-mutant/detach_test' % (H, label)) else ('before', 'after')
jobs = [(v, k, m, a) for v in VARIANTS for k in KINDS for m in MODES for a in ACTIONS]
with concurrent.futures.ThreadPoolExecutor(max_workers=6) as ex:
    results = list(ex.map(lambda j: run_case(*j), jobs))

json.dump(results, open(outjson, 'w'), indent=1)

bad = [r for r in results if not r['as_expected']]
for v in VARIANTS:
    rs = [r for r in results if r['variant'] == v]
    by = {}
    for r in rs:
        by[r['result']] = by.get(r['result'], 0) + 1
    print('%s %-6s: %d runs, as expected %d, results %s' % (label, v, len(rs), sum(r['as_expected'] for r in rs), by))
for r in bad:
    print('UNEXPECTED', r['variant'], r['kind'], r['mode'], r['action'], r['result'], r['log'])
sys.exit(1 if bad else 0)
