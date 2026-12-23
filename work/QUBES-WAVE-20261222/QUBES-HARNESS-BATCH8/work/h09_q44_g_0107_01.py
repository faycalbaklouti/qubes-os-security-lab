import sys, os, asyncio, subprocess, tempfile

QDB_BUILD = "<lanes>/QUBES-HARNESS-BATCH8/work/build_qubesdb"

async def run_tree_async(rel):
    admin_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin"
    sys.path.insert(0, admin_path)
    sys.path.insert(1, f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec")
    sys.path.insert(2, f"<lanes>/qubeswave/trees/{rel}/qubes-gui-daemon")
    sys.path.insert(3, f"<lanes>/QUBES-HARNESS-BATCH8/work/meta/{rel}")
    sys.path.insert(4, QDB_BUILD)
    import qubes
    import qubes.ext
    import qubes.api.misc
    import qubes.api.admin
    import qubes.exc

    exts = qubes.ext.get_extensions()

    class MemQdb:
        def __init__(self, d): self._d = dict(d)
        def list(self, prefix): return sorted(k for k in self._d if k.startswith(prefix))
        def read(self, k): return self._d.get(k)
        def close(self): pass

    with tempfile.TemporaryDirectory() as td:
        xml_path = os.path.join(td, "qubes.xml")
        app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
        try:
            app.default_kernel = None
            tpl = app.add_new_vm("TemplateVM", name="tpl", label="black")
            vm = app.add_new_vm("AppVM", name="untrusted", template=tpl, label="red")
            vm.events_enabled = True
            vm.is_running = lambda: True
            vm._qdb_connection = MemQdb({
                "/features-request/supported-rpc.evil/slash": b"1",
                "/features-request/supported-rpc.evil:colon": b"1",
                "/features-request/supported-rpc.evil@at": b"1",
                "/features-request/supported-rpc.qubes.Normal": b"1",
            })

            misc_api = qubes.api.misc.QubesMiscAPI(
                app, b"untrusted", b"qubes.FeaturesRequest", b"dom0", b""
            )
            await misc_api.execute(untrusted_payload=b"")
            stored = sorted(k for k in vm.features if k.startswith("supported-rpc."))
            print(f"AFTER qubes.FeaturesRequest: stored={stored}")

            list_api = qubes.api.admin.QubesAdminAPI(
                app, b"dom0", b"admin.vm.feature.List", b"untrusted", b""
            )
            listed = await list_api.execute(untrusted_payload=b"")
            listed_keys = [k for k in listed.splitlines() if k.startswith("supported-rpc.")]
            print(f"admin.vm.feature.List returned: {listed_keys}")

            for k in listed_keys:
                for meth in (b"admin.vm.feature.Get", b"admin.vm.feature.Remove"):
                    try:
                        api = qubes.api.admin.QubesAdminAPI(
                            app, b"dom0", meth, b"untrusted", k.encode()
                        )
                        out = await api.execute(untrusted_payload=b"")
                        print(f"  {meth.decode()} +{k} -> OK({out!r})")
                    except Exception as e:
                        print(f"  {meth.decode()} +{k} -> RAISED {type(e).__name__}: {e}")

            reloaded = qubes.Qubes(store=xml_path, offline_mode=True)
            try:
                r_stored = sorted(k for k in reloaded.domains["untrusted"].features if k.startswith("supported-rpc."))
                print(f"PERSISTED in qubes.xml after reload: {r_stored}")
            finally:
                reloaded.close()
        finally:
            app.close()

if __name__ == "__main__":
    if len(sys.argv) == 2:
        asyncio.run(run_tree_async(sys.argv[1]))
    else:
        for rel in ("r44", "r43"):
            print(f"\n================ TREE: {rel} ================")
            r = subprocess.run([sys.executable, __file__, rel], capture_output=True, text=True)
            print(r.stdout, end="")
            if r.stderr:
                print("STDERR:", r.stderr, end="")
