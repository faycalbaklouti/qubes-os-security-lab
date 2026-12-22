#!/usr/bin/env python3
"""Keep this workstation's VPN exit address allowed for SSH on the lab host and the lane runner aws2 (Hetzner firewall).
The exit rotated on 16 Dec ~02:26Z and both refused SSH, which cut every remote lane off from the models. The bare-metal
servers in ovh_firewalls (OVH network firewalls) get the same rule; the lab host is one of them when it runs at OVH, and
is reached through its AWS security group only when egress.conf names one in aws_security_group. A dynamic address is soon
someone else's, so when the exit changes, the new address is added and confirmed everywhere first, and only then is the
previous one from egress.state revoked."""
import functools
import ipaddress
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request

try:
    import boto3
except ImportError:
    boto3 = None

sys.path.insert(0, '/home/user/perf2/bm')
import cloud  # the signed OVH API client that infra-amd-hybrid-bm/ovh_fw.py uses

# The firewall ids are lab identifiers, kept out of the public tracker; the encrypted secrets bundle carries this file.
CONF = json.load(open('/home/user/sec/ledger/egress.conf'))
AWS_SG = CONF.get('aws_security_group')
AWS_REGION = CONF.get('aws_region') if AWS_SG else None
HZ_FIREWALL = CONF.get('hetzner_firewall')
OVH_FIREWALLS = CONF.get('ovh_firewalls')  # server name -> server IP; its OVH network firewall sits on that IP's /32 block
if AWS_SG and not callable(getattr(boto3, 'Session', None)):
    raise SystemExit('aws_security_group requires boto3')
if AWS_SG and not AWS_REGION:
    raise SystemExit('aws_security_group requires aws_region')
if not HZ_FIREWALL:
    raise SystemExit('hetzner_firewall is required')
if not isinstance(OVH_FIREWALLS, dict):
    raise SystemExit('ovh_firewalls must be a JSON object')
OVH_CRED = '/home/user/ovh3'
STATE = '/home/user/sec/ledger/egress.state'
PERIOD = 120


class NotApplied(Exception):
    """A rule change that didn't take effect or can't safely be made; main() reports it and revokes nothing."""


def exit_address():
    return str(ipaddress.IPv4Address(urllib.request.urlopen('https://api.ipify.org', timeout=15).read().decode().strip()))


def masked(ip):
    return '.'.join(ip.split('.')[:3]) + '.x'


def previous_address(last):
    """The address egress.state recorded, or None when it isn't exactly one IPv4 address: then nothing is revoked."""
    try:
        return str(ipaddress.IPv4Address(last))
    except ipaddress.AddressValueError:
        return None


def aws_ec2():
    creds_path = CONF.get('aws_creds_file', '/home/user/aws7')
    creds = dict(re.findall(r"\b(key|secret_access_key|region)\s*[:=]\s*(\S+)", open(creds_path).read()))
    return boto3.Session(aws_access_key_id=creds['key'], aws_secret_access_key=creds['secret_access_key'],
                         region_name=AWS_REGION).client('ec2')


def aws_ssh_ranges(ec2):
    group = ec2.describe_security_groups(GroupIds=[AWS_SG])['SecurityGroups'][0]
    return [r['CidrIp'] for p in group['IpPermissions'] if (p['IpProtocol'], p.get('FromPort'), p.get('ToPort')) == ('tcp', 22, 22)
            for r in p.get('IpRanges', [])]


def allow_on_aws(ip):
    ec2 = aws_ec2()
    if any(ipaddress.ip_address(ip) in ipaddress.ip_network(c) for c in aws_ssh_ranges(ec2)):
        return False
    ec2.authorize_security_group_ingress(GroupId=AWS_SG, IpPermissions=[{'IpProtocol': 'tcp', 'FromPort': 22, 'ToPort': 22, 'IpRanges': [
        {'CidrIp': ip + '/32', 'Description': f'qubes-sec orchestrator {time.strftime("%Y-%m-%d", time.gmtime())}, egress IP rotated'}]}])
    if ip + '/32' not in aws_ssh_ranges(ec2):
        raise NotApplied(f'the lab host security group lacks {masked(ip)}/32 after adding it')
    return True


def revoke_on_aws(ip):
    ec2 = aws_ec2()
    if ip + '/32' not in aws_ssh_ranges(ec2):
        return False
    ec2.revoke_security_group_ingress(GroupId=AWS_SG, IpPermissions=[
        {'IpProtocol': 'tcp', 'FromPort': 22, 'ToPort': 22, 'IpRanges': [{'CidrIp': ip + '/32'}]}])
    return True


def hetzner(path, method='GET', body=None):
    token = open('/home/user/hetzner').read().strip().split()[-1]
    req = urllib.request.Request('https://api.hetzner.cloud/v1' + path, method=method,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 headers={'Authorization': 'Bearer ' + token, 'Content-Type': 'application/json'})
    with urllib.request.urlopen(req, timeout=30) as r:
        return json.load(r)


def hetzner_rules():
    """The aws2 firewall's rules and the one SSH rule among them; set_hetzner_rules() writes edits of either back."""
    rules = hetzner(f'/firewalls/{HZ_FIREWALL}')['firewall']['rules']
    ssh_rules = [r for r in rules if r['direction'] == 'in' and r['protocol'] == 'tcp' and r.get('port') == '22']
    if len(ssh_rules) != 1:
        raise SystemExit(f'expected one SSH rule in Hetzner firewall {HZ_FIREWALL}, found {len(ssh_rules)}')
    return rules, ssh_rules[0]


def set_hetzner_rules(rules):
    keep = [{k: r[k] for k in ('direction', 'protocol', 'port', 'source_ips', 'destination_ips', 'description') if r.get(k) is not None}
            for r in rules]
    hetzner(f'/firewalls/{HZ_FIREWALL}/actions/set_rules', 'POST', {'rules': keep})


def allow_on_hetzner(ip):
    rules, ssh = hetzner_rules()
    if any(':' not in c and ipaddress.ip_address(ip) in ipaddress.ip_network(c) for c in ssh['source_ips']):
        return False
    ssh['source_ips'].append(ip + '/32')
    set_hetzner_rules(rules)
    if ip + '/32' not in hetzner_rules()[1]['source_ips']:
        raise NotApplied(f'the aws2 firewall lacks {masked(ip)}/32 after adding it')
    return True


def revoke_on_hetzner(ip):
    rules, ssh = hetzner_rules()
    if ip + '/32' not in ssh['source_ips']:
        return False
    ssh['source_ips'] = [c for c in ssh['source_ips'] if c != ip + '/32']
    set_hetzner_rules(rules)
    return True


def ovh(method, path, body=None):
    status, data = cloud.ovh(method, path, body, cred=OVH_CRED)
    if status != 200:
        raise NotApplied(f'OVH {method} {path} -> HTTP {status}: {str(data)[:200]}')
    return data


def ovh_rules(server):
    """The rule path of the server's OVH network firewall, and its rules by sequence number."""
    ip = OVH_FIREWALLS[server]
    path = f'/ip/{urllib.parse.quote(ip + "/32", safe="")}/firewall/{ip}/rule'
    return path, {seq: ovh('GET', f'{path}/{seq}') for seq in ovh('GET', path)}


def ovh_ssh(rule, ip):
    """A plain permit for exactly ip/32 on TCP 22, with no source port, TCP option or fragment match narrowing it."""
    return ((rule['action'], rule['protocol'], rule['destinationPort'], rule['source'], rule['sourcePort'], rule['tcpOption'],
             rule['fragments']) == ('permit', 'tcp', 'eq 22', ip + '/32', None, None, False))


def ovh_wait(path, gone=False):
    """OVH applies rule changes asynchronously: poll until the rule is ok, or gone after a delete, for 5 minutes at most.
    A refused call, or a rule that disappears or starts being removed while it should become ok, fails at once."""
    deadline = time.monotonic() + 300
    while True:
        status, rule = cloud.ovh('GET', path, cred=OVH_CRED)
        state = rule.get('state') if status == 200 and isinstance(rule, dict) else None
        if (status == 404) if gone else (state == 'ok'):
            return
        if status in (401, 403) or not gone and (status == 404 or state == 'removalPending'):
            raise NotApplied(f'OVH {path} -> HTTP {status}, state {state}, while waiting for it to be {"gone" if gone else "ok"}')
        if time.monotonic() + 5 > deadline:
            raise NotApplied(f'OVH {path} is still not {"gone" if gone else "ok"} after 5 minutes')
        time.sleep(5)


def allow_on_ovh(server, ip):
    path, rules = ovh_rules(server)
    mine = [seq for seq, r in rules.items() if ovh_ssh(r, ip) and r['state'] != 'removalPending']
    added = not mine
    if added:
        mine = [min(set(range(20)) - set(rules), default=20)]  # OVH has sequences 0 to 19 and applies the first matching rule
    first_deny = min((seq for seq, r in rules.items() if r['action'] == 'deny'), default=20)
    mine = [seq for seq in mine if seq < first_deny]
    if not mine:
        raise NotApplied(f'OVH {server}: no permit for {masked(ip)}/32 can sit ahead of the first deny rule')
    if added:
        ovh('POST', path, {'action': 'permit', 'protocol': 'tcp', 'source': ip + '/32', 'destinationPort': 22, 'sequence': mine[0]})
    for seq in mine:
        ovh_wait(f'{path}/{seq}')
    return added


def revoke_on_ovh(server, ip):
    path, rules = ovh_rules(server)
    old = [seq for seq, r in rules.items() if ovh_ssh(r, ip)]
    for seq in old:
        if rules[seq]['state'] == 'creationPending':
            ovh_wait(f'{path}/{seq}')  # a rule still being created is left to settle before it is deleted
        if rules[seq]['state'] != 'removalPending':
            ovh('DELETE', f'{path}/{seq}')
    for seq in old:
        ovh_wait(f'{path}/{seq}', gone=True)
    return bool(old)


targets = []
if AWS_SG:
    targets.append(('lab host', allow_on_aws, revoke_on_aws))
targets.append(('aws2', allow_on_hetzner, revoke_on_hetzner))
for server in OVH_FIREWALLS:
    targets.append((server, functools.partial(allow_on_ovh, server), functools.partial(revoke_on_ovh, server)))


def main():
    if not targets:
        raise SystemExit('no firewall targets configured')
    last = open(STATE).read().strip() if os.path.exists(STATE) else ''
    confirmed = False  # True once every target has been seen to allow the address egress.state records
    while True:
        try:
            ip = exit_address()
            if ip != last or not confirmed:
                # Every target confirms ip before any revoke runs. An error anywhere leaves egress.state, last and confirmed
                # as they are, so the next round redoes every add, even when the address went back to the recorded one.
                confirmed = False
                changed = [name for name, allow, _ in targets if allow(ip)]
                prev = previous_address(last)
                revoked = [name for name, _, revoke in targets if revoke(prev)] if prev and prev != ip else []
                with open(STATE + '.tmp', 'w') as f:
                    f.write(ip + '\n')
                os.replace(STATE + '.tmp', STATE)
                last, confirmed = ip, True
                print(f'EGRESS {masked(ip)} allowed' + (f'; added to {", ".join(changed)}' if changed else ' already')
                      + (f'; {masked(prev)} revoked on {", ".join(revoked)}' if revoked else '')
                      + ('' if prev else '; egress.state held no previous address, nothing revoked'), flush=True)
        except Exception as err:
            print(f'EGRESS-ERROR {type(err).__name__}: {str(err)[:200]}', flush=True)
        time.sleep(PERIOD)


if __name__ == '__main__':
    sys.exit(main())
