import os
import sys
import unittest.mock
import lxml.etree

WORK = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, WORK)
from _qubes_harness_util import make_qubes_app
import qubes.api.admin
import qubes.exc
import qubes.ext.vm_config
import qubes.ext.custom_persist

def run_tree(rel):
    app, loop, tmpdir, exts, cleanup = make_qubes_app(WORK)
    try:
        caller = app.add_new_vm("AppVM", label="red", name="mgmt-caller")
        vm_a = app.add_new_vm("AppVM", label="green", name="vm-prop-target")
        vm_b = app.add_new_vm("AppVM", label="blue", name="vm-unrelated")
        app.save()

        prop_exc = None
        try:
            api_p = qubes.api.admin.QubesAdminAPI(
                app, b"mgmt-caller", b"admin.vm.property.Set", b"vm-prop-target", b"kernelopts"
            )
            loop.run_until_complete(api_p.execute(untrusted_payload=b"nopat"))
        except Exception as exc:
            prop_exc = f"{type(exc).__name__}: {exc}"

        unrelated_save_exc = None
        try:
            api_tag = qubes.api.admin.QubesAdminAPI(
                app, b"mgmt-caller", b"admin.vm.tag.Set", b"vm-unrelated", b"innocent-tag"
            )
            loop.run_until_complete(api_tag.execute(untrusted_payload=b""))
        except Exception as exc:
            unrelated_save_exc = f"{type(exc).__name__}: {exc}"

        vm_prop_snapshot = vm_a.kernelopts
        vm_a.kernel = ".."
        dotdot_kernel = vm_a.kernel
        vm_a.kernelopts = "nopat"
        app.save()

        print(f"[{rel}] Q43-D-0053-03: property.Set(0x0b) raised={prop_exc!r} kernelopts_in_mem_has_0x0b={chr(11) in vm_prop_snapshot}")
        print(f"[{rel}] Q43-D-0053-03: subsequent unrelated tag.Set save_failed={unrelated_save_exc is not None} "
              f"kernel_dotdot_accepted={dotdot_kernel == '..'}")

        vm_f = app.add_new_vm("AppVM", label="orange", name="vm-feat-target")
        app.save()

        bad_feats = [
            ("vm-config.-opt", b"val1"),
            ("vm-config..", b"val2"),
            ("vm-config." + "k" * 55, b"val3"),
            ("custom-persist.bad", b"invalid:format:extra:cols:here"),
        ]
        rejected = []
        for fname, fval in bad_feats:
            try:
                api_f = qubes.api.admin.QubesAdminAPI(
                    app, b"mgmt-caller", b"admin.vm.feature.Set", b"vm-feat-target", fname.encode()
                )
                loop.run_until_complete(api_f.execute(untrusted_payload=fval))
                rejected.append((fname, "NO_ERR"))
            except Exception as exc:
                rejected.append((fname, type(exc).__name__))

        in_mem_after_reject = [fname for fname, _ in bad_feats if fname in vm_f.features]

        api_save = qubes.api.admin.QubesAdminAPI(
            app, b"mgmt-caller", b"admin.vm.tag.Set", b"vm-feat-target", b"trigger-save"
        )
        loop.run_until_complete(api_save.execute(untrusted_payload=b""))

        tree = lxml.etree.parse(app.store)
        persisted_xml_feats = tree.xpath("//domain[properties/property[@name='name']='vm-feat-target']/features/feature/@name")

        vmc_ext = [e for e in exts if isinstance(e, qubes.ext.vm_config.VMConfig)][0]
        cp_ext = [e for e in exts if isinstance(e, qubes.ext.custom_persist.CustomPersist)][0]

        import qubesdb
        fake_qdb = qubesdb.QubesDB()
        qdb_err = None
        with unittest.mock.patch.object(type(vm_f), "untrusted_qdb", new_callable=unittest.mock.PropertyMock, return_value=fake_qdb):
            try:
                vmc_ext.on_domain_qdb_create(vm_f, "domain-qdb-create")
            except Exception as exc:
                qdb_err = f"{type(exc).__name__}{exc.args}"
        written_qdb_keys = sorted(fake_qdb.store.keys())

        cp_err = None
        try:
            cp_ext.on_domain_qdb_create(vm_f, "domain-qdb-create")
        except Exception as exc:
            cp_err = f"{type(exc).__name__}: {exc}"

        print(f"[{rel}] Q43-D-0054-02: feature.Set rejections={rejected}")
        print(f"[{rel}] Q43-D-0054-02: retained_in_mem={len(in_mem_after_reject)}/4 persisted_to_qubes_xml={sorted(persisted_xml_feats)}")
        print(f"[{rel}] Q43-D-0054-02: on_domain_qdb_create vm_config_written={written_qdb_keys} vm_config_oversize_err={qdb_err} custom_persist_startup_err={cp_err!r}")
    finally:
        cleanup()

if __name__ == "__main__":
    run_tree(sys.argv[1])
