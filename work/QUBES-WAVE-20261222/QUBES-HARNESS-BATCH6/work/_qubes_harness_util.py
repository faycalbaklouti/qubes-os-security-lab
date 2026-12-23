import sys
import types

if "qubesdb" not in sys.modules:
    _qdb_mod = types.ModuleType("qubesdb")
    class _QdbErr(Exception):
        pass
    class _FakeQdb:
        def __init__(self, *a, **kw):
            self.store = {}
        def write(self, k, v):
            if len(k) >= 64:
                raise _QdbErr(0, "Error")
            b = v.encode() if isinstance(v, str) else bytes(v)
            if len(b) >= 3072:
                raise _QdbErr(0, "Error")
            self.store[k] = b
        def read(self, k):
            return self.store.get(k)
        def rm(self, k):
            if k.endswith("/"):
                for key in [x for x in list(self.store) if x.startswith(k)]:
                    del self.store[key]
            else:
                self.store.pop(k, None)
        def list(self, prefix=""):
            return [k for k in self.store if k.startswith(prefix)]
        def multiread(self, prefix=""):
            return {k: v for k, v in self.store.items() if k.startswith(prefix)}
        def watch(self, k):
            pass
    _qdb_mod.Error = _QdbErr
    _qdb_mod.QubesDB = _FakeQdb
    sys.modules["qubesdb"] = _qdb_mod

#!/usr/bin/env python3
import asyncio
import os
import shutil
import tempfile
import unittest.mock
import libvirt

def make_qubes_app(work_root):
    import qubes
    import qubes.app
    import qubes.config
    import qubes.ext

    tmpdir = tempfile.mkdtemp(prefix="qapp_", dir=work_root)
    xml_path = os.path.join(tmpdir, "qubes.xml")
    patches = [
        unittest.mock.patch.dict(qubes.config.system_path, {
            "qubes_base_dir": tmpdir,
            "qubes_appvms_dir": os.path.join(tmpdir, "appvms"),
            "qubes_templates_dir": os.path.join(tmpdir, "vm-templates"),
            "qubes_servicevms_dir": os.path.join(tmpdir, "servicevms"),
            "qubes_store_filename": xml_path,
        }),
        unittest.mock.patch("qubes.config.qubes_base_dir", tmpdir),
        unittest.mock.patch.dict(
            qubes.config.defaults["pool_configs"]["varlibqubes"],
            {"dir_path": tmpdir},
        ),
        unittest.mock.patch("qubes.app.validate_kernel", lambda obj, key, value: None),
    ]
    for p in patches:
        p.start()

    for sub in ("appvms", "vm-templates", "servicevms", "vm-kernels"):
        os.makedirs(os.path.join(tmpdir, sub), exist_ok=True)

    exts = qubes.ext.get_extensions()

    app = qubes.Qubes(xml_path, load=False, offline_mode=True)
    app.vmm = unittest.mock.Mock(spec=qubes.app.VMMConnection)
    app.vmm.offline_mode = True
    libvirt_attrs = {
        "libvirt_conn.lookupByUUID.return_value.isActive.return_value": False,
        "libvirt_conn.lookupByUUID.return_value.state.return_value": [
            libvirt.VIR_DOMAIN_SHUTOFF
        ],
    }
    app.vmm.configure_mock(**libvirt_attrs)
    app.load_initial_values()

    loop = asyncio.new_event_loop()
    asyncio.set_event_loop(loop)
    loop.run_until_complete(app.setup_pools())
    app.default_kernel = "1.0"
    app.default_netvm = None
    app.default_pool = "varlibqubes"

    app.add_new_vm("TemplateVM", label="black", name="fedora-tpl")
    app.default_template = "fedora-tpl"

    def cleanup():
        try:
            app.close()
        except Exception:
            pass
        try:
            loop.close()
        except Exception:
            pass
        for p in reversed(patches):
            try:
                p.stop()
            except Exception:
                pass
        shutil.rmtree(tmpdir, ignore_errors=True)

    return app, loop, tmpdir, exts, cleanup
