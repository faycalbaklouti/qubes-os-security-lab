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
    import qubes.vm.appvm

    has_deferred = hasattr(qubes.vm.appvm, "apply_deferred_template")
    print(f"has_apply_deferred_template={has_deferred} has_domain_loaded={hasattr(qubes.vm.appvm, 'domain_loaded')}")
    if not has_deferred:
        print("r43 does NOT have deferred template logic in qubes/vm/appvm.py (NOT AFFECTED)")
        return

    exts = qubes.ext.get_extensions()
    with tempfile.TemporaryDirectory() as td:
        for case_name, disp_name in [("ALPHA_LATER_CRASH", "sys-firewall"), ("ALPHA_EARLIER_CONTROL", "aaa-firewall")]:
            case_dir = os.path.join(td, case_name)
            pool_dir = os.path.join(case_dir, "pool")
            os.makedirs(pool_dir, exist_ok=True)
            xml_path = os.path.join(case_dir, "qubes.xml")
            app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
            try:
                await app.add_pool(name="testfile", driver="file", dir_path=pool_dir)
                app.default_pool = "testfile"
                app.default_kernel = None
                tpl_a = app.add_new_vm("TemplateVM", name="a-tpl-1", label="black")
                await tpl_a.create_on_disk(pool="testfile")
                tpl_b = app.add_new_vm("TemplateVM", name="a-tpl-2", label="black")
                await tpl_b.create_on_disk(pool="testfile")
                app.default_template = tpl_a
                dvm = app.add_new_vm("AppVM", name="default-dvm", template=tpl_a, label="red")
                await dvm.create_on_disk(pool="testfile")
                dvm.template_for_dispvms = True
                disp = app.add_new_vm("DispVM", name=disp_name, template=dvm, label="green")
                await disp.create_on_disk(pool="testfile")
                for v in (tpl_a, tpl_b, dvm, disp):
                    v.events_enabled = True

                orig_power = dvm.get_power_state
                dvm.get_power_state = lambda: "Running"
                dvm.template = tpl_b
                dvm.get_power_state = orig_power
                print(
                    f"[{case_name}] saved XML with dvm.template={dvm.template.name!r} "
                    f"dvm.active_template={dvm.active_template.name!r} disp={disp.name!r}"
                )
                app.save()
            finally:
                app.close()

            try:
                app2 = qubes.Qubes(store=xml_path, offline_mode=True)
                try:
                    d2 = app2.domains["default-dvm"]
                    disp2 = app2.domains[disp_name]
                    print(
                        f"[{case_name}] Qubes.load() SUCCEEDED! "
                        f"dvm.active_template={d2.active_template.name!r} "
                        f"disp.storage_loaded={disp2.storage is not None}"
                    )
                finally:
                    app2.close()
            except Exception as e:
                import traceback
                tb_lines = [l.strip() for l in traceback.format_exc().splitlines() if "appvm.py" in l or "AttributeError" in l or "app.py" in l]
                print(f"[{case_name}] Qubes.load() CRASHED: {type(e).__name__}: {e}")
                for tl in tb_lines[-8:]:
                    print(f"    {tl}")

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
