import hashlib
import json
import subprocess
import sys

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


def test_a_comment_keeps_the_table_of_the_item_that_owns_the_body(lab, monkeypatch):
    files, gate_calls, add = lab
    add('BODY', 'f', 'o/r#1')
    add('ASK', 'f', 'o/r#1')
    body = dict(item(files, 'BODY'), kind='pr-body-edit', models={'code': 'Claude Fable 5.1', 'review': 'GPT 6.3 Astra'})
    files[f'{ms.Q}/items/BODY.json'] = json.dumps(body)
    files[f'{ms.Q}/items/ASK.json'] = json.dumps(dict(item(files, 'ASK'), kind='comment', models={'text': 'Claude Opus 5.5'}))
    inner = ms.ssh

    def ssh(host, cmd, inp=None, timeout=300):
        if inp == ms.MAIN_MODELS:
            return subprocess.CompletedProcess(cmd, 0, json.dumps(body['models']), '')
        return inner(host, cmd, inp, timeout)
    monkeypatch.setattr(ms, 'ssh', ssh)
    ms.main(['models_step.py', 'ASK'])
    readme = files[f'{ms.TRACKER}/proofs/f/README.md']
    assert 'Claude Fable 5.1' in readme and 'GPT 6.3 Astra' in readme and 'Claude Opus 5.5' not in readme
    ms.main(['models_step.py', 'ASK'])
    assert item(files, 'ASK')['notes'].count('Pipeline (models_step.py)') == 1
    assert item(files, 'ASK')['models_listed']


def test_ready_items_skips_a_listed_item_until_its_record_or_its_folder_changes(tmp_path):
    q = tmp_path / 'JUDGE-QUEUE'
    for d in ('items', 'verdicts', 'prejudge', 'held', 'done', 'claimed'):
        (q / d).mkdir(parents=True)
    (tmp_path / 'L1').mkdir()
    (tmp_path / 'L1' / 'STATUS').write_text('done\n')
    models = {'code': 'Claude Opus 5.5'}

    def stamp(record, head=''):
        return hashlib.sha256((json.dumps(record, sort_keys=True) + head).encode()).hexdigest()
    base = {'lane': 'L1', 'proof': LINK.format(sha='3' * 40, folder='f'), 'models': models}
    # No tracker checkout here, so the folder's newest commit reads as empty: SAME matches it, MOVED was listed at
    # another commit (a sibling item republished the folder since) and NEW was never listed.
    for i, extra in {'NEW': {}, 'SAME': {'models_listed': stamp(models)}, 'MOVED': {'models_listed': stamp(models, 'abc')}}.items():
        (q / 'items' / f'RESUBMIT-V3-{i}.json').write_text(json.dumps({**base, **extra}))
    script = ms.READY_ITEMS.replace('/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE', str(q)).replace(
        '/srv/qubes-lab/runs/completion-20261212', str(tmp_path)).replace('/srv/qubes-lab/tracker', str(tmp_path / 'no-tracker'))
    out = subprocess.run([sys.executable, '-'], input=script, capture_output=True, text=True, check=True)
    assert sorted(json.loads(out.stdout)) == ['RESUBMIT-V3-MOVED', 'RESUBMIT-V3-NEW']


def test_main_models_picks_the_open_body_item_of_the_same_target_and_folder(tmp_path):
    (tmp_path / 'items').mkdir()
    (tmp_path / 'done').mkdir()
    link = LINK.format(sha='2' * 40, folder='f')
    rows = {'OLD': ('pr-revision', 'o/r#1', {'code': 'old'}), 'NEW': ('pr-body-edit', 'o/r#1', {'code': 'new'}),
            'ASK': ('comment', 'o/r#1', {'text': 'ask'}), 'OTHER': ('pr-body-edit', 'o/r#2', {'code': 'other'})}
    for i, (kind, target, models) in rows.items():
        (tmp_path / 'items' / f'{i}.json').write_text(json.dumps({'kind': kind, 'target': target, 'proof': link, 'models': models}))
    (tmp_path / 'done' / 'OLD.md').write_text('posted\n')
    script = ms.MAIN_MODELS.replace('/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE', str(tmp_path))
    out = subprocess.run([sys.executable, '-', 'o/r#1', 'f'], input=script, capture_output=True, text=True, check=True)
    assert json.loads(out.stdout) == {'code': 'new'}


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
