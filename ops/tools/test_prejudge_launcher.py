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
             'UNPUBLISHED': {'proof': 'https://github.com/o/lab/blob/TRACKER_SHA/proofs/x/README.md'}}
    for i, extra in items.items():
        (q / 'items' / f'{i}.json').write_text(json.dumps({'id': i, 'lane': 'L1', 'kind': 'comment', 'target': 'o/r#1',
                                                          'body_file': '/b', **extra}))
    script = pl.LIST_READY.replace('/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE', str(q)).replace(
        '/srv/qubes-lab/runs/completion-20261212', str(tmp_path)) % (('comment',), True)

    def ready():
        out = subprocess.run([sys.executable, '-'], input=script, capture_output=True, text=True, check=True)
        return sorted(i for i, _lane in json.loads(out.stdout))
    assert ready() == ['FIRST', 'FREE']
    (q / 'done' / 'FIRST.md').write_text('posted\n')
    assert ready() == ['AFTER', 'DEP', 'FREE']
    (q / 'done' / 'NO-SUCH-ITEM.md').write_text('posted\n')
    assert ready() == ['AFTER', 'DEP', 'FREE', 'GONE']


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
