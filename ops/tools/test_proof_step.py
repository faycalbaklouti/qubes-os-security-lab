import json
import subprocess

import pytest

import proof_step as ps

RUNS = ps.R


@pytest.fixture
def lab(monkeypatch, tmp_path):
    files, pushes, held, rewrites, ready, checks = {}, [], {}, [], [], []
    rechecks, released, verdicts, missing = [], [], {}, {}

    def ssh(host, cmd, inp=None, timeout=300):
        out, code = '', 0
        if cmd == 'python3 -' and inp == ps.NORMALIZE:
            out = ''
        elif cmd == 'python3 -':
            out = json.dumps(rechecks if inp == ps.HELD_AUTHORSHIP else ready)
        elif 'held-archive' in cmd:
            released.append(cmd)
        elif cmd.startswith('cat > '):
            held[cmd[6:]] = inp
        elif cmd.startswith('cat '):
            out = files.get(cmd[4:], '')
        elif cmd.startswith('head -n 5 '):
            out = files.get(cmd[len('head -n 5 '):], '')
        elif cmd.startswith('python3 - ') and inp == ps.EVIDENCE_CHECK:
            out = json.dumps(missing.get(cmd.split(' ', 2)[2].strip("'"), []))
        elif cmd.startswith('python3 -c '):
            rewrites.append(json.loads(inp))
            out = '[]'
        elif cmd.startswith('python3 - ') and 'README.md' in cmd:
            checks.append(cmd)
            out = verdicts.get(cmd.split(' ')[2].strip("'"), 'OK')
        return subprocess.CompletedProcess(cmd, code, out, '')

    def run(args, **kwargs):
        if args[0] == 'bash':
            return subprocess.CompletedProcess(args, 0, 'aws2\n', '')
        names = [args[k + 1] for k, a in enumerate(args) if a == '--name']
        pushes.append(names)
        if any('bad' in n for n in names):
            return subprocess.CompletedProcess(args, 1, 'gate: refused\n', '')
        sha = f'{len(pushes):040x}'
        lines = [f'TRACKER_SHA={sha}'] + [f'README=https://github.com/o/r/blob/{sha}/proofs/{n}/README.md' for n in names]
        return subprocess.CompletedProcess(args, 0, '\n'.join(lines) + '\n', '')

    monkeypatch.setattr(ps, 'ssh', ssh)
    monkeypatch.setattr(ps.subprocess, 'run', run)
    monkeypatch.setattr(ps, 'PROOF_LOCK', str(tmp_path / 'lock'))

    def add(i, lane, name, author=None):
        folder = f'{RUNS}/{lane}/proof-for-publish/{name}'
        files[f'{ps.Q}/items/{i}.json'] = json.dumps({'target': f'o/r#{i}', 'lane': lane, 'proof': folder, 'body_file': f'{RUNS}/{lane}/{i}.md',
                                                       **({'proof_author_lane': author} if author else {})})
        files[f'{folder}/README.md'] = f'# Proof for {i}\n'

    def main(ids):
        ready[:] = ids
        ps.main()
    main.checks, main.rechecks, main.released, main.verdicts, main.missing = checks, rechecks, released, verdicts, missing
    return add, main, pushes, held, rewrites


def test_one_push_publishes_every_folder_and_shared_folders_once(lab):
    add, main, pushes, held, rewrites = lab
    add('A', 'L1', 'shared')
    add('B', 'L1', 'shared')
    add('C', 'L2', 'other')
    main(['A', 'B', 'C'])
    assert pushes == [['shared', 'other']]
    assert {r['item'].rsplit('/', 1)[1]: r['url'].split('/proofs/')[1] for r in rewrites} == {
        'A.json': 'shared/README.md', 'B.json': 'shared/README.md', 'C.json': 'other/README.md'}
    assert not held


def test_one_name_from_two_folders_waits_for_the_next_pass(lab, capsys):
    add, main, pushes, held, rewrites = lab
    add('A', 'L1', 'same')
    add('B', 'L2', 'same')
    main(['A', 'B'])
    assert pushes == [['same']] and [r['item'].rsplit('/', 1)[1] for r in rewrites] == ['A.json']
    assert 'PROOF-DEFERRED B' in capsys.readouterr().out


def test_the_authorship_check_gets_only_the_lane_name_quoted(lab):
    add, main, pushes, held, rewrites = lab
    add('A', 'L1', 'x', author='RESUBMIT-V3-vmm-xen (Claude Opus 5.5, 16 Dec): new runs; replaces proofs/y of 12 Dec')
    add('B', 'L1', 'y', author='lane RESUBMIT-CODE-w2 (no transcript on aws2)')
    main(['A', 'B'])
    assert [c.split(' ')[2] for c in main.checks] == ["'RESUBMIT-V3-vmm-xen'", "'RESUBMIT-CODE-w2'"]
    assert all(c.count("'") == 4 for c in main.checks)


def test_an_authorship_hold_is_released_once_the_lane_wrote_its_own_readme(lab, capsys):
    add, main, pushes, held, rewrites = lab
    add('A', 'L1', 'mine', author='L1')
    add('B', 'L2', 'lost', author='OLD-LANE')
    main.rechecks[:] = ['A', 'B']
    main.verdicts['OLD-LANE'] = 'FAIL no transcript of OLD-LANE on this host'
    main([])
    out = capsys.readouterr().out
    assert 'PROOF-UNHELD A' in out and 'PROOF-UNHELD B' not in out
    assert len(main.released) == 1 and 'held/A.md' in main.released[0]


def test_a_permalink_with_a_placeholder_points_back_at_its_local_folder(tmp_path):
    q, runs = tmp_path / 'JUDGE-QUEUE', tmp_path
    for d in ('items', 'held', 'done', 'claimed', 'prejudge'):
        (q / d).mkdir(parents=True)
    (runs / 'L' / 'proof-for-publish' / 'name-r4').mkdir(parents=True)
    (runs / 'L' / 'proof-for-publish' / 'name-r4' / 'README.md').write_text('# proof\n')
    url = 'https://github.com/o/lab/blob/{}/proofs/{}/README.md'
    items = {'PLACEHOLDER': url.format('TRACKER_SHA', 'name-r4'), 'PUBLISHED': url.format('a' * 40, 'name-r4'),
             'NO-FOLDER': url.format('TRACKER_SHA', 'missing'), 'CLAIMED': url.format('TRACKER_SHA', 'name-r4')}
    for i, proof in items.items():
        (q / 'items' / f'{i}.json').write_text(json.dumps({'lane': 'L', 'proof': proof}))
    (q / 'prejudge' / 'CLAIMED').mkdir()
    script = ps.NORMALIZE.replace(ps.Q, str(q)).replace(ps.R, str(runs))
    out = subprocess.run(['python3', '-'], input=script, capture_output=True, text=True, check=True)
    assert out.stdout.split() == ['PLACEHOLDER']
    assert json.loads((q / 'items' / 'PLACEHOLDER.json').read_text())['proof'] == str(runs / 'L' / 'proof-for-publish' / 'name-r4')
    for i in ('PUBLISHED', 'NO-FOLDER', 'CLAIMED'):
        assert json.loads((q / 'items' / f'{i}.json').read_text())['proof'] == items[i]


def test_a_refused_folder_holds_only_its_own_item(lab, capsys):
    add, main, pushes, held, rewrites = lab
    add('A', 'L1', 'good')
    add('B', 'L1', 'bad')
    main(['A', 'B'])
    assert pushes == [['good', 'bad'], ['good'], ['bad']]
    assert [r['item'].rsplit('/', 1)[1] for r in rewrites] == ['A.json']
    assert list(held) == [f'{ps.Q}/held/B.md'] and 'PROOF-BATCH-FAIL 2 items' in capsys.readouterr().out


def test_a_folder_missing_files_its_readme_names_is_held_and_not_published(lab):
    add, main, pushes, held, rewrites = lab
    add('A', 'L1', 'complete')
    add('B', 'L2', 'gutted')
    main.missing[f'{RUNS}/L2/proof-for-publish/gutted'] = ['logs/before.log', 'screenshots/after.png']
    main(['A', 'B'])
    assert pushes == [['complete']]
    assert 'logs/before.log, screenshots/after.png' in held[f'{ps.Q}/held/B.md']
    assert f'{ps.Q}/held/A.md' not in held
