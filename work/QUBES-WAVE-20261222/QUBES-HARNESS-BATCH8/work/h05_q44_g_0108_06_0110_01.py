import sys, os, subprocess, tempfile, shutil

QDB_BUILD = "<lanes>/QUBES-HARNESS-BATCH8/work/build_qubesdb"

def run_tree(rel):
    admin_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin"
    sys.path.insert(0, admin_path)
    sys.path.insert(1, f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec")
    sys.path.insert(2, f"<lanes>/qubeswave/trees/{rel}/qubes-gui-daemon")
    sys.path.insert(2, f"<lanes>/QUBES-HARNESS-BATCH8/work/meta/{rel}")
    sys.path.insert(3, QDB_BUILD)
    import qubes
    import qubes.ext
    import qubes.ext.audio
    import qubes.ext.gui
    import qubes.api.internal

    exts = qubes.ext.get_extensions()
    with tempfile.TemporaryDirectory() as td:
        xml_path = os.path.join(td, "qubes.xml")
        app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
        try:
            dom0 = app.domains["dom0"]
            tpl = app.add_new_vm("TemplateVM", name="tpl", label="black")
            sys_audio = app.add_new_vm("AppVM", name="sys-audio", template=tpl, label="orange")
            sys_gui = app.add_new_vm("AppVM", name="sys-gui", template=tpl, label="purple")
            work = app.add_new_vm("AppVM", name="work", template=tpl, label="blue")
            for vm in (tpl, sys_audio, sys_gui, work):
                vm.events_enabled = True
            app.events_enabled = True

            cache = qubes.api.internal.SystemInfoCache

            sys_audio.audiovm = None
            sys_gui.guivm = None
            app.default_audiovm = sys_audio
            app.default_guivm = sys_gui
            si_before = cache.get_system_info(app)["domains"]["work"]
            print(
                f"AFTER SET: work.audiovm={work.audiovm} work.guivm={work.guivm} "
                f"work.tags={sorted(work.tags)} "
                f"cache.guivm={si_before.get('guivm')!r} cache.tags={sorted(si_before.get('tags', []))}"
            )

            del app.default_audiovm
            del app.default_guivm
            si_after = cache.get_system_info(app)["domains"]["work"]
            print(
                f"AFTER RESET (delattr): default_audiovm={app.default_audiovm} default_guivm={app.default_guivm} "
                f"work.audiovm={work.audiovm} work.guivm={work.guivm}"
            )
            print(
                f"  STALE TAGS on work: {sorted(work.tags)} "
                f"(audiovm-sys-audio={'audiovm-sys-audio' in work.tags}, guivm-sys-gui={'guivm-sys-gui' in work.tags}, "
                f"audiovm-dom0={'audiovm-dom0' in work.tags}, guivm-dom0={'guivm-dom0' in work.tags})"
            )
            print(
                f"  STALE SystemInfoCache for work: guivm={si_after.get('guivm')!r} "
                f"tags={sorted(si_after.get('tags', []))}"
            )
        finally:
            app.close()

if __name__ == "__main__":
    if len(sys.argv) == 2:
        run_tree(sys.argv[1])
    else:
        for rel in ("r44", "r43"):
            print(f"\n================ TREE: {rel} ================")
            r = subprocess.run([sys.executable, __file__, rel], capture_output=True, text=True)
            print(r.stdout, end="")
            if r.stderr:
                print("STDERR:", r.stderr, end="")
