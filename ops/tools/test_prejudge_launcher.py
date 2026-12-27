import json
import os
import subprocess
import sys

import pytest

import prejudge_launcher as pl


@pytest.fixture
def queue(tmp_path):
    q = tmp_path / 'JUDGE-QUEUE'
    for d in ('items', 'verdicts', 'prejudge', 'held', 'done', 'claimed'):
        (q / d).mkdir(parents=True)

    def add(i, decision='hold', lane_status='done', item_after_verdict=True, lane='L1'):
        (tmp_path / lane).mkdir(exist_ok=True)
        (tmp_path / lane / 'STATUS').write_text(lane_status + '\n')
        verdict, item = q / 'verdicts' / f'{i}.json', q / 'items' / f'{i}.json'
        verdict.write_text(json.dumps({'decision': decision}))
        item.write_text(json.dumps({'id': i, 'lane': lane}))
        (q / 'prejudge' / i).mkdir()
        older, newer = (verdict, item) if item_after_verdict else (item, verdict)
        os.utime(older, (1000, 1000))
        os.utime(newer, (2000, 2000))

    def run():
        out = subprocess.run([sys.executable, '-', str(q)], input=pl.REQUEUE_AFTER_HOLD, capture_output=True, text=True, check=True)
        return out.stdout.split()
    return q, add, run


def test_a_hold_is_judged_again_after_its_lane_updated_the_item(queue):
    q, add, run = queue
    add('A')
    assert run() == ['A']
    assert not (q / 'verdicts' / 'A.json').exists() and not (q / 'prejudge' / 'A').exists()
    assert [p.name.split('.prev-')[0] for p in (q / 'verdicts').iterdir()] == ['A.json']


@pytest.mark.parametrize('kwargs', [
    {'item_after_verdict': False},
    {'lane_status': 'working'},
    {'decision': 'post'},
])
def test_holds_stay_until_the_lane_has_finished_a_newer_item(queue, kwargs):
    q, add, run = queue
    add('B', **kwargs)
    assert run() == []
    assert (q / 'verdicts' / 'B.json').exists()


def test_an_item_waits_until_the_items_it_follows_are_posted(tmp_path):
    q = tmp_path / 'JUDGE-QUEUE'
    for d in ('items', 'verdicts', 'prejudge', 'held', 'done', 'claimed'):
        (q / d).mkdir(parents=True)
    (tmp_path / 'L1').mkdir()
    (tmp_path / 'L1' / 'STATUS').write_text('done\n')
    items = {'FIRST': {}, 'AFTER': {'after': ['FIRST']}, 'DEP': {'depends_on': 'FIRST'}, 'FREE': {'depends_on': ['an edit not queued yet']},
             'GONE': {'depends_on': 'NO-SUCH-ITEM'},
             'UNPUBLISHED': {'proof': 'https://github.com/o/lab/blob/TRACKER_SHA/proofs/x/README.md'},
             'LINKS': {'fill_links': {'FIRST_URL': 'FIRST'}}, 'FILLED': {'fill_links': {}}}
    for i, extra in items.items():
        (q / 'items' / f'{i}.json').write_text(json.dumps({'id': i, 'lane': 'L1', 'kind': 'comment', 'target': 'o/r#1',
                                                          'body_file': '/b', **extra}))
    script = pl.LIST_READY.replace('/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE', str(q)).replace(
        '/srv/qubes-lab/runs/completion-20261212', str(tmp_path)) % (('comment',), True)

    def ready():
        out = subprocess.run([sys.executable, '-'], input=script, capture_output=True, text=True, check=True)
        return sorted(row[0] for row in json.loads(out.stdout))
    assert ready() == ['FILLED', 'FIRST', 'FREE']
    (q / 'done' / 'FIRST.md').write_text('posted\n')
    assert ready() == ['AFTER', 'DEP', 'FILLED', 'FREE']
    (q / 'done' / 'NO-SUCH-ITEM.md').write_text('posted\n')
    assert ready() == ['AFTER', 'DEP', 'FILLED', 'FREE', 'GONE']


@pytest.mark.parametrize('family', ['rework', 'post', None], ids=['rework', 'post', 'main'])
def test_release_judges_hold_before_dispatch(family: str | None, monkeypatch: pytest.MonkeyPatch,
                                            capsys: pytest.CaptureFixture[str]) -> None:
    monkeypatch.setenv('WRITER_LANE', '1')
    monkeypatch.setenv('PROSE_WRITER_LANE', '1')
    monkeypatch.setattr(pl, 'ssh', lambda *a, **kw: pytest.fail('held judge attempted SSH'))
    monkeypatch.setattr(pl, 'open', lambda *a, **kw: pytest.fail('held judge opened a file'), raising=False)
    monkeypatch.setattr(pl.subprocess, 'run', lambda *a, **kw: pytest.fail('held judge started a process'))

    if family is None:
        pl.main()
        expected = ('rework', 'post')
    else:
        pl.launch(family, pl.FAMILIES[family], '', 'stamp')
        expected = (family,)

    lines = capsys.readouterr().out.splitlines()
    assert [line.partition(':')[0] for line in lines] == [f'PREJUDGE-HOLD {name}' for name in expected]
    assert all('Claude-only' in line for line in lines)


def test_answers_to_a_maintainer_review_go_first_each_alone_and_past_the_cap(monkeypatch, tmp_path):
    ready = [['A', 'L1', False], ['B', 'L1', False], ['M1', 'L2', True], ['C', 'L1', False], ['M2', 'L3', True]]
    template = tmp_path / 'template.md'
    template.write_text('{ITEMS}')
    spec = {'kinds': ('comment',), 'prefix': 'POSTJUDGE', 'template': str(template), 'needs_body': False, 'writer_only': False}
    for name, value in (('B', str(tmp_path)), ('L', str(tmp_path)), ('RUNNER_HOSTS', ('aws2',)), ('MAX_LANES', 3), ('BATCH', 2),
                        ('MAINTAINER_EXTRA', 1)):
        monkeypatch.setattr(pl, name, value)
    # Exercise scheduling with a reviewer available only to the process double.
    reviewer = 'ai-gateway/gemini/gemini-4-carbon'
    monkeypatch.setattr(pl, 'RELEASE_JUDGE_MODEL', reviewer)
    monkeypatch.setenv('WRITER_LANE', '1')
    monkeypatch.setenv('PROSE_WRITER_LANE', '1')
    judged = []

    def start(args, **kwargs):
        assert args[3:5] == [reviewer, 'high']
        assert kwargs['env']['LANE_HOST'] == pl.JUDGE_HOST
        assert 'WRITER_LANE' not in kwargs['env'] and 'PROSE_WRITER_LANE' not in kwargs['env']
        judged.append(open(args[5]).read())
        return subprocess.CompletedProcess(args, 0, 'REMOTE-LANE-STARTED x', '')
    monkeypatch.setattr(pl.subprocess, 'run', start)

    def launch_with(running):
        judged.clear()

        def ssh(host, cmd, inp=None):
            out = json.dumps(ready) if inp is not None else 'x\n' * running if cmd.startswith('for d in') else ''
            return subprocess.CompletedProcess(cmd, 0, out, '')
        monkeypatch.setattr(pl, 'ssh', ssh)
        pl.launch('post', spec, '', 'stamp')
        return list(judged)
    assert launch_with(0) == ['M1', 'M2', 'A, B']
    assert launch_with(3) == ['M1']
    assert os.environ['WRITER_LANE'] == os.environ['PROSE_WRITER_LANE'] == '1'


def test_a_claim_without_a_verdict_is_released_after_three_hours(queue):
    q, add, run = queue
    for i, age in (('OLD', 4 * 3600), ('FRESH', 600)):
        (q / 'items' / f'{i}.json').write_text(json.dumps({'id': i}))
        (q / 'prejudge' / i).mkdir()
        t = __import__('time').time() - age
        os.utime(q / 'prejudge' / i, (t, t))
    assert run() == ['STALE:OLD']
    assert not (q / 'prejudge' / 'OLD').exists() and (q / 'prejudge' / 'FRESH').exists()


def test_an_orchestrator_hold_or_done_item_is_never_requeued(queue):
    q, add, run = queue
    add('C')
    (q / 'held' / 'C.md').write_text('# held\n')
    add('D')
    (q / 'done' / 'D.md').write_text('# done\n')
    assert run() == []
