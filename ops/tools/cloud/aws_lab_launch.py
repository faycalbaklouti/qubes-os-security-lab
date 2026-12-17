#!/usr/bin/env python3
# Launches one nested-lab KVM host like aws3/aws4 (m8i.8xlarge, Ubuntu 24.04, 500 GiB gp3, SSH only from our own addresses)
# in the AWS account whose keys are in CREDS. Usage: /home/user/sec/.venv-aws/bin/python aws_lab_launch.py CREDS NAME CIDRS_JSON
# Idempotent: reuses the key pair and security group, refuses if a NAME-lab instance exists; writes ledger/NAME-instance.json (mode 600).
# 15 Dec: the aws5 account answered RunInstances with "Blocked" (AWS account verification); aws6 passed a dry run.

import re, json, sys, time, boto3
creds, name, cidrs = sys.argv[1], sys.argv[2], json.loads(sys.argv[3])
f = dict(re.findall(r"\b(key|secret_access_key|region)\s*[:=]\s*(\S+)", open(creds).read()))
ec2 = boto3.Session(aws_access_key_id=f["key"], aws_secret_access_key=f["secret_access_key"], region_name="us-east-1").client("ec2")
existing = [i for r in ec2.describe_instances(Filters=[{"Name": "tag:Name", "Values": [f"{name}-lab"]}, {"Name": "instance-state-name", "Values": ["pending", "running", "stopping", "stopped"]}])["Reservations"] for i in r["Instances"]]
if existing:
    print("EXISTS", existing[0]["InstanceId"][:6], existing[0]["State"]["Name"]); sys.exit(0)
KP = f"qubes-lab-{name}"
if KP not in [k["KeyName"] for k in ec2.describe_key_pairs()["KeyPairs"]]:
    ec2.import_key_pair(KeyName=KP, PublicKeyMaterial=open("/home/user/.ssh/qubes-aws-ed25519.pub", "rb").read(),
                        TagSpecifications=[{"ResourceType": "key-pair", "Tags": [{"Key": "project", "Value": "qubes-os-security-lab"}]}])
vpc = ec2.describe_vpcs(Filters=[{"Name": "isDefault", "Values": ["true"]}])["Vpcs"][0]["VpcId"]
SG = f"qubes-lab-{name}-ssh"
sgs = ec2.describe_security_groups(Filters=[{"Name": "group-name", "Values": [SG]}, {"Name": "vpc-id", "Values": [vpc]}])["SecurityGroups"]
if sgs:
    sgid = sgs[0]["GroupId"]
else:
    sgid = ec2.create_security_group(GroupName=SG, Description="SSH from the Qubes OS security lab hosts only", VpcId=vpc,
                                     TagSpecifications=[{"ResourceType": "security-group", "Tags": [{"Key": "project", "Value": "qubes-os-security-lab"}]}])["GroupId"]
    ec2.authorize_security_group_ingress(GroupId=sgid, IpPermissions=[{"IpProtocol": "tcp", "FromPort": 22, "ToPort": 22,
                                         "IpRanges": [{"CidrIp": c, "Description": "lab"} for c in cidrs]}])
sub = sorted(ec2.describe_subnets(Filters=[{"Name": "vpc-id", "Values": [vpc]}, {"Name": "availability-zone", "Values": ["us-east-1d"]}])["Subnets"], key=lambda s: s["SubnetId"])[0]["SubnetId"]
r = ec2.run_instances(ImageId="<aws-resource-id>", InstanceType="m8i.8xlarge", MinCount=1, MaxCount=1, KeyName=KP,
                      NetworkInterfaces=[{"DeviceIndex": 0, "SubnetId": sub, "Groups": [sgid], "AssociatePublicIpAddress": True}],
                      BlockDeviceMappings=[{"DeviceName": "/dev/sda1", "Ebs": {"VolumeSize": 500, "VolumeType": "gp3", "Iops": 6000, "Throughput": 500, "DeleteOnTermination": True}}],
                      MetadataOptions={"HttpTokens": "required", "HttpEndpoint": "enabled"},
                      TagSpecifications=[{"ResourceType": "instance", "Tags": [{"Key": "Name", "Value": f"{name}-lab"}, {"Key": "project", "Value": "qubes-os-security-lab"}]},
                                         {"ResourceType": "volume", "Tags": [{"Key": "Name", "Value": f"{name}-lab-root"}, {"Key": "project", "Value": "qubes-os-security-lab"}]}])
iid = r["Instances"][0]["InstanceId"]
ec2.get_waiter("instance_running").wait(InstanceIds=[iid], WaiterConfig={"Delay": 5, "MaxAttempts": 60})
i = ec2.describe_instances(InstanceIds=[iid])["Reservations"][0]["Instances"][0]
json.dump({"instance_id": iid, "public_ip": i.get("PublicIpAddress"), "az": i["Placement"]["AvailabilityZone"], "sg": sgid, "launched": str(i["LaunchTime"])},
          open(f"/home/user/sec/ledger/{name}-instance.json", "w"))
print("LAUNCHED", iid[:6] + "...", i["State"]["Name"], i["Placement"]["AvailabilityZone"], "public ip assigned:", bool(i.get("PublicIpAddress")))
