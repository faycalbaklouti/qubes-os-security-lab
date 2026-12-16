import importlib.util, sys, subprocess
def load(rev, tag):
    src = subprocess.check_output(["git", "-C", sys.argv[1], "show", rev + ":qubesusbproxy/core3ext.py"])
    path = f"/srv/lanes/RESUBMIT-V3-app-linux-usb-proxy/tmp/scratch/ce_{tag}.py"
    open(path, "wb").write(src)
    spec = importlib.util.spec_from_file_location(f"ce_{tag}", path)
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    m.HWDATA_PATH = "/usr/share/misc"
    m.USBDevice._usb_known_devices = None
    return m.USBDevice._load_usb_known_devices()
old = load("c607f41^", "old"); new = load("c607f41", "new")
print("vendors", len(old), len(new), "devices", sum(map(len, old.values())), sum(map(len, new.values())))
print("IDENTICAL" if old == new else "DIFFERENT")
