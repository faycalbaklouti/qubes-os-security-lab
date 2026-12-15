import json, subprocess, sys
UPDATEVM = sys.argv[1]
cmd = ['qvm-template', '--updatevm', UPDATEVM, 'info', '--machine-readable-json', '--installed',
       '--available', '--upgrades', '--extras']
print('$', ' '.join(cmd), flush=True)
proc = subprocess.run(cmd, capture_output=True, check=False)
print('qvm-template exit', proc.returncode, flush=True)
for entry in json.loads(proc.stdout.decode('ASCII')).get('available', []):
    if not entry['name'].startswith('exp-u38-'):
        continue
    path = '/root/e2e/EXP-U38/live/entry-%s.json' % entry['name']
    with open(path, 'w') as f:
        json.dump(entry, f)
    print('entry', entry['name'], 'description chars', len(entry['description']), flush=True)
    child = subprocess.run(['python3', 'render_one_template.py', path], capture_output=True, text=True, timeout=120)
    out = [l for l in (child.stdout + child.stderr).splitlines() if not l.startswith(('QStandardPaths', 'This plugin does not support'))]
    print('  child exit', child.returncode, '(negative = killed by that signal)', '|', ' / '.join(out)[:300], flush=True)
