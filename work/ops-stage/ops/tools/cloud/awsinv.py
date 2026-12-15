#!/usr/bin/env python3
"""Read-only AWS inventory: instances (all regions with instances), volumes, quotas hints. Never prints secrets."""
import boto3

def creds():
    parts = open('/home/user/aws').read().replace(':', ' ').replace('=', ' ').split()
    d = {}
    for i, p in enumerate(parts):
        if p.startswith('AKIA') or p.startswith('ASIA'):
            d['key'] = p
        if p == 'region' and i + 1 < len(parts):
            d['region'] = parts[i + 1]
    # the 40-char secret
    for p in parts:
        if len(p) == 40 and not p.startswith('AKIA'):
            d['secret'] = p
    return d

c = creds()
s = boto3.Session(aws_access_key_id=c['key'], aws_secret_access_key=c['secret'], region_name=c['region'])
ec2 = s.client('ec2')
regions = [r['RegionName'] for r in ec2.describe_regions()['Regions']]
for r in regions:
    e = s.client('ec2', region_name=r)
    try:
        res = e.describe_instances()
    except Exception as ex:
        continue
    for rv in res['Reservations']:
        for i in rv['Instances']:
            name = next((t['Value'] for t in i.get('Tags', []) if t['Key'] == 'Name'), '')
            vols = [m['Ebs']['VolumeId'] for m in i.get('BlockDeviceMappings', []) if 'Ebs' in m]
            print(r, i['InstanceId'], i['InstanceType'], i['State']['Name'], i.get('PublicIpAddress'), name, vols, i.get('LaunchTime'))
