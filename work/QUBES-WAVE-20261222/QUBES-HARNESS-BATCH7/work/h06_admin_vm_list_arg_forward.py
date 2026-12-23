import sys, types

if "qubesdb" not in sys.modules:
    qdb_mod = types.ModuleType("qubesdb")
    class Error(RuntimeError): pass
    qdb_mod.Error = Error
    sys.modules["qubesdb"] = qdb_mod

rel = sys.argv[1]
import qubes.ext.admin
import qubes.api.internal
import qrexec.policy.parser as qparser

print(f"Loaded ext/admin.py from: {qubes.ext.admin.__file__}")

sys_info = {"domains": {
    "dom0": {"tags": [], "type": "AdminVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": None},
    "mgmt-vm": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0"},
    "allowed-vm": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0"},
    "secret-vault": {"tags": [], "type": "AppVM", "default_dispvm": None, "template_for_dispvms": False, "guivm": "dom0"},
}}
qubes.api.internal.SystemInfoCache.get_system_info = staticmethod(lambda app: sys_info)

policy_deny_plus = qparser.StringPolicy(policy=(
    "admin.vm.List + mgmt-vm secret-vault deny\n"
    "admin.vm.List * mgmt-vm @anyvm allow target=dom0\n"
))
policy_allow_plus = qparser.StringPolicy(policy=(
    "admin.vm.List + mgmt-vm allowed-vm allow target=dom0\n"
))

ext = qubes.ext.admin.AdminExtension.__new__(qubes.ext.admin.AdminExtension)
mgmt_vm = types.SimpleNamespace(name="mgmt-vm", klass="AppVM", app=object())
allowed_vm = types.SimpleNamespace(name="allowed-vm")
secret_vault = types.SimpleNamespace(name="secret-vault")

ext.policy_cache = types.SimpleNamespace(get_policy=lambda: policy_deny_plus)
f_list = ext.admin_vm_list(mgmt_vm, "admin-permission:admin.vm.List", arg="")[0]
f_backup = ext.admin_vm_list(mgmt_vm, "admin-permission:admin.backup.Info", arg="myprofile")[0]
r_list_secret = f_list(secret_vault)
r_backup_secret = f_backup(secret_vault)
print(f"1. Policy (deny '+', allow '*'): admin.vm.List(arg='') -> secret-vault allowed={r_list_secret}")
print(f"2. Policy (deny '+', allow '*'): admin.backup.Info(arg='myprofile') -> secret-vault allowed={r_backup_secret}")
assert r_list_secret is False and r_backup_secret is True

ext.policy_cache = types.SimpleNamespace(get_policy=lambda: policy_allow_plus)
f_list2 = ext.admin_vm_list(mgmt_vm, "admin-permission:admin.vm.List", arg="")[0]
f_backup2 = ext.admin_vm_list(mgmt_vm, "admin-permission:admin.backup.Info", arg="myprofile")[0]
r_list_ok = f_list2(allowed_vm)
r_backup_ok = f_backup2(allowed_vm)
print(f"3. Policy (allow '+' only): admin.vm.List(arg='') -> allowed-vm={r_list_ok}, admin.backup.Info(arg='myprofile') -> allowed-vm={r_backup_ok}")
assert r_list_ok is True and r_backup_ok is False

print(f"PASS [{rel}]: Q43-D-0057-03 REPRODUCED")
