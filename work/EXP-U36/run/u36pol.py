import pathlib
from qrexec.policy import parser
from qrexec import utils as qutils


def poleval(source, target, service, arg="+"):
    policy = parser.FilePolicy(policy_path=pathlib.Path("/etc/qubes/policy.d"))
    system_info = qutils.get_system_info()
    req = parser.Request(service, arg, source, target, system_info=system_info)
    try:
        res = policy.evaluate(req)
    except parser.AccessDenied as e:
        return "deny (%s)" % e
    if isinstance(res, parser.AllowResolution):
        return "allow target=%s rule=%s:%s" % (res.target, res.rule.filepath.name, res.rule.lineno)
    if isinstance(res, parser.AskResolution):
        return "ask targets=%s default=%s rule=%s:%s" % (sorted(res.targets_for_ask), res.default_target, res.rule.filepath.name, res.rule.lineno)
    return repr(res)
