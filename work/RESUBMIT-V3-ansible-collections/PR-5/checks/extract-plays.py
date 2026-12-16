#!/usr/bin/env python3
"""Print a playbook made of two plays copied unchanged from a checkout: the
policy-writing play of playbooks/split_gpg.yml and the dom0 policy check of
tests/verify-split-gpg.yml. The other plays need real qubes, so they are left out."""
import sys

import yaml

PLAYS = [
    ("playbooks/split_gpg.yml", "Install split-GPG RPC policy"),
    ("tests/verify-split-gpg.yml", "Verify split-GPG dom0 policy"),
]

tree = sys.argv[1]
out = []
for path, name in PLAYS:
    with open(f"{tree}/{path}") as fh:
        plays = [p for p in yaml.safe_load(fh) if p.get("name") == name]
    if len(plays) != 1:
        sys.exit(f"{path}: expected one play named {name!r}, found {len(plays)}")
    out += plays
yaml.safe_dump(out, sys.stdout, sort_keys=False, width=1000)
