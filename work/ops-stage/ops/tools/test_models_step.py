import json
import subprocess

import pytest

import models_step as ms

LINK = 'https://github.com/faycalbaklouti/qubes-os-security-lab/blob/{sha}/proofs/{folder}/README.md'


@pytest.fixture
def lab(monkeypatch):
    files, pushed, gate_calls = {}, {}, []

    def ssh(host, cmd, inp=None, timeout=300):
        out, code = '', 0
        if cmd.startswith('cat > '):
            files[cmd[6:]] = inp
        elif cmd.startswith('cat '):
            out = files.get(cmd[4:], '')
            code = 0 if cmd[4:] in files else 1
        elif cmd == ms.UNDO:
            for path in [p for p in files if p.startswith(ms.TRACKER)]:
                files[path] = pushed[path]
        elif 'git log -1' in cmd:
            out = f'{len(gate_calls):040x}'
        return subprocess.CompletedProcess(cmd, code, out, '')

    def gate(args, **kwargs):
        gate_calls.append(args[2])
        changed = [p for p in files if p.startswith(ms.TRACKER) and files[p] != pushed.get(p)]
        if any('SECRET' in files[p] for p in changed):
            return subprocess.CompletedProcess(args, 1, 'refused: secret scan', '')
        pushed.update({p: files[p] for p in changed})
        return subprocess.CompletedProcess(args, 0, 'PUSHED_COMMIT abc', '')

    monkeypatch.setattr(ms, 'ssh', ssh)
    monkeypatch.setattr(ms.subprocess, 'run', gate)
    monkeypatch.setattr(ms, 'LOCK', '/dev/null')

    def add(item_id, folder, target, readme='# proof\n'):
        path = f'{ms.TRACKER}/proofs/{folder}/README.md'
        files.setdefault(path, readme)
        pushed.setdefault(path, readme)
        body = f'{ms.Q}/{item_id}.body.md'
        files[body] = f'See {LINK.format(sha="1" * 40, folder=folder)}\n'
        files[f'{ms.Q}/items/{item_id}.json'] = json.dumps({
            'target': target, 'proof': LINK.format(sha='1' * 40, folder=folder), 'body_file': body,
            'models': {'finding': 'unknown', 'text': 'Claude Opus 5.5'}})
    return files, gate_calls, add


def item(files, item_id):
    return json.loads(files[f'{ms.Q}/items/{item_id}.json'])


def test_one_push_lists_every_item_and_each_points_at_it(lab, capsys):
    files, gate_calls, add = lab
    add('A', 'shared', 'o/r#1')
    add('B', 'shared', 'o/r#2')
    files[f'{ms.Q}/items/C.json'] = json.dumps({'target': 'o/r#3', 'proof': '/srv/local/folder', 'models': {}})
    ms.main(['models_step.py', 'A', 'B', 'C'])
    readme = files[f'{ms.TRACKER}/proofs/shared/README.md']
    assert len(gate_calls) == 1
    assert 'Models used for each step of o/r#1' in readme and 'Models used for each step of o/r#2' in readme
    sha = f'{1:040x}'
    assert item(files, 'A')['proof'] == item(files, 'B')['proof'] == LINK.format(sha=sha, folder='shared')
    assert sha in files[item(files, 'A')['body_file']]
    assert 'MODELS-SKIP C' in capsys.readouterr().out


def test_a_lane_change_made_while_the_step_runs_survives(lab, monkeypatch):
    files, gate_calls, add = lab
    add('A', 'f', 'o/r#1')
    real_gate = ms.subprocess.run

    def gate_and_lane_edit(args, **kwargs):
        # The lane rewrites its item while the push runs; the step must keep that change.
        it = item(files, 'A')
        it['notes'] = 'lane: fixed the README'
        it['title'] = 'new title [bug:low]'
        files[f'{ms.Q}/items/A.json'] = json.dumps(it)
        return real_gate(args, **kwargs)
    monkeypatch.setattr(ms.subprocess, 'run', gate_and_lane_edit)
    ms.main(['models_step.py', 'A'])
    after = item(files, 'A')
    assert after['title'] == 'new title [bug:low]' and after['notes'].startswith('lane: fixed the README')
    assert 'models_step.py' in after['notes'] and after['proof'] == LINK.format(sha=f'{1:040x}', folder='f')


def test_ready_items_include_holds_judged_before_their_table(tmp_path):
    q, runs = tmp_path / 'JUDGE-QUEUE', tmp_path
    for d in ('items', 'verdicts', 'held', 'done', 'prejudge', 'claimed'):
        (q / d).mkdir(parents=True)
    (runs / 'L').mkdir()
    (runs / 'L' / 'STATUS').write_text('done\n')
    proof = LINK.format(sha='1' * 40, folder='f')
    cases = {'fresh': (None, ''), 'judging': ('claim', ''), 'held-early': ('hold', ''), 'held-listed': ('hold', 'models_step.py'),
             'posted': ('post', ''), 'orchestrator-hold': ('held', '')}
    for name, (state, notes) in cases.items():
        i = f'RESUBMIT-V3-{name}'
        (q / 'items' / f'{i}.json').write_text(json.dumps({'lane': 'L', 'models': {'text': 'x'}, 'proof': proof, 'notes': notes}))
        if state in ('hold', 'post'):
            (q / 'verdicts' / f'{i}.json').write_text(json.dumps({'decision': state}))
            (q / 'prejudge' / i).mkdir()
        elif state == 'claim':
            (q / 'prejudge' / i).mkdir()
        elif state == 'held':
            (q / 'held' / f'{i}.md').write_text('')
    script = ms.READY_ITEMS.replace('/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE', str(q)).replace('/srv/qubes-lab/runs/completion-20261212', str(runs))
    out = subprocess.run(['python3', '-'], input=script, capture_output=True, text=True, check=True)
    assert sorted(json.loads(out.stdout)) == ['RESUBMIT-V3-fresh', 'RESUBMIT-V3-held-early']


def test_a_page_the_gate_refuses_holds_back_only_its_own_item(lab, capsys):
    files, gate_calls, add = lab
    add('A', 'good', 'o/r#1')
    add('B', 'bad', 'o/r#2', readme='# proof\nSECRET\n')
    ms.main(['models_step.py', 'A', 'B'])
    out = capsys.readouterr().out
    assert 'MODELS-BATCH-FAIL 2 items' in out and 'MODELS-LISTED A good' in out and 'MODELS-FAIL B' in out
    assert 'Models used' in files[f'{ms.TRACKER}/proofs/good/README.md']
    assert 'Models used' not in files[f'{ms.TRACKER}/proofs/bad/README.md']
    assert item(files, 'B')['proof'] == LINK.format(sha='1' * 40, folder='bad')
