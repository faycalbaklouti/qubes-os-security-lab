#!/usr/bin/env python3
import asyncio
import gc
import importlib.metadata
import os
import sys
import tempfile
import weakref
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
        import qubes.api.admin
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
            return orig_eps(*args, **kwargs)

        def fake_ep_one(group, name):
            if group == qubes.storage.STORAGE_ENTRY_POINT and name in drivers_map:
                return drivers_map[name]
            if group == "qubes.vm" and name in vm_map:
                return vm_map[name]
            raise KeyError(name)

        with tempfile.TemporaryDirectory(prefix=f"h12_{rel}_") as td:
            xml_path = os.path.join(td, "qubes.xml")
            varlib = os.path.join(td, "varlibqubes")
            os.makedirs(varlib)

            with mock.patch("importlib.metadata.entry_points", side_effect=fake_eps), \
                 mock.patch("qubes.utils.get_entry_point_one", side_effect=fake_ep_one), \
                 mock.patch.dict(qubes.config.defaults["pool_configs"]["varlibqubes"], {"dir_path": varlib}):
                app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
                try:
                    app.default_pool = "varlibqubes"
                    vm = app.add_new_vm("StandaloneVM", name="scoped-vm", label="blue", kernel="")
                    vol_ref = weakref.ref(vm.volumes["private"])

                    n_calls = 1000
                    tokens = []
                    for _ in range(n_calls):
                        api = qubes.api.admin.QubesAdminAPI(
                            app, b"scoped-vm", b"admin.vm.volume.CloneFrom", b"scoped-vm", b"private"
                        )
                        tok = await api.execute(untrusted_payload=b"")
                        tokens.append(tok)

                    table_len_before = len(app.api_admin_pending_clone)
                    del app.domains["scoped-vm"]
                    del vm
                    gc.collect()
                    table_len_after_del = len(app.api_admin_pending_clone)
                    vol_still_pinned = vol_ref() is not None
                    print(
                        f"[12A-UNBOUNDED] calls={n_calls} unique_tokens={len(set(tokens))} "
                        f"token_len={len(tokens[0])} table_len_before_del={table_len_before} "
                        f"table_len_after_vm_delete={table_len_after_del} deleted_vol_pinned={vol_still_pinned}"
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
