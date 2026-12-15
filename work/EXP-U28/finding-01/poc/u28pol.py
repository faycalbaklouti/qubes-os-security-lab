#!/usr/bin/python3
"""EXP-U28: evaluate qrexec requests against the live dom0 policy with the real
qrexec policy engine (qrexec.policy.parser.FilePolicy, same as qrexec-policy-daemon).
Read-only: nothing is executed.  Usage: u28pol.py 'service +arg source target' ..."""
import pathlib, sys
from qrexec import utils
from qrexec.policy import parser
from qrexec.exc import AccessDenied

class JAsk(parser.AskResolution):
    async def execute(self):
        pass

class JAllow(parser.AllowResolution):
    async def execute(self):
        pass

policy = parser.FilePolicy(policy_path=pathlib.Path("/etc/qubes/policy.d"))
info = utils.get_system_info()
for spec in sys.argv[1:]:
    service, arg, source, target = spec.split()
    arg = "" if arg == "+" else arg.lstrip("+")
    label = "%s+%s %s -> %s" % (service, arg, source, target)
    try:
        req = parser.Request(service, "+" + arg, source, target, system_info=info,
                             allow_resolution_type=JAllow, ask_resolution_type=JAsk)
        res = policy.evaluate(req)
        rule = res.rule
        where = "%s:%s" % (rule.filepath, rule.lineno)
        if isinstance(res, parser.AllowResolution):
            print("%-62s ALLOW target=%s   [%s]" % (label, res.target, where))
        else:
            print("%-62s ASK default_target=%s choices=%s   [%s]" % (label, res.default_target, ",".join(sorted(res.targets_for_ask)), where))
    except AccessDenied as e:
        print("%-62s DENY (%s)" % (label, e))
