import json
import os
import subprocess
import sys

import pytest

import holds_step as hs

LANES4 = "Part of the code was written only by lane X on lanes4, with no transcript, so authorship can't be checked."
TITLE = 'The new title went through no council round.'


@pytest.fixture
def queue(tmp_path):
    q = tmp_path / 'JUDGE-QUEUE'
    for d in ('items', 'verdicts', 'held', 'done'):
        (q / d).mkdir(parents=True)

    def add(i, lane='L1', reason=TITLE, decision='hold', lane_status='done', rounds_before=0, marker_after=False):
        (tmp_path / lane).mkdir(exist_ok=True)
        (tmp_path / lane / 'STATUS').write_text(lane_status + '\n')
        item, verdict = q / 'items' / f'{i}.json', q / 'verdicts' / f'{i}.json'
        item.write_text(json.dumps({'id': i, 'lane': lane, 'target': ''}))
        verdict.write_text(json.dumps({'decision': decision, 'reason': reason}))
        os.utime(item, (1000, 1000))
        os.utime(verdict, (2000, 2000))
        for n in range(1, rounds_before + 1):
            marker = tmp_path / lane / f'holdfix-{i}-{n}.requested'
            marker.write_text('')
            os.utime(marker, (3000 if marker_after else 500, 3000 if marker_after else 500))

    def run():
        out = subprocess.run([sys.executable, '-', str(q), '2'], input=hs.HELD_ITEMS, capture_output=True, text=True, check=True)
        return json.loads(out.stdout)
    return add, run


def test_holds_of_a_finished_lane_are_grouped_and_classified(queue):
    add, run = queue
    add('A1', reason=LANES4)
    add('A2', rounds_before=1)
    lanes = run()['lanes']
    assert {lane: [(i, kind, n) for i, kind, _, n in items] for lane, items in lanes.items()} == {'L1': [('A1', 'reauthor', 1), ('A2', 'fix', 2)]}


@pytest.mark.parametrize('kwargs', [
    {'lane_status': 'working'},
    {'decision': 'post'},
    {'rounds_before': 1, 'marker_after': True},
])
def test_no_resume_while_the_lane_runs_after_a_post_or_twice_for_one_verdict(queue, kwargs):
    add, run = queue
    add('B', **kwargs)
    assert run() == {'lanes': {}, 'orchestrator': [], 'limit': []}


def test_decisions_for_the_orchestrator_and_the_round_limit_are_reported_once(queue):
    add, run = queue
    add('C', reason='The tag needs the orchestrator to decide.')
    add('D', rounds_before=2)
    first = run()
    assert [(i, target) for i, _, _, target in first['orchestrator']] == [('C', '')] and [i for i, _, _ in first['limit']] == ['D']
    assert first['lanes'] == {}
    assert run() == {'lanes': {}, 'orchestrator': [], 'limit': []}


def test_a_fixable_hold_that_also_asks_the_orchestrator_goes_to_both(queue):
    add, run = queue
    add('F', reason='Lane RESUBMIT-V3-ISSUES-qi-5 should write PLAN.md; the orchestrator should also weigh [bug:low].')
    found = run()
    assert [(i, kind) for i, kind, _, _ in found['lanes']['L1']] == [('F', 'fix')]
    assert [i for i, _, _, _ in found['orchestrator']] == ['F']


def test_a_recorded_orchestrator_decision_sends_the_hold_back_to_its_lane(queue, tmp_path):
    add, run = queue
    add('E', reason='The tag needs the orchestrator to decide.')
    decisions = tmp_path / 'L1' / 'ORCHESTRATOR-DECISIONS.md'
    decisions.write_text('- E: tag [sec:mid], from the priority judge.\n')
    os.utime(decisions, (3000, 3000))
    [[i, kind, reason, n]] = run()['lanes']['L1']
    assert (i, kind, n) == ('E', 'fix', 1) and 'tag [sec:mid]' in reason


def test_the_note_carries_each_kind_with_its_reasons():
    note = hs.note_for('L1', [['A1', 'reauthor', LANES4, 1], ['A2', 'fix', TITLE, 2]])
    assert 'A1 (automatic round 1)' in note and 'A2 (automatic round 2)' in note
    assert note.index('write those parts again') < note.index('Fix each point') < note.index('write STATUS done')
