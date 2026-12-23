import os
import sys
import unittest.mock

WORK = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, WORK)
from _qubes_harness_util import make_qubes_app
import qubes.api.admin
import qubes.ext.admin
from qrexec.policy import parser

def run_tree(rel):
    app, loop, tmpdir, exts, cleanup = make_qubes_app(WORK)
    try:
        guivm = app.add_new_vm("AppVM", label="blue", name="sys-gui-ro")
        work_vm = app.add_new_vm("AppVM", label="green", name="managed-work")
        vault_vm = app.add_new_vm("AppVM", label="black", name="secret-vault")

        pol_str = (
            "admin.vm.List * sys-gui-ro managed-work allow target=dom0\n"
            "admin.vm.List * sys-gui-ro sys-gui-ro allow target=dom0\n"
            "admin.vm.List * @anyvm @anyvm deny\n"
            "admin.pool.volume.List * sys-gui-ro @adminvm allow target=dom0\n"
            "admin.vm.volume.List * sys-gui-ro managed-work allow target=dom0\n"
            "admin.vm.volume.List * @anyvm @anyvm deny\n"
            "admin.vm.Stats * sys-gui-ro managed-work allow target=dom0\n"
            "admin.vm.Stats * @anyvm @anyvm deny\n"
        )
        pol = parser.StringPolicy(policy=pol_str)
        admin_ext = [e for e in exts if isinstance(e, qubes.ext.admin.AdminExtension)][0]

        with unittest.mock.patch.object(admin_ext.policy_cache, "get_policy", return_value=pol):
            api_vmlist = qubes.api.admin.QubesAdminAPI(
                app, b"sys-gui-ro", b"admin.vm.List", b"dom0", b""
            )
            _rv = loop.run_until_complete(api_vmlist.execute(untrusted_payload=b""))
            res_vmlist = _rv.decode() if isinstance(_rv, bytes) else _rv

            api_vollist = qubes.api.admin.QubesAdminAPI(
                app, b"sys-gui-ro", b"admin.pool.volume.List", b"dom0", b"varlibqubes"
            )
            _rvol = loop.run_until_complete(api_vollist.execute(untrusted_payload=b""))
            res_vollist = _rvol.decode() if isinstance(_rvol, bytes) else _rvol

        vmlist_names = [line.split()[0] for line in res_vmlist.strip().splitlines() if line]
        vol_lines = [line.strip() for line in res_vollist.strip().splitlines() if line]
        vault_vols = [v for v in vol_lines if "secret-vault" in v]
        has_stats_filter = hasattr(admin_ext, "admin_vm_stats")

        print(f"[{rel}] admin.vm.List visible VMs to sys-gui-ro: {vmlist_names} (secret_vault_hidden={'secret-vault' not in vmlist_names})")
        print(f"[{rel}] admin.pool.volume.List leaked secret-vault volumes: {vault_vols} (total_volumes_returned={len(vol_lines)})")
        print(f"[{rel}] AdminExtension has_admin_vm_stats_filter={has_stats_filter} has_pool_volume_list_filter={'admin-permission:admin.pool.volume.List' in qubes.Qubes.__handlers__}")
    finally:
        cleanup()

if __name__ == "__main__":
    run_tree(sys.argv[1])
