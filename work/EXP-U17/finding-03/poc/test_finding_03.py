import sys
import jinja2
import yaml
import pytest

sys.path.insert(0, "/srv/qubes-lab/runs/completion-20261212/EXP-U17/src/qubes-core-qrexec")
from qrexec.exc import AccessDenied
from qrexec.policy.parser import StringPolicy, Request

SLS_PATH = "/srv/qubes-lab/runs/completion-20261212/EXP-U17/src/qubes-mgmt-salt-dom0-virtual-machines/qvm/sys-gui-gpu.sls"

SYSTEM_INFO = {
    "domains": {
        "dom0": {"tags": [], "type": "AdminVM", "template_for_dispvms": False, "default_dispvm": None, "power_state": "Running", "icon": "adminvm-black", "label": "black", "guivm": None, "uuid": "00000000-0000-0000-0000-000000000000", "name": "dom0"},
        "sys-usb": {"tags": ["guivm-sys-gui-gpu"], "type": "AppVM", "template_for_dispvms": False, "default_dispvm": None, "power_state": "Running", "icon": "appvm-red", "label": "red", "guivm": "sys-gui-gpu", "uuid": "11111111-1111-1111-1111-111111111111", "name": "sys-usb"},
        "sys-gui-gpu": {"tags": [], "type": "AppVM", "template_for_dispvms": False, "default_dispvm": None, "power_state": "Running", "icon": "appvm-black", "label": "black", "guivm": None, "uuid": "22222222-2222-2222-2222-222222222222", "name": "sys-gui-gpu"},
    }
}

def render_45_policy(pillars=None):
    pillars = pillars or {}
    def pillar_get(key, default=None):
        return pillars.get(key, default)
    env = jinja2.Environment()
    with open(SLS_PATH) as f:
        raw = f.read()
    cut = raw.split("{% from \"qvm/template.jinja\"")[0] + "\n" + raw.split("{%- endload %}")[1].split("{{ load(defaults) }}")[0]
    tpl = env.from_string(cut)
    rendered = tpl.render(salt={"pillar.get": pillar_get})
    data = yaml.safe_load(rendered)
    return data["sys-usb-input-proxy"]["file.managed"][1]["contents"]

def test_sys_gui_gpu_ask_policy_forbids_dom0_target():
    pol_45 = render_45_policy({"qvm:sys-usb:mouse-action": "ask", "qvm:sys-usb:keyboard-action": "ask"})
    pol_50 = "qubes.InputMouse * sys-usb dom0 ask default_target=dom0\nqubes.InputKeyboard * sys-usb dom0 deny\n"
    policy = StringPolicy(policy=pol_45 + "\n" + pol_50)

    for svc in ("qubes.InputMouse", "qubes.InputKeyboard"):
        req = Request(svc, "+", "sys-usb", "dom0", system_info=SYSTEM_INFO)
        res = policy.evaluate(req)
        assert list(res.targets_for_ask) == ["sys-gui-gpu"], (
            f"{svc} ask targets still include dom0: {res.targets_for_ask}"
        )
        assert res.default_target == "sys-gui-gpu"
        with pytest.raises(AccessDenied):
            res.handle_user_response(True, "dom0")
        allow_res = res.handle_user_response(True, "sys-gui-gpu")
        assert allow_res.target == "sys-gui-gpu"
