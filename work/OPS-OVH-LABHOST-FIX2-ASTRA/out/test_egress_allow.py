"""Offline tests of egress_allow.py: the address flow and the matching on all five targets. The world fixture
(egress_world.py) runs the tool against the fakes in egress_fakes.py; nothing reaches the network."""
import importlib.util
import io
import json
import sys
import types

import pytest

from egress_fakes import NEW, OLD, OVH, Unexpected
from egress_world import allowed, rules_of, run, snapshot, ssh_rule, world  # noqa: F401  (world is the fixture)


def test_a_new_address_is_added_everywhere_before_the_old_one_is_revoked(world):
    before = allowed(world)
    world.egress = NEW
    out = run(world)
    assert allowed(world) == {t: sources - {OLD + '/32'} | {NEW + '/32'} for t, sources in before.items()}
    kinds = [kind for kind, *_ in world.log]
    assert 'revoke' in kinds and max(i for i, kind in enumerate(kinds) if kind == 'add') < kinds.index('revoke')
    assert world.state.read_text() == NEW + '\n'
    assert 'EGRESS-ERROR' not in out and OLD not in out and NEW not in out


def test_an_unchanged_address_changes_no_rule(world):
    rules = snapshot(world)
    out = run(world)
    assert snapshot(world) == rules
    assert world.state.read_text() == OLD + '\n'
    assert 'EGRESS-ERROR' not in out


def test_a_start_with_the_live_address_recorded_re_adds_it_where_it_is_missing(world):
    world.ec2.rules.discard(('tcp', 22, 22, OLD + '/32'))
    del world.ovh.fw['perf3bm'][1]
    out = run(world)
    assert all(OLD + '/32' in sources for sources in allowed(world).values())
    assert 'revoke' not in {kind for kind, *_ in world.log}
    assert world.state.read_text() == OLD + '\n' and 'EGRESS-ERROR' not in out


def test_a_bounce_back_after_a_partial_revoke_re_adds_the_old_address_everywhere(world):
    world.ovh.refuse.add('removal amd1bm')  # round 1: OLD is revoked on four targets, then amd1bm's removal never ends
    world.egress = NEW
    second = []

    def back_to_old():
        world.ovh.refuse.clear()
        world.egress = OLD
        second.append(len(world.log))

    world.clock.rounds.append(back_to_old)
    out = run(world)
    assert 'EGRESS-ERROR' in out and second
    assert all(OLD + '/32' in sources for sources in allowed(world).values())
    assert 'revoke' not in {kind for kind, *_ in world.log[second[0]:]}
    assert world.state.read_text() == OLD + '\n'


FAULTS = {'lab host refuses': lambda w: w.ec2.refuse.add('AuthorizeSecurityGroupIngress'),
          'lab host loses the new rule': lambda w: w.ec2.refuse.add('lost'),
          'aws2 answers 500': lambda w: w.hetzner.refuse.add('set_rules'),
          'aws2 loses the new rule': lambda w: w.hetzner.refuse.add('lost'),
          'perf3bm stays pending': lambda w: w.ovh.refuse.add('pending perf3bm'),
          'perf3bm answers garbage while pending': lambda w: w.ovh.refuse.add('garbled perf3bm'),
          'amd1bm refuses': lambda w: w.ovh.refuse.add('POST amd1bm'),
          # OVH applies the first matching rule, so a permit after a deny never matches
          'amd1bm has no free sequence ahead of its deny': lambda w: (w.ovh.fw['amd1bm'].pop(19), w.ovh.add('amd1bm', 3, 'deny tcp any eq 22')),
          "amd1bm's permit for the new address sits after its deny": lambda w: (
              w.ovh.fw['amd1bm'].pop(19), w.ovh.add('amd1bm', 10, 'deny tcp any eq 22'), w.ovh.add('amd1bm', 12, f'permit tcp {NEW}/32 eq 22')),
          'amd1bm holds 20 permits and no deny': lambda w: (
              w.ovh.fw['amd1bm'].pop(19), [w.ovh.add('amd1bm', s, f'permit tcp 192.0.2.{50 + s}/32 eq 22') for s in range(3, 20)])}


@pytest.mark.parametrize('fault', list(FAULTS.values()), ids=list(FAULTS))
def test_a_failed_add_revokes_nothing_anywhere_and_is_reported(world, fault):
    fault(world)
    before = allowed(world)
    world.egress = NEW
    out = run(world)
    assert all(allowed(world)[t] >= sources for t, sources in before.items())
    assert 'EGRESS-ERROR' in out
    assert world.state.read_text() == OLD + '\n'


@pytest.mark.parametrize('layout', ['none', 'two'], ids=['aws2 has no SSH rule', 'aws2 has two SSH rules'])
def test_an_unexpected_hetzner_layout_stops_the_tool_before_any_revoke(world, layout):
    if layout == 'none':
        world.hetzner.rules.remove(ssh_rule(world))
    else:
        world.hetzner.rules.append({**ssh_rule(world), 'source_ips': ['192.0.2.30/32']})
    world.egress = NEW
    with pytest.raises(SystemExit):
        world.mod.main()
    assert 'revoke' not in {kind for kind, *_ in world.log}
    assert world.state.read_text() == OLD + '\n'


@pytest.mark.parametrize('answer', ['<html>busy</html>', '2001:db8::9'], ids=['garbage', 'IPv6'])
def test_an_unusable_ipify_answer_changes_nothing(world, answer):
    rules = snapshot(world)
    world.egress = answer
    out = run(world)
    assert snapshot(world) == rules
    assert 'EGRESS-ERROR' in out and world.state.read_text() == OLD + '\n'


@pytest.mark.parametrize('recorded', [None, '', 'unknown', '198.51.100', OLD + '/24', f'{OLD}\n198.51.100.8'],
                         ids=['missing', 'empty', 'a word', 'three octets', 'with a prefix length', 'two addresses'])
def test_a_missing_or_malformed_previous_address_revokes_nothing(world, recorded):
    if recorded is None:
        world.state.unlink()
    else:
        world.state.write_text(recorded + '\n')
    before = allowed(world)
    world.egress = NEW
    out = run(world)
    assert all(allowed(world)[t] >= sources for t, sources in before.items())
    assert world.state.read_text() == NEW + '\n'
    assert 'EGRESS-ERROR' not in out


def test_near_miss_rules_do_not_count_as_allowing_the_new_address(world):
    near = NEW + '0'  # 203.0.113.90, whose text starts with the new address
    world.ec2.rules |= {('udp', 22, 22, NEW + '/32'), ('tcp', 22, 22, near + '/32'), ('tcp', 80, 80, NEW + '/32')}
    ssh_rule(world)['source_ips'].append(near + '/32')
    for name in OVH:
        world.ovh.add(name, 7, f'permit tcp {NEW}/32 eq 22')
        world.ovh.fw[name][7]['tcpOption'] = 'established'
        world.ovh.add(name, 8, f'permit udp {NEW}/32 eq 22')
    world.egress = NEW
    out = run(world)
    assert ('tcp', 22, 22, NEW + '/32') in world.ec2.rules and NEW + '/32' in ssh_rule(world)['source_ips']
    plain = {name for name in OVH for seq, r in world.ovh.fw[name].items() if seq < 19 and r['state'] == 'ok'
             and (r['action'], r['protocol'], r['destinationPort'], r['source'], r['tcpOption']) == ('permit', 'tcp', 'eq 22', NEW + '/32', None)}
    assert plain == set(OVH)
    assert 'EGRESS-ERROR' not in out and world.state.read_text() == NEW + '\n'


def test_only_the_old_address_ssh_rules_are_revoked(world):
    near = OLD + '0'  # 198.51.100.70, whose text starts with the old address
    world.ec2.rules |= {('tcp', 22, 22, near + '/32'), ('tcp', 22, 22, '198.51.100.0/24'), ('tcp', 80, 80, OLD + '/32'),
                        ('tcp', 22, 23, OLD + '/32'), ('udp', 22, 22, OLD + '/32')}
    ssh_rule(world)['source_ips'] += [near + '/32', '198.51.100.0/24']
    world.hetzner.rules.append({'description': None, 'direction': 'in', 'protocol': 'tcp', 'port': '2222', 'source_ips': [OLD + '/32'],
                                'destination_ips': []})
    for name in OVH:
        for seq, text in ((10, f'permit tcp {OLD}/32 eq 443'), (11, f'permit tcp {near}/32 eq 22'), (12, 'permit tcp 198.51.100.0/24 eq 22'),
                          (13, f'permit udp {OLD}/32 eq 22'), (14, f'permit tcp {OLD}/32 eq 22'), (15, f'permit tcp {OLD}/32 eq 22'),
                          (18, f'deny tcp {OLD}/32 eq 22')):
            world.ovh.add(name, seq, text)
        world.ovh.fw[name][14]['tcpOption'] = 'established'
        world.ovh.fw[name][15]['sourcePort'] = 'eq 1024'
    before = rules_of(world)
    world.egress = NEW
    run(world)
    assert before - rules_of(world) == {('lab host', 'tcp', 22, 22, OLD + '/32'), ('aws2', 'tcp', '22', OLD + '/32')} | {
        (name, 1, 'permit', 'tcp', OLD + '/32', 'eq 22') for name in OVH}


CONF = '/home/user/sec/ledger/egress.conf'


def load_config(world, **changes):
    old = world.mod
    conf = json.loads(old.open(CONF).read())
    for key, value in changes.items():
        if value == 'missing':
            del conf[key]
        else:
            conf[key] = value
    spec = importlib.util.spec_from_file_location(old.__name__, old.__file__)
    world.mod = importlib.util.module_from_spec(spec)
    world.mod.open = lambda path, mode='r', *a, **k: (io.StringIO(json.dumps(conf)) if (str(path), mode) == (CONF, 'r')
                                                      else old.open(path, mode, *a, **k))
    spec.loader.exec_module(world.mod)
    world.mod.STATE, world.mod.time = old.STATE, old.time


@pytest.mark.parametrize('key,value', [
    (key, value) for key in ('aws_region', 'hetzner_firewall', 'ovh_firewalls')
    for value in ('missing', None, '', 0, False, [])
] + [('ovh_firewalls', ['server'])])
def test_invalid_firewall_config_stops_at_import(world, key, value):
    with pytest.raises(SystemExit, match=key):
        load_config(world, **{key: value})


@pytest.mark.parametrize('module', ['missing', None, '', types.ModuleType('boto3')],
                         ids=['not installed', 'blocked import', 'empty string', 'empty module'])
def test_a_security_group_requires_boto3_at_import(world, monkeypatch, module):
    if module == 'missing':
        monkeypatch.delitem(sys.modules, 'boto3')
        monkeypatch.setattr(sys, 'path', [])
    else:
        monkeypatch.setitem(sys.modules, 'boto3', module)
    with pytest.raises(SystemExit, match='boto3'):
        load_config(world)


def test_no_targets_stops_before_recording_a_new_address(world):
    world.mod.targets = []
    world.egress = NEW
    with pytest.raises(SystemExit, match='targets'):
        world.mod.main()
    assert not world.log and world.state.read_text() == OLD + '\n'


@pytest.fixture(params=[(group, installed) for group in ('missing', None, '') for installed in (True, False)],
                ids=lambda p: f'group={p[0]!r}, boto3={p[1]}')
def lab_at_ovh(world, request, monkeypatch):
    group, installed = request.param
    if not installed:
        monkeypatch.setitem(sys.modules, 'boto3', None)
    load_config(world, aws_region='missing', aws_security_group=group)
    assert world.mod.boto3 is sys.modules['boto3']

    def no_aws(*args, **kwargs):
        raise Unexpected('a call to AWS')
    world.mod.aws_ec2 = no_aws
    return world


def test_without_a_security_group_the_address_moves_on_every_other_target(lab_at_ovh):
    w = lab_at_ovh
    before = allowed(w)
    w.egress = NEW
    out = run(w)
    after = allowed(w)
    assert after['lab host'] == before['lab host']
    assert {t: s for t, s in after.items() if t != 'lab host'} == {
        t: s - {OLD + '/32'} | {NEW + '/32'} for t, s in before.items() if t != 'lab host'}
    assert {name for kind, name, _ in w.log if kind == 'revoke'} == {'aws2', *OVH}
    assert 'EGRESS-ERROR' not in out and w.state.read_text() == NEW + '\n'


def test_without_a_security_group_a_failed_add_still_revokes_nothing(lab_at_ovh):
    lab_at_ovh.ovh.refuse.add('POST amd1bm')
    lab_at_ovh.egress = NEW
    out = run(lab_at_ovh)
    assert 'revoke' not in {kind for kind, *_ in lab_at_ovh.log}
    assert 'EGRESS-ERROR' in out and lab_at_ovh.state.read_text() == OLD + '\n'


def test_an_unfinished_revocation_keeps_the_old_address_recorded_for_the_next_round(world):
    world.ovh.refuse.add('removal amd1bm')
    world.egress = NEW
    out = run(world)
    assert 'EGRESS-ERROR' in out
    assert world.state.read_text() == OLD + '\n'
