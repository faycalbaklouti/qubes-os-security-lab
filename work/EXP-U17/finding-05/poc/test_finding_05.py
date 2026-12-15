import asyncio
import logging
from qrexec.policy.parser import StringPolicy
from qrexec.tools import qrexec_policy_exec

class DummyCache:
    def __init__(self, pol):
        self._pol = pol
    def get_policy(self):
        return self._pol

SYSTEM_INFO = {
    "domains": {
        "dom0": {"tags": [], "type": "AdminVM", "template_for_dispvms": False, "default_dispvm": None, "power_state": "Running", "icon": "adminvm-black", "label": "black", "guivm": None, "uuid": "00000000-0000-0000-0000-000000000000", "name": "dom0"},
        "anon-whonix": {"tags": ["anon-vm"], "type": "AppVM", "template_for_dispvms": False, "default_dispvm": "whonix-workstation-18-dvm", "power_state": "Running", "icon": "appvm-red", "label": "red", "guivm": "dom0", "uuid": "11111111-1111-1111-1111-111111111111", "name": "anon-whonix"},
        "whonix-workstation-18-dvm": {"tags": ["anon-vm"], "type": "AppVM", "template_for_dispvms": True, "default_dispvm": "whonix-workstation-18-dvm", "power_state": "Halted", "icon": "appvm-red", "label": "red", "guivm": "dom0", "uuid": "22222222-2222-2222-2222-222222222222", "name": "whonix-workstation-18-dvm"},
        "uuid:22222222-2222-2222-2222-222222222222": {"tags": ["anon-vm"], "type": "AppVM", "template_for_dispvms": True, "default_dispvm": "whonix-workstation-18-dvm", "power_state": "Halted", "icon": "appvm-red", "label": "red", "guivm": "dom0", "uuid": "22222222-2222-2222-2222-222222222222", "name": "whonix-workstation-18-dvm"},
        "work": {"tags": [], "type": "AppVM", "template_for_dispvms": False, "default_dispvm": "whonix-workstation-18-dvm", "power_state": "Running", "icon": "appvm-blue", "label": "blue", "guivm": "dom0", "uuid": "33333333-3333-3333-3333-333333333333", "name": "work"},
        "uuid:33333333-3333-3333-3333-333333333333": {"tags": [], "type": "AppVM", "template_for_dispvms": False, "default_dispvm": "whonix-workstation-18-dvm", "power_state": "Running", "icon": "appvm-blue", "label": "blue", "guivm": "dom0", "uuid": "33333333-3333-3333-3333-333333333333", "name": "work"},
    }
}

POLICY = StringPolicy(policy="\n".join([
    "qubes.OpenInVM * @tag:anon-vm @dispvm      ask default_target=@dispvm",
    "qubes.OpenInVM * @tag:anon-vm @tag:anon-vm ask",
    "qubes.OpenInVM * @tag:anon-vm @default     ask default_target=whonix-workstation-18-dvm",
    "qubes.OpenInVM * @tag:anon-vm @anyvm       deny",
    "my.AdminSvc    * work         @adminvm     ask",
    "my.RedirectSvc * work         @anyvm       ask target=anon-whonix",
    "my.UuidSvc     * anon-whonix  @anyvm       ask",
]))

def _eval(src, dst, svc, just_evaluate=False):
    return asyncio.run(
        qrexec_policy_exec.handle_request(
            src,
            dst,
            svc,
            logging.getLogger("test"),
            just_evaluate=just_evaluate,
            assume_yes_for_ask=True,
            policy_cache=DummyCache(POLICY),
            system_info=SYSTEM_INFO,
        )
    )

def test_assume_yes_resolves_dispvm_on_shipped_80_whonix_policy():
    out = _eval("anon-whonix", "@dispvm", "qubes.OpenInVM+")
    assert "result=allow" in out
    assert "target=@dispvm:whonix-workstation-18-dvm" in out
    assert _eval("anon-whonix", "@dispvm", "qubes.OpenInVM+", just_evaluate=True) == "result=allow"

def test_assume_yes_resolves_default_adminvm_redirect_and_uuid():
    out_def = _eval("anon-whonix", "@default", "qubes.OpenInVM+")
    assert "result=allow" in out_def and "target=whonix-workstation-18-dvm" in out_def
    out_adm = _eval("work", "@adminvm", "my.AdminSvc+")
    assert "result=allow" in out_adm and "target=dom0" in out_adm
    out_red = _eval("work", "whonix-workstation-18-dvm", "my.RedirectSvc+")
    assert "result=allow" in out_red and "target=anon-whonix" in out_red
    out_uuid = _eval("anon-whonix", "uuid:33333333-3333-3333-3333-333333333333", "my.UuidSvc+")
    assert "result=allow" in out_uuid and "target=work" in out_uuid
    assert _eval("anon-whonix", "work", "qubes.OpenInVM+") == "result=deny"
