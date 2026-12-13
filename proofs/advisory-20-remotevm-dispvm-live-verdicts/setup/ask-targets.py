#!/usr/bin/python3
"""Print the targets an ask rule would offer, using dom0's installed policy
parser, the installed policy files and the live system info from qubesd."""
import pathlib

from qrexec import utils
from qrexec.policy import parser

info = utils.get_system_info()
policy = parser.FilePolicy(policy_path=pathlib.Path("/etc/qubes/policy.d"))
CASES = [
    ("test.Where", "+h0204b1", "a20-work", "a20-vault"),
    ("test.Where", "+h0204b2", "a20-work", "a20-vault"),
    ("test.WhoAmI", "+h0204b3", "a20-work", "a20-vault"),
]
for service, argument, source, target in CASES:
    request = parser.Request(service, argument, source, target, system_info=info)
    resolution = policy.evaluate(request)
    offered = sorted(resolution.targets_for_ask)
    marks = [t for t in offered if t in ("dom0", "@dispvm:a20-dvm")]
    lab = [t for t in offered if t.startswith(("a20-", "air-", "@dispvm:a20"))]
    print(f"  {service}{argument} {source} -> {target}: {type(resolution).__name__}")
    print(f"    offered: {len(offered)} targets; this lab's qubes among them: {' '.join(lab)}")
    print(f"    dom0 and @dispvm:a20-dvm among the offered targets: {marks or 'none'}")
