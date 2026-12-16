import json
import os
import subprocess
import sys

import pytest

import reauthor_step as rs

LANES4_REASON = 'Part of the code was written only by lane X on lanes4, with no transcript, so authorship can\'t be checked.'


@pytest.fixture
def queue(tmp_path):
    q = tmp_path / 'JUDGE-QUEUE'
    for d in ('items', 'verdicts', 'held', 'done'):
        (q / d).mkdir(parents=True)

    def add(i, lane='L1', reason=LANES4_REASON, decision='hold', lane_status='done', marker_after=False):
        (tmp_path / lane).mkdir(exist_ok=True)
        (tmp_path / lane / 'STATUS').write_text(lane_status + '\n')
        item, verdict = q / 'items' / f'{i}.json', q / 'verdicts' / f'{i}.json'
        item.write_text(json.dumps({'id': i, 'lane': lane}))
        verdict.write_text(json.dumps({'decision': decision, 'reason': reason}))
        os.utime(item, (1000, 1000))
        os.utime(verdict, (2000, 2000))
        if marker_after:
            marker = tmp_path / lane / f'reauthor-{i}.requested'
            marker.write_text('')
            os.utime(marker, (3000, 3000))

    def run():
        out = subprocess.run([sys.executable, '-', str(q)], input=rs.HELD_FOR_AUTHORSHIP, capture_output=True, text=True, check=True)
        return json.loads(out.stdout)
    return add, run


def test_a_finished_lane_with_lanes4_authorship_holds_is_resumed_once_for_all_its_items(queue):
    add, run = queue
    add('A1')
    add('A2')
    assert {lane: [i for i, _ in items] for lane, items in run().items()} == {'L1': ['A1', 'A2']}


@pytest.mark.parametrize('kwargs', [
    {'reason': 'The title went through no council round.'},
    {'lane_status': 'working'},
    {'decision': 'post'},
    {'marker_after': True},
])
def test_no_resume_for_other_holds_running_lanes_or_a_request_already_made(queue, kwargs):
    add, run = queue
    add('B', **kwargs)
    assert run() == {}
