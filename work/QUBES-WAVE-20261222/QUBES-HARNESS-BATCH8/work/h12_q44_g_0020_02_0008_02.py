import sys, os, asyncio, subprocess, tempfile, re
from pathlib import Path

QDB_BUILD = "<lanes>/QUBES-HARNESS-BATCH8/work/build_qubesdb"

async def run_tree_async(rel):
    admin_path = f"<lanes>/qubeswave/trees/{rel}/qubes-core-admin"
    gui_path = f"<lanes>/qubeswave/trees/{rel}/qubes-gui-daemon"
    sys.path.insert(0, admin_path)
    sys.path.insert(1, f"<lanes>/qubeswave/trees/{rel}/qubes-core-qrexec")
    sys.path.insert(2, gui_path)
    sys.path.insert(3, f"<lanes>/QUBES-HARNESS-BATCH8/work/meta/{rel}")
    sys.path.insert(4, QDB_BUILD)
    import qubes
    import qubes.ext
    import qubes.device_protocol
    import qubes.exc
    import qubesguidaemon.mic as mic

    exts = qubes.ext.get_extensions()
    mic_ext = mic.MicDeviceExtension()

    class MemQdb:
        def __init__(self): self.writes = []
        def write(self, k, v): self.writes.append((k, v))
        def read(self, k): return None
        def list(self, p): return []
        def close(self): pass

    with tempfile.TemporaryDirectory() as td:
        xml_path = os.path.join(td, "qubes.xml")
        app = qubes.Qubes.create_empty_store(store=xml_path, offline_mode=True)
        try:
            app.default_kernel = None
            tpl = app.add_new_vm("TemplateVM", name="tpl", label="black")
            netvm = app.add_new_vm("AppVM", name="sys-net", template=tpl, label="red", provides_network=True)
            audiovm = app.add_new_vm("AppVM", name="sys-audio", template=tpl, label="orange", netvm=netvm)
            work = app.add_new_vm("AppVM", name="work", template=tpl, label="blue", audiovm=audiovm)
            for v in (netvm, audiovm, work):
                v.events_enabled = True
                v.is_running = lambda: True
                v._qdb_connection = MemQdb()

            netvm.features["supported-rpc.qubes.AudioInputDisable"] = True
            netvm.features["supported-rpc.qubes.AudioInputEnable"] = True

            port = mic_ext.get_device(app).port

            async def failing_rpc(svc, *a, **kw):
                raise subprocess.CalledProcessError(127, svc, b"", b"service not found")
            audiovm.run_service_for_stdio = failing_rpc

            try:
                await mic_ext.on_device_pre_detach_mic(work, "device-pre-detach:mic", port)
                print("MIC_NETVM_DETACH: SUCCEEDED")
            except qubes.exc.QubesVMError as e:
                print(f"MIC_NETVM_DETACH: BLOCKED with QubesVMError({e!r}) qdb_writes={audiovm._qdb_connection.writes}")

            try:
                await mic_ext.on_device_pre_attach_mic(work, "device-pre-attach:mic", mic_ext.get_device(app), {})
                print("MIC_NETVM_ATTACH: SUCCEEDED")
            except qubes.exc.QubesVMError as e:
                print(f"MIC_NETVM_ATTACH: BLOCKED with QubesVMError({e!r}) qdb_writes={audiovm._qdb_connection.writes}")

            del netvm.features["supported-rpc.qubes.AudioInputDisable"]
            audiovm.features["supported-rpc.qubes.AudioInputDisable"] = True
            async def hang_rpc(svc, *a, **kw):
                await asyncio.sleep(60)
            audiovm.run_service_for_stdio = hang_rpc
            try:
                await asyncio.wait_for(
                    mic_ext.on_device_pre_detach_mic(work, "device-pre-detach:mic", port),
                    timeout=0.25,
                )
                print("MIC_AUDIOVM_HANG: COMPLETED")
            except asyncio.TimeoutError:
                print("MIC_AUDIOVM_HANG: HUNG PAST 0.25s (unguarded run_service_for_stdio in mic.py)")
        finally:
            app.close()

    xside = Path(f"<lanes>/qubeswave/trees/{rel}/qubes-gui-daemon/gui-daemon/xside.c").read_text()
    lines = xside.splitlines()
    hits = {}
    for i, l in enumerate(lines, 1):
        if "static int run_clipboard_rpc(" in l or "int run_clipboard_rpc(" in l:
            hits["run_clipboard_rpc_line"] = i
        if "waitpid(pid, &status, 0);" in l:
            hits.setdefault("waitpid_lines", []).append(i)
        if "appviewer.lock" in l or "QUBES_APPVIEWER_LOCK" in l or "inter_appviewer_lock_fd = open" in l:
            hits.setdefault("lock_open", []).append((i, l.strip()))
        if "fetch_qubes_clipboard_using_qrexec(" in l and "void" in l:
            hits["fetch_line"] = i
    print(f"XSIDE_C [{rel}]: {hits}")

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
