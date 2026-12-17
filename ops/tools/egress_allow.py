#!/usr/bin/env python3
"""Keep this workstation's VPN exit address allowed for SSH on the lab host (AWS security group) and the lane runner aws2
(Hetzner firewall). The exit rotated on 16 Dec ~02:26Z and both refused SSH, which cut every remote lane off from the models."""
import ipaddress
import json
import re
import sys
import time
import urllib.request

import boto3

# The firewall ids are lab identifiers, kept out of the public tracker; the encrypted secrets bundle carries this file.
CONF = json.load(open('/home/user/sec/ledger/egress.conf'))
AWS_SG, AWS_REGION, HZ_FIREWALL = CONF['aws_security_group'], CONF['aws_region'], CONF['hetzner_firewall']
STATE = '/home/user/sec/ledger/egress.state'
PERIOD = 120


def exit_address():
    return urllib.request.urlopen('https://api.ipify.org', timeout=15).read().decode().strip()


def masked(ip):
    return '.'.join(ip.split('.')[:3]) + '.x'


def allow_on_aws(ip):
    creds_path = CONF.get('aws_creds_file', '/home/user/aws7')
    creds = dict(re.findall(r"\b(key|secret_access_key|region)\s*[:=]\s*(\S+)", open(creds_path).read()))
    ec2 = boto3.Session(aws_access_key_id=creds['key'], aws_secret_access_key=creds['secret_access_key'],
                        region_name=AWS_REGION).client('ec2')
    group = ec2.describe_security_groups(GroupIds=[AWS_SG])['SecurityGroups'][0]
    ranges = [r['CidrIp'] for p in group['IpPermissions'] if p.get('FromPort') == 22 for r in p.get('IpRanges', [])]
    if any(ipaddress.ip_address(ip) in ipaddress.ip_network(c) for c in ranges):
        return False
    ec2.authorize_security_group_ingress(GroupId=AWS_SG, IpPermissions=[{'IpProtocol': 'tcp', 'FromPort': 22, 'ToPort': 22, 'IpRanges': [
        {'CidrIp': ip + '/32', 'Description': f'qubes-sec orchestrator {time.strftime("%Y-%m-%d", time.gmtime())}, egress IP rotated'}]}])
    return True


def allow_on_hetzner(ip):
    token = open('/home/user/hetzner').read().strip().split()[-1]

    def api(path, method='GET', body=None):
        req = urllib.request.Request('https://api.hetzner.cloud/v1' + path, method=method,
                                     data=json.dumps(body).encode() if body is not None else None,
                                     headers={'Authorization': 'Bearer ' + token, 'Content-Type': 'application/json'})
        with urllib.request.urlopen(req, timeout=30) as r:
            return json.load(r)
    rules = api(f'/firewalls/{HZ_FIREWALL}')['firewall']['rules']
    ssh_rules = [r for r in rules if r['direction'] == 'in' and r['protocol'] == 'tcp' and r.get('port') == '22']
    if len(ssh_rules) != 1:
        raise SystemExit(f'expected one SSH rule in Hetzner firewall {HZ_FIREWALL}, found {len(ssh_rules)}')
    if any(':' not in c and ipaddress.ip_address(ip) in ipaddress.ip_network(c) for c in ssh_rules[0]['source_ips']):
        return False
    ssh_rules[0]['source_ips'].append(ip + '/32')
    keep = [{k: r[k] for k in ('direction', 'protocol', 'port', 'source_ips', 'destination_ips', 'description') if r.get(k) is not None}
            for r in rules]
    api(f'/firewalls/{HZ_FIREWALL}/actions/set_rules', 'POST', {'rules': keep})
    return True


def main():
    last = open(STATE).read().strip() if __import__('os').path.exists(STATE) else ''
    while True:
        try:
            ip = exit_address()
            if ip != last:
                changed = [name for name, allow in (('lab host', allow_on_aws), ('aws2', allow_on_hetzner)) if allow(ip)]
                open(STATE, 'w').write(ip + '\n')
                last = ip
                print(f'EGRESS {masked(ip)} allowed' + (f'; added to {", ".join(changed)}' if changed else ' already'), flush=True)
        except Exception as err:
            print(f'EGRESS-ERROR {type(err).__name__}: {str(err)[:200]}', flush=True)
        time.sleep(PERIOD)


if __name__ == '__main__':
    sys.exit(main())
