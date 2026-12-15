#!/usr/bin/python3
"""EXP-U28-ver: ask the installed qrexec policy code how it decides a request. Nothing is executed.
Policy is loaded the way qrexec-policy-daemon loads it (PolicyCache default paths).
usage: pol.py 'service+arg source target' ..."""
import pathlib, sys
from qrexec import utils
from qrexec.policy import parser
from qrexec.exc import AccessDenied

class Ask(parser.AskResolution):
    async def execute(self):
        pass

class Allow(parser.AllowResolution):
    async def execute(self):
        pass

policy = parser.FilePolicy(policy_path=[parser.RUNTIME_POLICY_PATH, parser.POLICYPATH])
info = utils.get_system_info()
for spec in sys.argv[1:]:
    call, source, target = spec.split()
    service, _, arg = call.partition('+')
    label = '%s+%s  %s -> %s' % (service, arg, source, target)
    try:
        req = parser.Request(service, '+' + arg, source, target, system_info=info,
                             allow_resolution_type=Allow, ask_resolution_type=Ask)
        res = policy.evaluate(req)
        where = '%s:%s' % (res.rule.filepath, res.rule.lineno)
        if isinstance(res, parser.AskResolution):
            print('%-58s ASK    choices=%s  [%s]' % (label, ','.join(sorted(res.targets_for_ask)), where))
        else:
            print('%-58s ALLOW  target=%s  [%s]' % (label, res.target, where))
    except AccessDenied as e:
        print('%-58s DENY   (%s)' % (label, e))
