#!/usr/bin/env python3
import asyncio
import importlib.metadata
import json
import os
import sys
import tempfile
from unittest import mock

TREES = "<lanes>/qubeswave/trees"


async def run_for_tree(rel: str):
    tree = f"{TREES}/{rel}/qubes-core-admin"
    print(f"\n================ TREE: {rel} ({tree}) ================")
    for m in list(sys.modules):
        if m == "qubes" or m.startswith("qubes."):
            del sys.modules[m]
    sys.path.insert(0, tree)
    try:
        import qubes
        import qubes.app
        import qubes.api.admin
        import qubes.api.internal
        import qubes.ext
        import qubes.ext.gui
        import qubes.storage
        import qubes.storage.kernels
        import qubes.storage.file
        import qubes.vm.adminvm
        import qubes.vm.appvm
        import qubes.vm.templatevm
        import qubes.vm.standalonevm
        import qubes.vm.dispvm

        drivers_map = {
            "linux-kernel": qubes.storage.kernels.LinuxKernel,
            "file": qubes.storage.file.FilePool,
        }
        vm_map = {
            "AdminVM": qubes.vm.adminvm.AdminVM,
            "AppVM": qubes.vm.appvm.AppVM,
            "TemplateVM": qubes.vm.templatevm.TemplateVM,
            "StandaloneVM": qubes.vm.standalonevm.StandaloneVM,
            "DispVM": qubes.vm.dispvm.DispVM,
        }
        ext_map = {
            "gui": qubes.ext.gui.GUI,
        }

        class _EP:
            def __init__(self, name, obj):
                self.name = name
                self._obj = obj

            def load(self):
                return self._obj

        orig_eps = importlib.metadata.entry_points

        def fake_eps(*args, **kwargs):
            group = kwargs.get("group") if "group" in kwargs else (args[0] if args else None)
            if group == qubes.storage.STORAGE_ENTRY_POINT:
                return [_EP(k, v) for k, v in drivers_map.items()]
            if group == "qubes.vm":
                return [_EP(k, v) for k, v in vm_map.items()]
            if group == "qubes.ext":
                return [_EP(k, v) for k, v in ext_map.items()]
            return orig_eps(*args, **kwargs)

        def fake_ep_one(group, name):
            if group == qubes.storage.STORAGE_ENTRY_POINT and name in drivers_map:
                return drivers_map[name]
            if group == "qubes.vm" and name in vm_map:
                return vm_map[name]
            raise KeyError(name)

        with tempfile.TemporaryDirectory(prefix=f"h07_{rel}_") as td:
            xml_path = os.path.join(td, "qubes.xml")
            varlib = os.path.join(td, "varlibqubes")
            os.makedirs(varlib)

            with mock.patch("importlib.metadata.entry_points", side_effect=fake_eps), \
                 mock.patch("qubes.utils.get_entry_point_one", side_effect=fake_ep_one), \
                 mock.patch.dict(qubes.config.defaults["pool_configs"]["varlibqubes"], {"dir_path": varlib}):
                qubes.ext._extension_instances = None
                qubes.api.internal.SystemInfoCache.cache = None
                qubes.api.internal.SystemInfoCache.cache_for_app = None

                app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
                try:
                    app.default_pool = "varlibqubes"
                    sys_gui = app.add_new_vm("StandaloneVM", name="sys-gui", label="red", kernel="")
                    tpl = app.add_new_vm("TemplateVM", name="tpl", label="black", kernel="")
                    work = app.add_new_vm("AppVM", name="work", template=tpl, label="blue", kernel="")

                    async def get_sysinfo():
                        api = qubes.api.internal.QubesInternalAPI(
                            app, b"dom0", b"internal.GetSystemInfo", b"dom0", b""
                        )
                        raw = await api.execute(untrusted_payload=b"")
                        return json.loads(raw)

                    sys_gui.guivm = None
                    app.default_guivm = sys_gui
                    si1 = await get_sysinfo()
                    print(
                        f"[7A-SET-SYSGUI] real_work_guivm={work.guivm.name} "
                        f"sysinfo_guivm={si1['domains']['work']['guivm']} "
                        f"sysinfo_tags={sorted(si1['domains']['work']['tags'])}"
                    )

                    api_reset = qubes.api.admin.QubesAdminAPI(
                        app, b"dom0", b"admin.property.Reset", b"dom0", b"default_guivm"
                    )
                    await api_reset.execute(untrusted_payload=b"")

                    si2 = await get_sysinfo()
                    print(
                        f"[7B-AFTER-RESET] real_default_guivm={app.default_guivm.name} "
                        f"real_work_guivm={work.guivm.name} "
                        f"STALE_sysinfo_guivm={si2['domains']['work']['guivm']} "
                        f"STALE_sysinfo_tags={sorted(si2['domains']['work']['tags'])}"
                    )

                    qubes.api.internal.SystemInfoCache.cache = None
                    si3 = await get_sysinfo()
                    print(
                        f"[7C-AFTER-CACHE-FLUSH] sysinfo_guivm={si3['domains']['work']['guivm']} "
                        f"STALE_work_tags={sorted(si3['domains']['work']['tags'])}"
                    )

                    app.default_guivm = sys_gui
                    _ = await get_sysinfo()
                    app.default_guivm = app.domains["dom0"]
                    si4 = await get_sysinfo()
                    print(
                        f"[7D-CONTROL-EXPLICIT-SET-DOM0] sysinfo_guivm={si4['domains']['work']['guivm']} "
                        f"sysinfo_tags={sorted(si4['domains']['work']['tags'])}"
                    )
                finally:
                    app.close()
    finally:
        sys.path.remove(tree)


async def main():
    await run_for_tree("r44")
    await run_for_tree("r43")


if __name__ == "__main__":
    asyncio.run(main())
