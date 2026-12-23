import os, sys, time, json, pathlib, tempfile, subprocess, hashlib
R44 = pathlib.Path("<lanes>/qubeswave/trees/r44/qubes-core-agent-linux")
R43 = pathlib.Path("<lanes>/qubeswave/trees/r43/qubes-core-agent-linux")
for rel in ["qubesagent/xdg.py", "qubes-rpc/qubes.StartApp"]:
    h44 = hashlib.sha256((R44 / rel).read_bytes()).hexdigest()[:12]
    h43 = hashlib.sha256((R43 / rel).read_bytes()).hexdigest()[:12]
    print(f"PARITY {rel}: r44={h44} r43={h43} identical={h44==h43}")

with tempfile.TemporaryDirectory(prefix="lead07-") as td:
    tdp = pathlib.Path(td)
    apps_dir = tdp / "share/applications"
    svc_dir = tdp / "share/dbus-1/services"
    apps_dir.mkdir(parents=True)
    svc_dir.mkdir(parents=True)
    out_dbus = tdp / "dbus_env.json"
    out_direct = tdp / "direct_env.json"
    dbus_svc_py = tdp / "dbus_service.py"
    dbus_svc_py.write_text("\n".join([
        "#!/usr/bin/python3",
        "import os, json, sys, dbus, dbus.service",
        "from dbus.mainloop.glib import DBusGMainLoop",
        "from gi.repository import GLib",
        "DBusGMainLoop(set_as_default=True)",
        "bus = dbus.SessionBus()",
        "name = dbus.service.BusName(\"org.example.TestApp\", bus)",
        "loop = GLib.MainLoop()",
        "class App(dbus.service.Object):",
        "    @dbus.service.method(\"org.freedesktop.Application\", in_signature=\"a{sv}\", out_signature=\"\")",
        "    def Activate(self, platform_data):",
        f"        open({str(out_dbus)!r}, \"a\").write(json.dumps({{\"via\": \"dbus-service\", \"XDG_DATA_DIRS\": os.environ.get(\"XDG_DATA_DIRS\"), \"XDG_DATA_HOME\": os.environ.get(\"XDG_DATA_HOME\")}}) + \"\\n\")",
        "        GLib.timeout_add(150, loop.quit)",
        "app = App(bus, \"/org/example/TestApp\")",
        "GLib.timeout_add(3000, loop.quit)",
        "loop.run()",
    ]) + "\n")
    dbus_svc_py.chmod(0o755)
    direct_py = tdp / "direct_exec.py"
    direct_py.write_text("\n".join([
        "#!/usr/bin/python3",
        "import os, json",
        f"open({str(out_direct)!r}, \"a\").write(json.dumps({{\"via\": \"direct-exec\", \"XDG_DATA_DIRS\": os.environ.get(\"XDG_DATA_DIRS\"), \"XDG_DATA_HOME\": os.environ.get(\"XDG_DATA_HOME\")}}) + \"\\n\")",
    ]) + "\n")
    direct_py.chmod(0o755)
    desktop_file = apps_dir / "org.example.TestApp.desktop"
    desktop_file.write_text("\n".join([
        "[Desktop Entry]",
        "Type=Application",
        "Name=TestApp",
        f"Exec={direct_py}",
        "DBusActivatable=true",
    ]) + "\n")
    (svc_dir / "org.example.TestApp.service").write_text("\n".join([
        "[D-BUS Service]",
        "Name=org.example.TestApp",
        f"Exec={dbus_svc_py}",
    ]) + "\n")
    runner = tdp / "runner.py"
    runner.write_text("\n".join([
        "import os, sys, time, builtins, pathlib",
        "sys.path.insert(0, \"<lanes>/qubeswave/trees/r44/qubes-core-agent-linux\")",
        "from qubesagent import xdg",
        "from gi.repository import Gio, GLib",
        f"df = {str(desktop_file)!r}",
        "os.environ.pop(\"XDG_DATA_HOME\", None)",
        "os.environ.pop(\"GNOME_DESKTOP_SESSION_ID\", None)",
        "os.environ[\"XDG_DATA_DIRS\"] = \"/usr/share/qubes/xdg-override\"",
        "mode = sys.argv[1]",
        "if mode == \"dbus_branch\":",
        "    xdg.launch(df, wait=True)",
        "elif mode == \"gio_fallback\":",
        "    real_import = builtins.__import__",
        "    def block_dbus(name, *a, **kw):",
        "        if name == \"dbus\" or name.startswith(\"dbus.\"): raise ImportError(\"blocked\")",
        "        return real_import(name, *a, **kw)",
        "    builtins.__import__ = block_dbus",
        "    xdg.launch(df, wait=True)",
        "    time.sleep(0.5)",
        "elif mode == \"control_keyfile\":",
        "    kf = GLib.KeyFile()",
        "    kf.load_from_file(df, 0)",
        "    kf.set_boolean(\"Desktop Entry\", \"DBusActivatable\", False)",
        "    launcher = Gio.DesktopAppInfo.new_from_keyfile(kf)",
        "    launcher.launch([], None)",
        "    time.sleep(0.3)",
    ]) + "\n")
    env = dict(os.environ)
    env["XDG_DATA_DIRS"] = f"{tdp}/share:/usr/local/share:/usr/share"
    env["XDG_DATA_HOME"] = f"{tdp}/session_data_home"
    for mode in ["dbus_branch", "gio_fallback", "control_keyfile"]:
        out_dbus.unlink(missing_ok=True)
        out_direct.unlink(missing_ok=True)
        p = subprocess.run(["dbus-run-session", "--", "python3", str(runner), mode], env=env, capture_output=True, text=True, timeout=10)
        d_res = out_dbus.read_text().strip() if out_dbus.exists() else "NONE"
        e_res = out_direct.read_text().strip() if out_direct.exists() else "NONE"
        print(f"MODE={mode} rc={p.returncode}")
        print(f"  dbus_service_received = {d_res}")
        print(f"  direct_exec_received  = {e_res}")
        if p.stderr.strip():
            print(f"  stderr = {p.stderr.strip()[:200]}")
