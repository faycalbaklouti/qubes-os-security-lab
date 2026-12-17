import json
import os
import subprocess
import sys

import pytest

import holds_step as hs

LANES4 = "Part of the code was written only by lane X on lanes4, with no transcript, so authorship can't be checked."
TITLE = 'The new title went through no council round.'
AUTHORSHIP = ('lane X on lanes4: authorship check failed; its proof README needs a Claude pass '
              '(a Claude lane rewrites it and sets "proof_author_lane") before it is published')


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
    add('A3', reason='The code was written only by lane X on aws4, which left no readable transcript.')
    lanes = run()['lanes']
    assert {lane: [(i, kind, n) for i, kind, _, n in items] for lane, items in lanes.items()} == {
        'L1': [('A1', 'reauthor', 1), ('A2', 'fix', 2), ('A3', 'reauthor', 1)]}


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


def test_a_recorded_decision_travels_with_every_later_hold_of_its_item(queue, tmp_path):
    add, run = queue
    add('G', reason='Lane L1 should get a cross-family confirmation.')
    (tmp_path / 'L1' / 'ORCHESTRATOR-DECISIONS.md').write_text('- G: the sweep by GPT confirmed it.\n- H: unrelated.\n')
    [[i, kind, reason, n]] = run()['lanes']['L1']
    assert (i, kind) == ('G', 'fix') and 'the sweep by GPT confirmed it' in reason and 'unrelated' not in reason


def test_proof_authorship_holds_go_once_to_their_idle_lane(queue, tmp_path):
    add, run = queue
    q = tmp_path / 'JUDGE-QUEUE'
    for i, lane, status, reason in (('RESUBMIT-V3-P1', 'L1', 'done', AUTHORSHIP), ('RESUBMIT-V3-P2', 'L2', 'working', AUTHORSHIP),
                                    ('RESUBMIT-V3-P3', 'L1', 'done', 'README.md is missing'), ('EXP-OLD', 'L3', 'done', AUTHORSHIP)):
        (tmp_path / lane).mkdir(exist_ok=True)
        (tmp_path / lane / 'STATUS').write_text(status + '\n')
        (q / 'items' / f'{i}.json').write_text(json.dumps({'id': i, 'lane': lane}))
        (q / 'held' / f'{i}.md').write_text(f'# {i}: held\n\n- Reason (proof_step.py): {reason}\n')

    def found():
        out = subprocess.run([sys.executable, '-', str(q)], input=hs.PROOF_AUTHORSHIP, capture_output=True, text=True, check=True)
        return json.loads(out.stdout)
    assert found() == {'L1': ['RESUBMIT-V3-P1']}
    marker = tmp_path / 'L1' / 'proof-rewrite-RESUBMIT-V3-P1.requested'
    marker.write_text('')
    assert found() == {}


def test_only_the_lanes_items_that_no_judge_has_yet_are_waiting(queue, tmp_path):
    q = tmp_path / 'JUDGE-QUEUE'
    (q / 'prejudge').mkdir()
    for i, lane in (('a', 'L1'), ('b', 'L1'), ('c', 'L1'), ('d', 'L1'), ('e', 'L2')):
        (q / 'items' / f'{i}.json').write_text(json.dumps({'id': i, 'lane': lane}))
    (q / 'prejudge' / 'a').mkdir()
    (q / 'verdicts' / 'b.json').write_text('{}')
    (q / 'held' / 'c.md').write_text('')
    out = subprocess.run([sys.executable, '-', str(q), 'L1'], input=hs.UNCLAIMED, capture_output=True, text=True, check=True)
    assert json.loads(out.stdout) == ['d']


def test_a_granted_resume_waits_for_the_judges_then_starts_once(tmp_path, monkeypatch):
    requests = tmp_path / 'resume-requests'
    requests.mkdir()
    (requests / 'r1.json').write_text(json.dumps({'lane': 'L1', 'model': 'm', 'note': 'n.md', 'max_wait': 3600}))
    waiting, resumes = [['L1-a']], []
    monkeypatch.setattr(hs, 'REQUESTS', str(requests))
    monkeypatch.setattr(hs, 'ssh', lambda host, cmd, inp=None: subprocess.CompletedProcess(cmd, 0, json.dumps(waiting[0]), ''))

    def resume(args, **kwargs):
        resumes.append(args[2])
        return subprocess.CompletedProcess(args, 0, 'REMOTE-RESUMED L1 (aws2: m high)\n', '')
    monkeypatch.setattr(hs.subprocess, 'run', resume)
    start = os.path.getmtime(requests / 'r1.json')
    hs.granted_resumes(start + 60)
    assert resumes == []
    hs.granted_resumes(start + 3600)
    hs.granted_resumes(start + 3700)
    assert resumes == ['L1'] and (requests / 'r1.done').exists()


def test_the_note_carries_each_kind_with_its_reasons():
    note = hs.note_for('L1', [['A1', 'reauthor', LANES4, 1], ['A2', 'fix', TITLE, 2]])
    assert 'A1 (automatic round 1)' in note and 'A2 (automatic round 2)' in note
    assert note.index('write those parts again') < note.index('Fix each point') < note.index('write STATUS done')
