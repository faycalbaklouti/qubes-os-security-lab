
import sys, tempfile, copy
from pathlib import Path
sys.path.insert(0, sys.argv[1])
from qrexec.policy import parser
from qrexec.exc import AccessDenied
import importlib.util
spec = importlib.util.spec_from_file_location("tp", sys.argv[1] + "/qrexec/tests/policy/parser.py")

# system_info modelled on the repo's own test data (qrexec/tests/policy/parser.py _SYSTEM_INFO)
src = Path(sys.argv[1] + "/qrexec/tests/policy/parser.py").read_text()
start = src.index("_SYSTEM_INFO = {")
end = src.index("\n}\n", start) + 3
ns = {}
exec(src[start:end], ns)
base = ns["_SYSTEM_INFO"]
dom = base["domains"]
tmpl = copy.deepcopy(dom["test-vm1"])
for name in ("sys-usb", "sys-gui-gpu"):
    d = copy.deepcopy(tmpl)
    d["name"] = name
    d["uuid"] = ("a" if name == "sys-usb" else "b") * 8 + "-0000-0000-0000-000000000000"
    d["tags"] = []
    d["guivm"] = "sys-gui-gpu"
    dom[name] = d
print("fields per domain in the test data:", sorted(tmpl.keys()))
try:
    from qrexec.tests.policy.parser import SYSTEM_INFO  # noqa: F401
except Exception:
    pass
# the tests post-process _SYSTEM_INFO; do the same if a helper exists
info = base
for k in list(dom):
    dom[k].setdefault("name", k)
if hasattr(parser, "FullSystemInfo"):
    pass
try:
    from qrexec.utils import sanitize_system_info  # may not exist
except Exception:
    sanitize_system_info = None

OLD = "ask user=root default_target=sys-gui-gpu"
NEW = "ask user=root target=sys-gui-gpu default_target=sys-gui-gpu"


def render(action_mouse, action_kbd):
    return (
        "qubes.InputMouse * sys-usb dom0 %s\n"
        "qubes.InputMouse * sys-usb sys-gui-gpu %s\n"
        "qubes.InputKeyboard * sys-usb dom0 %s\n"
        "qubes.InputKeyboard * sys-usb sys-gui-gpu %s\n"
        "# not configurable by this state\n"
        "qubes.InputTablet * sys-usb dom0 deny\n"
    ) % (action_mouse, action_mouse, action_kbd, action_kbd)


def run(label, action):
    with tempfile.TemporaryDirectory() as d:
        p = Path(d)
        (p / "45-sys-gui-gpu.policy").write_text(render(action, action))
        # what qvm.sys-usb writes, and the stock default deny
        (p / "50-config-input.policy").write_text(
            "qubes.InputMouse * sys-usb dom0 ask default_target=dom0\n"
            "qubes.InputKeyboard * sys-usb dom0 deny\n"
            "qubes.InputTablet * sys-usb dom0 deny\n")
        (p / "90-default.policy").write_text(
            "qubes.InputMouse * @anyvm @anyvm deny\n"
            "qubes.InputKeyboard * @anyvm @anyvm deny\n"
            "qubes.InputTablet * @anyvm @anyvm deny\n")
        policy = parser.FilePolicy(policy_path=p)
        for service in ("qubes.InputMouse", "qubes.InputKeyboard"):
            for target in ("dom0", "sys-gui-gpu"):
                req = parser.Request(service, "+", "sys-usb", target, system_info=info)
                res = policy.evaluate(req)
                line = "%s | %s sys-usb -> %s : %s targets_for_ask=%s default=%s user=%s" % (
                    label, service, target, type(res).__name__,
                    sorted(res.targets_for_ask), res.default_target, res.user)
                outcome = []
                for choice in ("dom0", "sys-gui-gpu"):
                    try:
                        a = res.handle_user_response(True, choice)
                        outcome.append("answer allow:%s -> %s target=%s user=%s" % (
                            choice, type(a).__name__, a.target, a.user))
                    except AccessDenied as e:
                        outcome.append("answer allow:%s -> AccessDenied: %s" % (choice, e))
                print(line)
                for o in outcome:
                    print("      " + o)


run("BEFORE", OLD)
run("AFTER ", NEW)
