import json
import os
import re
import shlex
import subprocess

import pytest

import holds_step as hs
import proof_step as ps

RUNS = ps.R
QUEUE = ps.Q  # the queue the step's scripts name; the release tests point ps.Q at a temporary one
# A hand-written hold added below proof_step's own record, shaped like the one on the core-admin 1015 item (17 Dec).
REVIEW_HOLD = ('\nThere is also a separate review requirement.\n\n'
               'The final review of the tree has only one outside family with a verdict.\nThe older summary counted two critiques.\n\n'
               "Keep the revision on hold until the exact tree has a clean shape review\nfrom two model families outside the author's.\n")
# The two answers gemini_text_check.py prints on a FAIL: no transcript (here OLD-LANE's) and lines found in Gemini text.
NO_TRANSCRIPT = 'FAIL no transcript of OLD-LANE on this host, so its authorship cannot be checked'
GEMINI_LINES = 'FAIL 3 of 40 lines appear in text a Gemini model wrote in GEMINI-LANE'
# Hand edits of proof_step's own authorship record (OLD-LANE's) within its line, none of which hold() writes: the check
# result emptied, blanked, left a bare FAIL, replaced by a note or a FAIL note, given a second reason (after a semicolon,
# a comma or a dash, or in parentheses), naming another lane or a count of 0, and a lane or host token with punctuation.
HAND_EDITS = {'RESUBMIT-V3-result-empty': (NO_TRANSCRIPT, ''), 'RESUBMIT-V3-result-blank': (NO_TRANSCRIPT, '  '),
              'RESUBMIT-V3-result-bare-fail': (NO_TRANSCRIPT, 'FAIL  '),
              'RESUBMIT-V3-result-note': (NO_TRANSCRIPT, 'kept until the shape review is done'),
              'RESUBMIT-V3-fail-note': (NO_TRANSCRIPT, 'FAIL kept until the shape review is done'),
              'RESUBMIT-V3-reason-added': (NO_TRANSCRIPT, NO_TRANSCRIPT + '; keep it until the shape review is done'),
              'RESUBMIT-V3-reason-after-comma': (NO_TRANSCRIPT, NO_TRANSCRIPT + ', and the shape review is missing'),
              'RESUBMIT-V3-reason-after-dash': (NO_TRANSCRIPT, NO_TRANSCRIPT + ' - keep it until the shape review is done'),
              'RESUBMIT-V3-reason-in-parens': (NO_TRANSCRIPT, NO_TRANSCRIPT + ' (keep it until the shape review is done)'),
              'RESUBMIT-V3-other-lane': ('transcript of OLD-LANE', 'transcript of NEW-LANE'),
              'RESUBMIT-V3-count-zero': (NO_TRANSCRIPT, 'FAIL 0 of 40 lines appear in text a Gemini model wrote in OLD-LANE'),
              'RESUBMIT-V3-lane-punct': ('OLD-LANE', 'OLD-LANE(2)'),
              'RESUBMIT-V3-host-path': ('on aws2:', 'on aws2:/srv/lanes/OLD-LANE:'),
              'RESUBMIT-V3-host-punct': ('on aws2:', 'on aws2,lanes4:')}


@pytest.fixture
def lab(monkeypatch, tmp_path):
    files, pushes, held, rewrites, ready, checks = {}, [], {}, [], [], []
    rechecks, released, verdicts, missing, release = [], [], {}, {}, [0, 'RELEASED\n']

    def ssh(host, cmd, inp=None, timeout=300):
        out, code = '', 0
        if cmd == 'python3 -' and inp == ps.NORMALIZE:
            out = ''
        elif cmd == 'python3 -':
            out = json.dumps(rechecks if inp == ps.HELD_AUTHORSHIP else ready)
        elif cmd == f'python3 -c {ps.shell_quote(ps.RELEASE)}':
            released.append(json.loads(inp))
            code, out = release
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
    main.checks, main.rechecks, main.released, main.verdicts, main.missing, main.files = checks, rechecks, released, verdicts, missing, files
    main.release = release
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
    main.rechecks[:] = [['A', 'record of A'], ['B', 'record of B']]
    main.verdicts['OLD-LANE'] = 'FAIL no transcript of OLD-LANE on this host'
    main([])
    out = capsys.readouterr().out
    assert 'PROOF-UNHELD A' in out and 'PROOF-UNHELD B' not in out
    assert main.released == [{'q': ps.Q, 'i': 'A', 'text': 'record of A'}]


@pytest.mark.parametrize('answer', [(1, 'RELEASED\n'), (0, ''), (0, 'RELEASE\n'), (0, 'warning: extra output\nRELEASED\n'),
                                    (0, 'RELEASED\nwarning: extra output\n'), (0, 'NOT RELEASED\n')],
                         ids=['marker-but-failed-exit', 'clean-exit-without-marker', 'clean-exit-with-a-truncated-marker',
                              'clean-exit-with-a-line-before-the-marker', 'clean-exit-with-a-line-after-the-marker',
                              'clean-exit-with-not-released'])
def test_a_release_is_reported_only_on_a_clean_exit_with_its_marker(lab, capsys, answer):
    add, main, pushes, held, rewrites = lab
    add('A', 'L1', 'mine', author='L1')
    main.rechecks[:] = [['A', 'record of A']]
    main.release[:] = answer
    main([])
    out = capsys.readouterr().out
    assert 'PROOF-UNHELD A' not in out and 'PROOF-KEPT A' in out


# The holds proof_step itself writes, so both matchers are checked against its records: an authorship hold for each answer
# of the check (either FAIL line, or nothing), one whose item is older than its hold, one with a hand-written hold added
# below it (REVIEW_HOLD), one holding another item's record, one for each of HAND_EDITS, and one hold of each other kind.
@pytest.fixture
def held_queue(lab, monkeypatch, tmp_path):
    add, main, pushes, held, rewrites = lab
    cases = (('RESUBMIT-V3-no-transcript', 'a', 'OLD-LANE'), ('RESUBMIT-V3-check-failed', 'b', 'SILENT-LANE'),
             ('RESUBMIT-V3-gemini-lines', 'h', 'GEMINI-LANE'),
             ('RESUBMIT-V3-not-rewritten', 'c', 'OLD-LANE'), ('RESUBMIT-V3-review-held', 'f', 'OLD-LANE'),
             ('RESUBMIT-V3-copied', 'g', 'OLD-LANE'), ('RESUBMIT-V3-no-readme', 'd', None), ('RESUBMIT-V3-gutted', 'e', None),
             ('RESUBMIT-V3-refused', 'bad', None)) + tuple((i, i.lower(), 'OLD-LANE') for i in HAND_EDITS)
    for i, name, author in cases:
        add(i, 'L', name, author=author)
    del main.files[f'{RUNS}/L/proof-for-publish/d/README.md']
    main.missing[f'{RUNS}/L/proof-for-publish/e'] = ['logs/before.log']
    main.verdicts.update({'OLD-LANE': NO_TRANSCRIPT, 'GEMINI-LANE': GEMINI_LINES, 'SILENT-LANE': ''})
    ids = sorted(i for i, _, _ in cases)
    main(ids)
    assert sorted(held) == [f'{ps.Q}/held/{i}.md' for i in ids]
    monkeypatch.undo()  # lab replaced subprocess.run; the matchers must run for real
    q = tmp_path / 'JUDGE-QUEUE'
    for d in ('held', 'items'):
        (q / d).mkdir(parents=True)
    (tmp_path / 'L').mkdir()
    (tmp_path / 'L' / 'STATUS').write_text('done\n')
    records = {i: held[f'{ps.Q}/held/{i}.md'] for i in ids}
    records['RESUBMIT-V3-review-held'] += REVIEW_HOLD
    records['RESUBMIT-V3-copied'] = records['RESUBMIT-V3-no-transcript']
    for i, (old, new) in HAND_EDITS.items():
        records[i] = records[i].replace(old, new)
    for i in ids:
        hold, item = q / 'held' / f'{i}.md', q / 'items' / f'{i}.json'
        hold.write_text(records[i])
        item.write_text(main.files[f'{ps.Q}/items/{i}.json'])
        os.utime(hold, (2000, 2000))
        os.utime(item, (1000, 1000) if i == 'RESUBMIT-V3-not-rewritten' else (3000, 3000))
    return q


def listed(q):
    out = subprocess.run(['python3', '-'], input=ps.HELD_AUTHORSHIP.replace(QUEUE, str(q)), capture_output=True, text=True, check=True)
    return dict(json.loads(out.stdout))


def tree(root):
    return {str(p.relative_to(root)): p.read_text() for p in root.rglob('*') if p.is_file()}


def test_a_recheck_takes_only_whole_authorship_records_whose_item_changed_since(held_queue):
    expected = ('RESUBMIT-V3-check-failed', 'RESUBMIT-V3-gemini-lines', 'RESUBMIT-V3-no-transcript')
    assert listed(held_queue) == {i: (held_queue / 'held' / f'{i}.md').read_text() for i in expected}


def test_a_readme_rewrite_is_asked_for_every_whole_authorship_record_and_no_other(held_queue):
    out = subprocess.run(['python3', '-', str(held_queue)], input=hs.PROOF_AUTHORSHIP, capture_output=True, text=True, check=True)
    assert json.loads(out.stdout) == {'L': ['RESUBMIT-V3-check-failed', 'RESUBMIT-V3-gemini-lines', 'RESUBMIT-V3-no-transcript',
                                            'RESUBMIT-V3-not-rewritten']}


# recheck() on held_queue, with this machine as the queue host (each command runs here, split as the host's shell splits
# it) and a README that passes the authorship check now.
@pytest.fixture
def on_host(held_queue, monkeypatch):
    def ssh(host, cmd, inp=None, timeout=300):
        return subprocess.run(shlex.split(cmd), input=inp, capture_output=True, text=True, timeout=timeout)
    monkeypatch.setattr(ps, 'Q', str(held_queue))
    monkeypatch.setattr(ps, 'ssh', ssh)
    monkeypatch.setattr(ps, 'author_check', lambda item, folder: (item['lane'], 'aws2', 'OK'))
    return held_queue


def test_a_release_moves_the_listed_record_and_nothing_else(on_host, capsys):
    i = 'RESUBMIT-V3-no-transcript'
    text, before = listed(on_host)[i], tree(on_host)
    ps.recheck(i, text)
    after = tree(on_host)
    [archived] = set(after) - set(before)
    assert re.fullmatch(rf'held-archive/{re.escape(i)}\.md\.released-\d{{8}}T\d{{6}}Z-authorship-ok', archived)
    assert after == {**{k: v for k, v in before.items() if k != f'held/{i}.md'}, archived: text}
    assert f'PROOF-UNHELD {i}' in capsys.readouterr().out


@pytest.mark.parametrize('change', [lambda held: held.write_text(held.read_text() + REVIEW_HOLD),
                                    lambda held: held.write_text(held.read_text().replace('FAIL no transcript', 'FAIL no readable transcript')),
                                    lambda held: held.unlink(), lambda held: (held.parent.parent / 'held-archive').write_text('')],
                         ids=['hand-written-hold-added', 'reason-edited', 'hold-removed', 'archive-unusable'])
def test_a_hold_changed_removed_or_unmovable_after_listing_stays_and_is_not_reported_released(on_host, capsys, change):
    i = 'RESUBMIT-V3-no-transcript'
    text = listed(on_host)[i]
    change(on_host / 'held' / f'{i}.md')
    before = tree(on_host)
    ps.recheck(i, text)
    out = capsys.readouterr().out
    assert tree(on_host) == before and f'PROOF-UNHELD {i}' not in out and f'PROOF-KEPT {i}' in out


@pytest.mark.parametrize('i', ['RESUBMIT-V3-review-held', 'RESUBMIT-V3-copied', *HAND_EDITS])
def test_a_release_asked_for_a_mixed_copied_or_hand_edited_hold_with_its_exact_text_leaves_it_as_it_is(on_host, capsys, i):
    before = tree(on_host)
    ps.recheck(i, before[f'held/{i}.md'])
    out = capsys.readouterr().out
    assert tree(on_host) == before and f'PROOF-UNHELD {i}' not in out and f'PROOF-KEPT {i}' in out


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


def test_evidence_check_counts_a_glob_as_present_when_a_file_matches(tmp_path):
    (tmp_path / 'logs').mkdir()
    (tmp_path / 'logs' / 'A2-before.log').write_text('x')
    (tmp_path / 'README.md').write_text('Raw logs: `logs/A2-*` and `logs/B2-*`; see [the run](logs/A2-before.log) and [a gap](logs/C-1.log).\n')
    out = subprocess.run(['python3', '-', str(tmp_path)], input=ps.EVIDENCE_CHECK, capture_output=True, text=True, check=True).stdout
    assert json.loads(out) == ['logs/B2-*', 'logs/C-1.log']


def test_evidence_check_counts_a_brace_list_as_present_when_every_expansion_exists(tmp_path):
    (tmp_path / 'logs' / 'integration').mkdir(parents=True)
    for name in ('move-a', 'move-b', 'move-c', 'fix3-v4', 'fix3-v6', '{fix3}'):
        (tmp_path / 'logs' / 'integration' / f'integ-{name}.log').write_text('x')
    (tmp_path / 'README.md').write_text('Logs: `logs/integration/integ-move-{a,b,c}.log`, `logs/integration/integ-fix3-v{4,6}.log`, '
                                        '`logs/integration/integ-{move,fix3}-*.log`, `logs/integration/integ-{move-a,{fix3}}.log` and '
                                        '[all](logs/integration/integ-{move-{a,b,c},fix3-v{4,6}}.log).\n')
    out = subprocess.run(['python3', '-', str(tmp_path)], input=ps.EVIDENCE_CHECK, capture_output=True, text=True, check=True).stdout
    assert json.loads(out) == []


def test_evidence_check_lists_a_brace_list_as_missing_when_one_expansion_is_missing(tmp_path):
    (tmp_path / 'logs' / 'integration').mkdir(parents=True)
    for name in ('move-a', 'move-c', 'fix3-v4', 'fix3-v6'):
        (tmp_path / 'logs' / 'integration' / f'integ-{name}.log').write_text('x')
    (tmp_path / 'README.md').write_text('Logs: `logs/integration/integ-move-{a,b,c}.log`, `logs/integration/integ-fix3-v{4,6}.log`, '
                                        '[all](logs/integration/integ-{move-{a,b,c},fix3-v{4,6}}.log) and `logs/{integration,traces}/*.log`.\n')
    out = subprocess.run(['python3', '-', str(tmp_path)], input=ps.EVIDENCE_CHECK, capture_output=True, text=True, check=True).stdout
    assert json.loads(out) == ['logs/integration/integ-move-{a,b,c}.log', 'logs/integration/integ-{move-{a,b,c},fix3-v{4,6}}.log',
                               'logs/{integration,traces}/*.log']


def test_evidence_check_lists_a_brace_list_with_more_than_64_expansions_as_missing(tmp_path):
    (tmp_path / 'logs').mkdir()
    (tmp_path / 'logs' / 'a.log').write_text('x')
    (tmp_path / 'README.md').write_text('Logs: `logs/a' + '{,}' * 6 + '.log` and `logs/a' + '{,}' * 7 + '.log`.\n')
    out = subprocess.run(['python3', '-', str(tmp_path)], input=ps.EVIDENCE_CHECK, capture_output=True, text=True, check=True).stdout
    assert json.loads(out) == ['logs/a' + '{,}' * 7 + '.log']


@pytest.mark.parametrize('ref', ['logs/../../outside/secret.log', 'logs/../../outside/*.log', 'logs/{a.log,../../outside/secret.log}',
                                 '{OUTSIDE/secret.log,logs/a.log}', '{FOLDER/logs/a.log,logs/a.log}', '{,logs/a.log}', 'logs/{..,a.log}',
                                 'logs/out/secret.log', 'logs/out/*.log', 'logs/*/secret.log'],
                         ids=['plain', 'glob', 'brace', 'brace-absolute-outside', 'brace-absolute-inside', 'brace-empty',
                              'brace-folder-itself', 'symlink', 'glob-in-symlinked-dir', 'glob-through-symlink'])
def test_evidence_check_lists_an_absolute_reference_or_one_outside_the_folder_as_missing(tmp_path, ref):
    folder, outside = tmp_path / 'proof', tmp_path / 'outside'
    (folder / 'logs').mkdir(parents=True)
    outside.mkdir()
    (folder / 'logs' / 'a.log').write_text('x')
    (outside / 'secret.log').write_text('x')
    (outside / 'back.log').symlink_to(folder / 'logs' / 'a.log')  # a file outside that leads back inside
    (folder / 'logs' / 'out').symlink_to(outside)
    ref = ref.replace('OUTSIDE', str(outside)).replace('FOLDER', str(folder))
    (folder / 'README.md').write_text(f'See `logs/a.log` and [the run]({ref}).\n')
    out = subprocess.run(['python3', '-', str(folder)], input=ps.EVIDENCE_CHECK, capture_output=True, text=True, check=True).stdout
    assert json.loads(out) == [ref]
