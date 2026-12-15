import pathlib, sys
from qrexec.exc import AccessDenied
from qrexec.policy.parser import FilePolicy, Request
from qrexec.utils import get_system_info

path, source, target = sys.argv[1:4]
service = sys.argv[4] if len(sys.argv) > 4 else "qubes.GpgImportKey"
policy = FilePolicy(policy_path=pathlib.Path(path)) if path != "-" else FilePolicy()
request = Request(service, "+", source, target, system_info=get_system_info())
try:
    res = policy.evaluate(request)
except AccessDenied as err:
    print(f"{service} {source} -> {target}: AccessDenied ({err})")
    sys.exit(0)
rule = res.rule
print(f"{service} {source} -> {target}: {type(res).__name__}"
      f" target={getattr(res, 'target', None)}"
      f" targets_for_ask={list(getattr(res, 'targets_for_ask', []) or []) or None}"
      f" default_target={getattr(res, 'default_target', None)}")
print(f"  matched {rule.filepath}:{rule.lineno}: {rule}")
