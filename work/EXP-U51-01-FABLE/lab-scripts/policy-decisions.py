#!/usr/bin/python3
"""Print the qrexec policy decision for every Admin API service.

Usage: policy-decisions.py SOURCE DEST...
One line per service in 90-admin-default.policy and destination:
service, the include file the default policy routes it to, destination, decision.
"""
import re
import sys

from qrexec.exc import AccessDenied
from qrexec.policy.parser import FilePolicy, Request
from qrexec.utils import get_system_info

source, destinations = sys.argv[1], sys.argv[2:]
services = []
with open("/etc/qubes/policy.d/90-admin-default.policy") as default_policy:
    for line in default_policy:
        match = re.match(r"!include-service\s+(\S+)\s+\S+\s+include/(\S+)", line)
        if match:
            services.append(match.groups())

policy = FilePolicy()
system_info = get_system_info()
for service, include in services:
    for destination in destinations:
        request = Request(service, "+", source, destination, system_info=system_info)
        try:
            policy.evaluate(request)
            decision = "allow"
        except AccessDenied:
            decision = "deny"
        print(service, include, destination, decision)
