#!/usr/bin/python3
"""mkadd.py NAME REPO NUMBER TRACKER_SHA [REPLACE_JSON] -> writes add-NAME.json for add_traces.py"""
import json, subprocess, sys
name, repo, num, sha = sys.argv[1:5]
repl = json.loads(sys.argv[5]) if len(sys.argv) > 5 else {}
AWS = ['ssh', '-o', 'BatchMode=yes', '-o', 'ControlMaster=no', '-o', 'ControlPath=none', 'aws']
def show(path):
    return subprocess.run(AWS + [f'git -C /srv/qubes-lab/tracker show {sha}:{path}'], capture_output=True, text=True, check=True).stdout
base = f'proofs/{name}'
blocks = json.loads(show(f'{base}/traces/blocks.json'))
tested = show(f'{base}/tested-paragraph.md').strip()
url = f'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{sha}/{base}/README.md'
tested = tested.replace('<PROOF_URL>', url)
spec = {
    "target": {"repo": repo, "number": int(num)},
    "tracker_sha": sha,
    "intro": "Full traces of the end-to-end runs (verbatim; lab host names removed):",
    "insert_text": tested,
    "insert_marker": tested[:60],
    "replace": repl,
    "blocks": [{"summary": b["summary"], "path": f'{base}/{b["file"]}'} for b in blocks],
}
out = f'/tmp/opencode/completion-20261212/L1/add-{name}.json'
json.dump(spec, open(out, 'w'), indent=1)
print(out)
