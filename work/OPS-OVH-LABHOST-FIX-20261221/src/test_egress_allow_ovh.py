"""Offline tests of how egress_allow.py waits on the OVH network firewalls, whose rule changes are asynchronous. The world
fixture (egress_world.py) runs the tool against the fakes in egress_fakes.py on a test clock; nothing reaches the network."""
import pytest

from egress_fakes import NEW, OLD, OVH
from egress_world import run, world  # noqa: F401  (world is the fixture)


def new_rules(w, name):
    return [(seq, r['state']) for seq, r in w.ovh.fw[name].items() if r['source'] == NEW + '/32']


def test_a_pending_ovh_rule_is_waited_for_before_anything_is_revoked(world):
    world.ovh.add_pending('perf2bm', 5, f'permit tcp {NEW}/32 eq 22')  # left by an earlier round that stopped waiting
    world.egress = NEW
    run(world)
    revokes = [i for i, (kind, *_) in enumerate(world.log) if kind == 'revoke']
    assert revokes, 'nothing was revoked'
    assert {name for kind, name, source in world.log[:revokes[0]] if kind == 'ok' and source == NEW + '/32'} == set(OVH)
    assert new_rules(world, 'perf2bm') == [(5, 'ok')]


def test_a_rule_that_takes_60_s_to_settle_is_still_waited_for(world):
    world.ovh.delay = 60
    world.egress = NEW
    out = run(world)
    assert all(new_rules(world, name) and all(state == 'ok' for _, state in new_rules(world, name)) for name in OVH)
    assert 'EGRESS-ERROR' not in out and world.state.read_text() == NEW + '\n'


def test_a_single_garbled_poll_answer_is_waited_through(world):
    world.ovh.refuse.add('glitch perf2bm')
    world.egress = NEW
    out = run(world)
    assert new_rules(world, 'perf2bm') == [(0, 'ok')]
    assert 'EGRESS-ERROR' not in out and world.state.read_text() == NEW + '\n'


def test_a_rule_for_the_new_address_that_is_being_removed_is_replaced(world):
    world.ovh.add('perf2bm', 5, f'permit tcp {NEW}/32 eq 22')
    world.ovh.pending('perf2bm', 5, 'removalPending')
    world.egress = NEW
    out = run(world)
    assert new_rules(world, 'perf2bm') == [(0, 'ok')]
    assert 'EGRESS-ERROR' not in out and world.state.read_text() == NEW + '\n'


@pytest.mark.parametrize('fault', ['forbidden', 'vanish', 'withdrawn'],
                         ids=['polls answer 403', 'the new rule disappears', 'the new rule starts being removed'])
def test_a_new_rule_that_cannot_become_ok_fails_at_once(world, fault):
    world.ovh.refuse.add(f'{fault} perf3bm')
    world.egress = NEW
    out = run(world)
    assert 'EGRESS-ERROR' in out and world.state.read_text() == OLD + '\n'
    assert 'revoke' not in {kind for kind, *_ in world.log}
    assert world.clock.stopped_at < 100  # well short of the 5-minute deadline


def test_a_stuck_rule_is_given_up_at_its_deadline_without_a_sleep_after_the_last_poll(world):
    world.ovh.refuse.add('pending perf3bm')
    world.egress = NEW
    out = run(world)
    assert 'EGRESS-ERROR' in out
    assert world.ovh.polled['perf3bm'] == world.clock.stopped_at


def test_a_removal_already_pending_finishes_without_a_second_delete(world):
    world.ovh.delay = 200  # still going on when the revokes start, about 60 s in, and done inside their 5-minute wait
    world.ovh.pending('perf3bm', 1, 'removalPending')
    world.ovh.delay = 20
    world.egress = NEW
    out = run(world)
    assert OLD + '/32' not in {r['source'] for r in world.ovh.fw['perf3bm'].values()}
    assert 'EGRESS-ERROR' not in out and world.state.read_text() == NEW + '\n'


def test_an_old_rule_still_being_created_settles_before_it_is_deleted(world):
    world.ovh.delay = 80  # still creationPending when the revokes start, about 60 s in
    world.ovh.pending('perf2bm', 1, 'creationPending')
    world.ovh.delay = 20
    world.egress = NEW
    out = run(world)
    assert OLD + '/32' not in {r['source'] for r in world.ovh.fw['perf2bm'].values()}
    assert 'EGRESS-ERROR' not in out and world.state.read_text() == NEW + '\n'
