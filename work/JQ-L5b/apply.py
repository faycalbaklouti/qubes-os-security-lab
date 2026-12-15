#!/usr/bin/env python3
"""Run add_traces.py unchanged, mapping lab qube names in fetched trace text (spec "scrub").
usage: apply.py spec.json dump|post   (dump writes the exact body main() would PATCH to spec.json.body.md)"""
import json
import re
import sys
sys.path.insert(0, '/tmp/opencode/completion-20261212')
import add_traces

spec_path, mode = sys.argv[1], sys.argv[2]
spec = json.load(open(spec_path))
scrub = spec.get('scrub', {})
orig_tf = add_traces.tracker_file


def tf(sha, path):
    t = orig_tf(sha, path)
    for a in sorted(scrub, key=len, reverse=True):
        t = t.replace(a, scrub[a])
    if spec.get('strip_ansi'):
        t = re.sub(r'\x1b\[[0-9;]*[A-Za-z]', '', t)
    return t


add_traces.tracker_file = tf
if mode == 'dump':
    out = spec_path + '.body.md'

    def fake_set(t, body):
        open(out, 'w').write(body)
        print('dumped', out, len(body))
    add_traces.set_body = fake_set
elif mode != 'post':
    raise SystemExit('mode must be dump or post')
sys.argv = [sys.argv[0], spec_path, '--post']
add_traces.main()
