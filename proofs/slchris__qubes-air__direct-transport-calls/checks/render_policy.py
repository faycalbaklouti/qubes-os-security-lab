#!/usr/bin/env python3
import sys
from pathlib import Path
import jinja2
import yaml

root = Path(sys.argv[1])
env = jinja2.Environment(loader=jinja2.ChoiceLoader([
    jinja2.DictLoader({'config.jinja': '{% set cfg = supplied %}'}),
    jinja2.FileSystemLoader(root / 'salt'),
]), undefined=jinja2.StrictUndefined)
cfg = {'remotevm': {'relay': 'relay', 'grpc': {'csr': {'enabled': True, 'allowed_callers': ['work'],
       'service_grants': [], 'desktop_grants': []}}}}
states = yaml.safe_load(env.get_template('mgmt/remotevm/grpc-policy.sls').render(supplied=cfg, grains={'nodename': 'dom0'}))
print(next(item['contents'] for item in states['grpc-csr-policy']['file.managed'] if 'contents' in item), end='')
