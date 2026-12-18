"""The test world for egress_allow.py: the fakes from egress_fakes.py in today's layout, the tool loaded against them with
sockets blocked and its files redirected to a temporary folder, and helpers to run it and read the result.
EGRESS_ALLOW_MODULE names the file under test (default: the egress_allow.py next to this file)."""
import copy
import importlib.util
import io
import json
import os
import pathlib
import socket
import sys
import time
import types
import urllib.request

import pytest

from egress_fakes import AWS2, AWS_KEY, AWS_SECRET, HZ_TOKEN, LAB, OLD, OVH, Clock, FakeEC2, FakeHetzner, FakeOVH, Stop, Unexpected

MODULE = pathlib.Path(os.environ.get('EGRESS_ALLOW_MODULE') or pathlib.Path(__file__).with_name('egress_allow.py'))


@pytest.fixture
def world(tmp_path, monkeypatch, capsys):
    """Today's layout: OLD is the recorded and the current egress address, allowed on every target next to LAB and AWS2.
    aws2's port-443 rule comes first, so the SSH rule has to be found, not taken as the first rule."""
    w = types.SimpleNamespace(log=[], clock=Clock(), egress=OLD, state=tmp_path / 'egress.state', capsys=capsys)
    w.ec2 = FakeEC2({('tcp', 22, 22, LAB + '/32'), ('tcp', 22, 22, OLD + '/32')}, w.log)
    w.hetzner = FakeHetzner([
        {'description': 'web', 'direction': 'in', 'protocol': 'tcp', 'port': '443', 'source_ips': ['0.0.0.0/0', '::/0'], 'destination_ips': []},
        {'description': None, 'direction': 'in', 'protocol': 'tcp', 'port': '22', 'source_ips': [LAB + '/32', OLD + '/32'], 'destination_ips': []}],
        w.log)
    w.ovh = FakeOVH(w.clock, w.log)
    for name, seqs in {'perf2bm': (1, 3, 4), 'perf3bm': (1, 3, 4), 'amd1bm': (1, 0, 2)}.items():
        for seq, source in zip(seqs, (OLD, LAB, AWS2)):
            w.ovh.add(name, seq, f'permit tcp {source}/32 eq 22')
        w.ovh.add(name, 19, 'deny tcp any eq 22')
    w.state.write_text(OLD + '\n')
    creds = tmp_path / 'aws-creds'
    creds.write_text(f'key: {AWS_KEY}\nsecret_access_key={AWS_SECRET}\n')
    conf = {'aws_security_group': 'sg-0test', 'aws_region': 'xx-test-1', 'hetzner_firewall': 4242, 'aws_creds_file': str(creds),
            'ovh_firewalls': OVH}
    files = {'/home/user/sec/ledger/egress.conf': json.dumps(conf), '/home/user/hetzner': f'hetzner {HZ_TOKEN}\n'}

    def fake_open(path, mode='r', *args, **kwargs):
        if str(path) in files and mode == 'r':
            return io.StringIO(files[str(path)])
        if not pathlib.Path(path).is_relative_to(tmp_path):
            raise Unexpected(f'file access to {path}')
        return open(path, mode, *args, **kwargs)

    def fake_urlopen(req, timeout=None):
        url = getattr(req, 'full_url', req)
        if url == 'https://api.ipify.org':
            return io.BytesIO(w.egress.encode())
        if not url.startswith('https://api.hetzner.cloud/'):
            raise Unexpected(f'a request to {url}')
        return w.hetzner.urlopen(req)

    def no_network(*args, **kwargs):
        raise Unexpected('network access')

    for owner, attr in ((socket, 'create_connection'), (socket, 'getaddrinfo'), (socket.socket, 'connect')):
        monkeypatch.setattr(owner, attr, no_network)
    monkeypatch.setattr(urllib.request, 'urlopen', fake_urlopen)
    monkeypatch.setattr(sys, 'path', list(sys.path))
    monkeypatch.setitem(sys.modules, 'boto3', types.SimpleNamespace(Session=w.ec2.session))
    monkeypatch.setitem(sys.modules, 'cloud', types.SimpleNamespace(ovh=w.ovh.ovh))
    spec = importlib.util.spec_from_file_location('egress_allow_under_test', MODULE)
    w.mod = importlib.util.module_from_spec(spec)
    w.mod.open = fake_open
    spec.loader.exec_module(w.mod)
    w.mod.STATE, w.clock.period = str(w.state), w.mod.PERIOD
    w.mod.time = types.SimpleNamespace(sleep=w.clock.sleep, monotonic=w.clock.monotonic, strftime=time.strftime, gmtime=time.gmtime)
    return w


def run(w):
    """main() until the clock stops it; returns what it printed, which must never hold a credential."""
    with pytest.raises(Stop):
        w.mod.main()
    captured = w.capsys.readouterr()
    printed = captured.out + captured.err
    assert not [s for s in (AWS_KEY, AWS_SECRET, HZ_TOKEN) if s in printed], 'a credential was printed'
    return printed


def ssh_rule(w):
    return next(r for r in w.hetzner.rules if (r['protocol'], r['port']) == ('tcp', '22'))


def snapshot(w):
    return copy.deepcopy((w.ec2.rules, w.hetzner.rules, w.ovh.fw))


def allowed(w):
    """The sources each target lets in on TCP 22."""
    return {'lab host': {c for p, low, high, c in w.ec2.rules if (p, low, high) == ('tcp', 22, 22)},
            'aws2': {c for r in w.hetzner.rules if (r['protocol'], r['port']) == ('tcp', '22') for c in r['source_ips']},
            **{name: {r['source'] for r in w.ovh.fw[name].values()
                      if (r['action'], r['protocol'], r['destinationPort']) == ('permit', 'tcp', 'eq 22')} for name in OVH}}


def rules_of(w):
    """Every rule of every target as a comparable tuple."""
    return ({('lab host', *r) for r in w.ec2.rules}
            | {('aws2', r['protocol'], r['port'], c) for r in w.hetzner.rules for c in r['source_ips']}
            | {(name, seq, r['action'], r['protocol'], r['source'], r['destinationPort']) for name in OVH for seq, r in w.ovh.fw[name].items()})
