#!/usr/bin/env python3
import asyncio
import importlib.metadata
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
        import qubes.storage
        import qubes.storage.kernels
        import qubes.storage.file
        import qubes.storage.reflink
        import qubes.storage.zfs
        import qubes.vm.adminvm
        import qubes.vm.appvm
        import qubes.vm.templatevm
        import qubes.vm.standalonevm
        import qubes.vm.dispvm

        drivers_map = {
            "linux-kernel": qubes.storage.kernels.LinuxKernel,
            "file": qubes.storage.file.FilePool,
            "file-reflink": qubes.storage.reflink.ReflinkPool,
            "zfs": qubes.storage.zfs.ZFSPool,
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

        with tempfile.TemporaryDirectory(prefix=f"h01_{rel}_") as td:
            xml_path = os.path.join(td, "qubes.xml")
            varlib = os.path.join(td, "varlibqubes")
            os.makedirs(varlib)
            secret_dir = os.path.join(td, "dom0_root_secret")
            os.makedirs(secret_dir)
            for fn in ("secret_ssh_key", "vault_passphrase.txt", "private_dir"):
                with open(os.path.join(secret_dir, fn), "w") as f:
                    f.write("CANARY")

            fake_bin = os.path.join(td, "bin")
            os.makedirs(fake_bin)
            zfs_log = os.path.join(td, "zfs_argv.log")
            zfs_shim = os.path.join(fake_bin, "zfs")
            with open(zfs_shim, "w") as f:
                f.write(
                    "#!/bin/sh\n"
                    f"echo \"ZFS_ARGV: $*\" >> {zfs_log}\n"
                    "if [ \"$1\" = \"list\" ]; then\n"
                    "  case \"$*\" in\n"
                    "    *tank/hostdata*) printf 'tank/hostdata\\t-\\n'; exit 0 ;;\n"
                    "    *) exit 1 ;;\n"
                    "  esac\n"
                    "fi\n"
                    "exit 0\n"
                )
            os.chmod(zfs_shim, 0o755)
            zpool_shim = os.path.join(fake_bin, "zpool")
            with open(zpool_shim, "w") as f:
                f.write("#!/bin/sh\nexit 0\n")
            os.chmod(zpool_shim, 0o755)

            old_path = os.environ.get("PATH", "")
            os.environ["PATH"] = fake_bin + ":" + old_path
            try:
                with mock.patch("importlib.metadata.entry_points", side_effect=fake_eps), \
                     mock.patch("qubes.utils.get_entry_point_one", side_effect=fake_ep_one), \
                     mock.patch.dict(qubes.config.defaults["pool_configs"]["varlibqubes"], {"dir_path": varlib}):
                    app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
                    try:
                        app.default_pool = "varlibqubes"
                        app.add_new_vm("StandaloneVM", name="sys-gui", label="red", kernel="")

                        async def call_api(method, arg, payload=b""):
                            api = qubes.api.admin.QubesAdminAPI(
                                app,
                                b"sys-gui",
                                method.encode("ascii"),
                                b"dom0",
                                arg.encode("ascii"),
                                send_event=lambda *a, **kw: None,
                            )
                            return await api.execute(untrusted_payload=payload)

                        print("pool_drivers():", sorted(qubes.storage.pool_drivers()))
                        print("driver_parameters(linux-kernel):", qubes.storage.driver_parameters("linux-kernel"))
                        print("driver_parameters(file):", qubes.storage.driver_parameters("file"))
                        print("driver_parameters(zfs):", qubes.storage.driver_parameters("zfs"))

                        await call_api("admin.pool.Add", "linux-kernel", f"name=probe\ndir_path={secret_dir}\n".encode("ascii"))
                        listed = await call_api("admin.pool.volume.List", "probe")
                        print("[1A] linux-kernel pool_add + pool_volume_list:", sorted(listed.splitlines()))

                        arb_dir = os.path.join(td, "arb_dom0_dir")
                        await call_api("admin.pool.Add", "file", f"name=fprobe\ndir_path={arb_dir}\n".encode("ascii"))
                        created = sorted(os.listdir(arb_dir)) if os.path.isdir(arb_dir) else []
                        print(f"[1B] file pool_add created dir={os.path.isdir(arb_dir)} subdirs={created}")

                        arb_ref = os.path.join(td, "arb_reflink_dir")
                        await call_api("admin.pool.Add", "file-reflink", f"name=rprobe\ndir_path={arb_ref}\nsetup_check=False\n".encode("ascii"))
                        created_r = sorted(os.listdir(arb_ref)) if os.path.isdir(arb_ref) else []
                        print(f"[1B2] file-reflink pool_add created dir={os.path.isdir(arb_ref)} subdirs={created_r}")

                        with mock.patch("qubes.storage.zfs.check_zfs_available", return_value=None):
                            await call_api("admin.pool.Add", "zfs", b"name=zflag\ncontainer=-V\n")
                            await call_api("admin.pool.Add", "zfs", b"name=ztakeover\ncontainer=tank/hostdata\n")
                            await call_api("admin.pool.Remove", "ztakeover")
                        print("[1C] ZFS commands invoked verbatim:")
                        for line in open(zfs_log).read().splitlines():
                            print("   ", line)

                        for pname in ("", ".", "..", "-dash"):
                            pdir = os.path.join(td, f"kdir_{abs(hash(pname))}")
                            os.makedirs(pdir, exist_ok=True)
                            try:
                                await call_api("admin.pool.Add", "linux-kernel", f"name={pname}\ndir_path={pdir}\n".encode("ascii"))
                                print(f"[1D] pool_name={pname!r} -> ACCEPTED (in app.pools={pname in app.pools})")
                            except Exception as e:
                                print(f"[1D] pool_name={pname!r} -> REJECTED ({type(e).__name__}: {e})")

                        try:
                            await call_api("admin.pool.Add", "linux-kernel", b"name=xmlpoison\ndir_path=/tmp/\x01bad\n")
                            print("[1E] xmlpoison -> UNEXPECTED SUCCESS")
                        except Exception as e:
                            print(f"[1E] xmlpoison pool_add raised {type(e).__name__}: {e}")
                        print(f"[1E] 'xmlpoison' still persisted in app.pools: {'xmlpoison' in app.pools}")
                        try:
                            app.save()
                            print("[1E] subsequent app.save() -> UNEXPECTED SUCCESS")
                        except Exception as e:
                            print(f"[1E] subsequent app.save() WEDGED with {type(e).__name__}: {e}")
                    finally:
                        app.close()
            finally:
                os.environ["PATH"] = old_path
    finally:
        sys.path.remove(tree)


async def main():
    await run_for_tree("r44")
    await run_for_tree("r43")


if __name__ == "__main__":
    asyncio.run(main())
