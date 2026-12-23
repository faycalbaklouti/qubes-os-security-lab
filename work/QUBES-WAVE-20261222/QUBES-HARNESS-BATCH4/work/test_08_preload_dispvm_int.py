#!/usr/bin/env python3
import asyncio
import hashlib
import importlib.machinery
import importlib.util
import subprocess
import sys
import types

WAVE = "<lanes>/qubeswave"
PRELOAD_R44 = f"{WAVE}/trees/r44/qubes-core-admin/linux/aux-tools/preload-dispvm"
PRELOAD_R43 = f"{WAVE}/trees/r43/qubes-core-admin/linux/aux-tools/preload-dispvm"


def sha256(path: str) -> str:
    with open(path, "rb") as f:
        return hashlib.sha256(f.read()).hexdigest()


def run_tree_check(branch: str) -> None:
    tree = f"{WAVE}/trees/{branch}/qubes-core-admin"
    preload_script = f"{tree}/linux/aux-tools/preload-dispvm"

    code = "\n".join(
        [
            "import asyncio, importlib.machinery, importlib.util, sys, types",
            f"sys.path.insert(0, {tree!r})",
            "class FakeFeatures(dict):",
            "    def check_with_template(self, key, default=None):",
            "        return self.get(key, True)",
            "class FakeQube:",
            "    def __init__(self, name, klass, template_for_dispvms=False, preload_val=None):",
            "        self.name = name",
            "        self.klass = klass",
            "        self.template_for_dispvms = template_for_dispvms",
            "        self.features = FakeFeatures()",
            "        if preload_val is not None:",
            "            self.features['preload-dispvm-max'] = preload_val",
            "        self.calls = []",
            "    def __repr__(self):",
            "        return self.name",
            "    def __str__(self):",
            "        return self.name",
            "    def qubesd_call(self, dest, method, arg):",
            "        self.calls.append((dest, method, arg))",
            f"    def supports_preload(self):",
            f"        return (True, []) if {branch == 'r44'!r} else True",
            "class FakeDomains(list):",
            "    def __getitem__(self, key):",
            "        if isinstance(key, str):",
            "            for q in self:",
            "                if q.name == key:",
            "                    return q",
            "            raise KeyError(key)",
            "        return super().__getitem__(key)",
            "qa_mod = types.ModuleType('qubesadmin')",
            "sys.modules['qubesadmin'] = qa_mod",
            f"loader = importlib.machinery.SourceFileLoader('preload_dispvm_{branch}', {preload_script!r})",
            "spec = importlib.util.spec_from_loader(loader.name, loader)",
            "preload_mod = importlib.util.module_from_spec(spec)",
            "loader.exec_module(preload_mod)",
            "dom0 = FakeQube('dom0', 'AdminVM')",
            "good_dvm = FakeQube('default-dvm', 'AppVM', True, '2')",
            "ctrl_app = types.SimpleNamespace(domains=FakeDomains([dom0, good_dvm]), default_dispvm=good_dvm)",
            "qa_mod.Qubes = lambda: ctrl_app",
            "asyncio.run(preload_mod.main())",
            f"print(f'[{branch.upper()}_CONTROL] good_dvm_calls={{good_dvm.calls}}')",
            "assert len(good_dvm.calls) == 1",
            "import qubes.vm.appvm",
            "from qubes.vm.mix.dvmtemplate import DVMTemplateMixin",
            "from qubes.vm import dispvm as dispvm_mod",
            "good_dvm2 = FakeQube('default-dvm', 'AppVM', True, '2')",
            "bad_dvm = FakeQube('restored-dvm', 'AppVM', True, '9' * 4301)",
            "DVMTemplateMixin.on_feature_pre_set_preload_dispvm_max(bad_dvm, 'domain-feature-pre-set:preload-dispvm-max', 'preload-dispvm-max', '9' * 4301)",
            f"print(f'[{branch.upper()}_PRE_SET_VALIDATION] len=4301 accepted_by_isdigit=True')",
            "atk_app = types.SimpleNamespace(domains=FakeDomains([dom0, bad_dvm, good_dvm2]), default_dispvm=good_dvm2)",
            "qa_mod.Qubes = lambda: atk_app",
            "boot_err = None",
            "try:",
            "    asyncio.run(preload_mod.main())",
            "except ValueError as exc:",
            "    boot_err = str(exc)",
            f"print(f'[{branch.upper()}_BOOT_PRELOAD_CRASH] raised_ValueError={{boot_err is not None}} good_dvm_calls={{len(good_dvm2.calls)}} err={{boot_err!r}}')",
            "assert boot_err is not None and '4300' in boot_err and len(good_dvm2.calls) == 0",
            "suspend_err = None",
            "try:",
            "    dispvm_mod.get_preload_templates(atk_app)",
            "except ValueError as exc:",
            "    suspend_err = str(exc)",
            f"print(f'[{branch.upper()}_SUSPEND_SYNCED_COPY_CRASH] raised_ValueError={{suspend_err is not None}} err={{suspend_err!r}}')",
            "assert suspend_err is not None and '4300' in suspend_err",
        ]
    )
    r = subprocess.run([sys.executable, "-c", code], capture_output=True, text=True)
    sys.stdout.write(r.stdout)
    if r.stderr:
        sys.stderr.write(r.stderr)
    assert r.returncode == 0, f"{branch} failed rc={r.returncode}"


def main() -> None:
    h44, h43 = sha256(PRELOAD_R44), sha256(PRELOAD_R43)
    print(f"Parity preload-dispvm: r44={h44[:12]} r43={h43[:12]} identical={h44 == h43}")
    assert h44 == h43
    for br in ("r44", "r43"):
        run_tree_check(br)


if __name__ == "__main__":
    main()
