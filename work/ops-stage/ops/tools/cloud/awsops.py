#!/usr/bin/env python3
"""Small AWS helper for the Qubes lab (us-west-2). Never prints secrets.

Usage:
  awsops.py describe <instance-id>
  awsops.py grow-volume <volume-id> <size-gb>
  awsops.py volume-mod <volume-id>
  awsops.py launch-e2e <source-instance-id> <instance-type> <root-gb> <name>
  awsops.py status <instance-id>
"""
import json
import sys

import boto3

PROTECTED = {"<aws-instance-id>"}  # user rule: never touch


def session():
    parts = open('/home/user/aws').read().replace(':', ' ').replace('=', ' ').split()
    key = next(p for p in parts if p.startswith(('AKIA', 'ASIA')))
    secret = next(p for p in parts if len(p) == 40 and not p.startswith(('AKIA', 'ASIA')))
    region = parts[parts.index('region') + 1] if 'region' in parts else 'us-west-2'
    return boto3.Session(aws_access_key_id=key, aws_secret_access_key=secret, region_name=region)


def main():
    s = session()
    ec2 = s.client('ec2')
    cmd = sys.argv[1]
    if cmd == 'describe':
        iid = sys.argv[2]
        assert iid not in PROTECTED
        i = ec2.describe_instances(InstanceIds=[iid])['Reservations'][0]['Instances'][0]
        out = {k: i.get(k) for k in ('InstanceType', 'SubnetId', 'VpcId', 'KeyName', 'ImageId', 'PrivateIpAddress', 'PublicIpAddress')}
        out['AZ'] = i['Placement']['AvailabilityZone']
        out['SecurityGroups'] = i['SecurityGroups']
        out['IamInstanceProfile'] = i.get('IamInstanceProfile')
        out['BlockDeviceMappings'] = [(m['DeviceName'], m['Ebs']['VolumeId']) for m in i['BlockDeviceMappings']]
        vols = ec2.describe_volumes(VolumeIds=[m['Ebs']['VolumeId'] for m in i['BlockDeviceMappings']])['Volumes']
        out['Volumes'] = [(v['VolumeId'], v['Size'], v['VolumeType'], v.get('Iops'), v.get('Throughput')) for v in vols]
        print(json.dumps(out, indent=1, default=str))
    elif cmd == 'grow-volume':
        vid, size = sys.argv[2], int(sys.argv[3])
        r = ec2.modify_volume(VolumeId=vid, Size=size)
        print(json.dumps(r['VolumeModification'], default=str))
    elif cmd == 'volume-mod':
        r = ec2.describe_volumes_modifications(VolumeIds=[sys.argv[2]])
        print(json.dumps(r['VolumesModifications'], default=str))
    elif cmd == 'quota-increase':
        region, code, value = sys.argv[2], sys.argv[3], float(sys.argv[4])
        sq = s.client('service-quotas', region_name=region)
        r = sq.request_service_quota_increase(ServiceCode='ec2', QuotaCode=code, DesiredValue=value)
        print(json.dumps({k: r['RequestedQuota'].get(k) for k in ('Id', 'Status', 'DesiredValue', 'QuotaName')}, default=str))
    elif cmd in ('launch-e2e', 'launch-e2e-spot'):
        src, itype, root_gb, name = sys.argv[2], sys.argv[3], int(sys.argv[4]), sys.argv[5]
        assert src not in PROTECTED
        i = ec2.describe_instances(InstanceIds=[src])['Reservations'][0]['Instances'][0]
        img = ec2.describe_images(ImageIds=[i['ImageId']])['Images'][0]
        root_dev = img['RootDeviceName']
        extra = {}
        if cmd == 'launch-e2e-spot':
            extra['InstanceMarketOptions'] = {'MarketType': 'spot', 'SpotOptions': {'SpotInstanceType': 'one-time', 'InstanceInterruptionBehavior': 'terminate'}}
        r = ec2.run_instances(
            **extra,
            ImageId=i['ImageId'], InstanceType=itype, MinCount=1, MaxCount=1,
            KeyName=i['KeyName'], SubnetId=i['SubnetId'],
            SecurityGroupIds=[g['GroupId'] for g in i['SecurityGroups']],
            BlockDeviceMappings=[{'DeviceName': root_dev, 'Ebs': {'VolumeSize': root_gb, 'VolumeType': 'gp3', 'Iops': 6000, 'Throughput': 500, 'DeleteOnTermination': True}}],
            TagSpecifications=[{'ResourceType': 'instance', 'Tags': [{'Key': 'Name', 'Value': name}, {'Key': 'purpose', 'Value': 'qubes-lab-e2e'}]}],
            MetadataOptions={'HttpTokens': 'required'},
            CpuOptions={'NestedVirtualization': 'enabled'},
        )
        ni = r['Instances'][0]
        print(json.dumps({'InstanceId': ni['InstanceId'], 'State': ni['State']['Name'], 'ImageId': i['ImageId'], 'Type': itype}, default=str))
    elif cmd == 'terminate-e2e':
        iid = sys.argv[2]
        assert iid not in PROTECTED
        i = ec2.describe_instances(InstanceIds=[iid])['Reservations'][0]['Instances'][0]
        tags = {t['Key']: t['Value'] for t in i.get('Tags', [])}
        assert tags.get('purpose') == 'qubes-lab-e2e', 'refusing: not an e2e instance created by this tool'
        print(json.dumps(ec2.terminate_instances(InstanceIds=[iid])['TerminatingInstances'], default=str))
    elif cmd == 'status':
        i = ec2.describe_instances(InstanceIds=[sys.argv[2]])['Reservations'][0]['Instances'][0]
        print(json.dumps({'State': i['State']['Name'], 'PublicIp': i.get('PublicIpAddress'), 'PrivateIp': i.get('PrivateIpAddress'), 'Type': i['InstanceType']}, default=str))
    else:
        raise SystemExit('unknown command')


if __name__ == '__main__':
    main()
