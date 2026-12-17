#!/usr/bin/env python3
"""Independent verification harness for Rows 3, 4, 6 and omitted template-gui.jinja services."""
import ast, importlib.util, json, subprocess, sys, types

qubes_mod = types.ModuleType("qubes")
ext_mod = types.ModuleType("qubes.ext")
cfg_mod = types.ModuleType("qubes.config")
utils_mod = types.ModuleType("qubes.utils")
class Extension: pass
ext_mod.Extension = Extension
ext_mod.handler = lambda *a, **kw: (lambda fn: fn)
qubes_mod.ext = ext_mod; qubes_mod.config = cfg_mod; qubes_mod.utils = utils_mod
sys.modules["qubes"] = qubes_mod; sys.modules["qubes.ext"] = ext_mod
sys.modules["qubes.config"] = cfg_mod; sys.modules["qubes.utils"] = utils_mod

def load_mod(name, path):
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m

sf_mod = load_mod("sf", "/srv/qubes-lab/repos/qubes-core-admin/qubes/ext/supported_features.py")
win_mod = load_mod("win", "/srv/qubes-lab/repos/qubes-core-admin/qubes/ext/windows.py")

class FakeFeatures(dict):
    def check_with_template(self, k, default=None):
        return self.get(k, default)

class FakeLog:
    def __init__(self): self.msgs = []
    def warning(self, m, *a): self.msgs.append(m % a if a else m)
    def info(self, m, *a): self.msgs.append(m % a if a else m)

class FakeVM:
    def __init__(self, template=None, features=None, maxmem=4000):
        if template is not None:
            self.template = template
        self.features = FakeFeatures(features or {})
        self.log = FakeLog()
        self.maxmem = maxmem
        self.qrexec_timeout = 60

sf = sf_mod.SupportedFeaturesExtension()
wf = win_mod.WindowsFeatures()

appvm = FakeVM(template="fedora-44-xfce", features={"supported-rpc.old": "1"})
untrusted = {
    "supported-feature.gui": "1",
    "supported-rpc.qubes.NewSvc": "1",
    "supported-rpc.badval": "yes",
    "os": "Windows",
    "qrexec": "1",
}
sf.supported_features(appvm, "features-request", dict(untrusted))
sf.supported_rpc(appvm, "features-request", dict(untrusted))
wf.qubes_features_request(appvm, "features-request", dict(untrusted))

standalone = FakeVM(template=None, features={"anon-timezone": "1", "stubdom-qrexec": False}, maxmem=0)
wf.qubes_features_request(standalone, "features-request", {"os": "Windows", "qrexec": "1"})

standalone_bad = FakeVM(template=None)
wf.qubes_features_request(standalone_bad, "features-request", {"os": "FreeBSD", "qrexec": "1"})

psu_path = "/srv/qubes-lab/repos/qubes-dummy-psu/sender/qubes.PowerSupply"
with open(psu_path, "r", encoding="utf-8") as f:
    psu_src = f.read()
tree = ast.parse(psu_src)
attrs = sorted({
    f"{node.value.id}.{node.attr}"
    for node in ast.walk(tree)
    if isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name)
})
caller_input_refs = [a for a in attrs if any(k in a for k in ("argv", "stdin", "environ", "getenv"))]

bl_results = {}
for val in ("0", "50", "100", "101", "-1", "08", "../foo", "9223372036854775808", "18446744073709551616", ""):
    p = subprocess.run(
        ["bash", "-c", 'brightness="$1"; if [[ $brightness =~ ^[0-9]+$ ]] && [ "$brightness" -le 100 ]; then echo $(( 1000 * brightness / 100 )); else echo REJECT; fi', "_", val],
        capture_output=True, text=True
    )
    bl_results[val] = {"rc": p.returncode, "stdout": p.stdout.strip(), "stderr": p.stderr.strip()}

print(json.dumps({
    "appvm_features": dict(appvm.features),
    "appvm_maxmem": appvm.maxmem,
    "standalone_windows_features": dict(standalone.features),
    "standalone_windows_qrexec_timeout": standalone.qrexec_timeout,
    "standalone_bad_os_features": dict(standalone_bad.features),
    "powersupply_caller_input_refs": caller_input_refs,
    "setbrightness_validation": bl_results,
}, indent=2))
