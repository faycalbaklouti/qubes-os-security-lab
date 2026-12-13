#!/usr/bin/python3
"""List the dom0 services the installed policy allows for a call relayed from
the RemoteVM a20-work-remote, using dom0's installed parser, policy files and
live system info. Rules of this lane's own test policy file are left out."""
import pathlib

from qrexec import exc, utils
from qrexec.policy import parser

info = utils.get_system_info()
policy = parser.FilePolicy(policy_path=pathlib.Path("/etc/qubes/policy.d"))
seen = set()
for rule in policy.rules:
    if rule.service is None or "30-adv20" in str(rule.filepath):
        continue
    key = (rule.service, rule.argument or "+")
    if key in seen:
        continue
    seen.add(key)
    for target in ("dom0", "@default"):
        try:
            request = parser.Request(
                key[0], key[1], "a20-relay", target,
                system_info=info, requested_source="a20-work-remote",
            )
            resolution = policy.evaluate(request)
        except (exc.AccessDenied, exc.RequestError):
            continue
        if isinstance(resolution, parser.AllowResolution) and parser.is_dom0(resolution.target):
            where = f"{pathlib.Path(str(resolution.rule.filepath)).name}:{resolution.rule.lineno}"
            print(f"  {key[0]}{'' if key[1] == '+' else key[1]} (call to {target}) allowed by {where}")
            break
