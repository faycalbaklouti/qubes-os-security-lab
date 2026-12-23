#!/usr/bin/env python3
import sys, asyncio, logging, types

def test_tree(label, admin_root, qrexec_root):
    sys.path.insert(0, admin_root)
    sys.path.insert(0, qrexec_root)
    import qubes.exc
    import qubes.events
    import qubes.api
    import qubes.api.admin
    import qubes.api.misc
    from qubes.ext.supported_features import SupportedFeaturesExtension
    from qubes.ext.core_features import CoreFeatures
    from qubes.ext.services import ServicesExtension

    class FakeQDB:
        def __init__(self, data):
            self.data = dict(data)
        def list(self, prefix):
            return [k for k in self.data if k.startswith(prefix)]
        def read(self, key):
            return self.data[key]

    class FakeVM(qubes.events.Emitter):
        def __init__(self, name, has_template=False, qdb_data=None):
            super().__init__()
            self.events_enabled = True
            self.name = name
            if has_template:
                self.template = object()
            self.features = {}
            self.log = logging.getLogger(name)
            self.untrusted_qdb = FakeQDB(qdb_data or {})
            self.is_running = lambda: True

    dom0 = FakeVM("dom0", has_template=False)
    app = types.SimpleNamespace(save=lambda: None, domains={})

    sf_ext = SupportedFeaturesExtension()
    cf_ext = CoreFeatures()
    sv_ext = ServicesExtension()

    async def call_features_req(api_obj):
        try:
            await api_obj.qubes_features_request()
        except TypeError:
            await api_obj.qubes_features_request(untrusted_payload=b"")

    async def run():
        appvm = FakeVM("untrusted-appvm", has_template=True, qdb_data={
            "/features-request/supported-rpc.a/b": b"1",
            "/features-request/supported-rpc.a:b": b"1",
            "/features-request/supported-rpc.a@b": b"1",
        })
        appvm.add_handler("features-request", sf_ext.supported_rpc)
        api_app = qubes.api.misc.QubesMiscAPI.__new__(qubes.api.misc.QubesMiscAPI)
        api_app.app = app
        api_app.src = appvm
        api_app.dest = dom0
        api_app.arg = ""
        await call_features_req(api_app)
        print(f"[{label}] AppVM accepted supported-rpc keys: {sorted(appvm.features.keys())}")
        assert "supported-rpc.a/b" in appvm.features
        assert "supported-rpc.a:b" in appvm.features
        assert "supported-rpc.a@b" in appvm.features

        standalone = FakeVM("untrusted-standalone", has_template=False, qdb_data={
            "/features-request/supported-feature.x/y:z@w": b"1",
            "/features-request/supported-service.svc/a:b@c": b"1",
            "/features-request/boot-mode.kernelopts.a/b:c@d": b"quiet",
            "/features-request/boot-mode.name.a/b:c@d": b"MyMode",
            "/features-request/boot-mode.default-user.a/b:c@d": b"user",
        })
        standalone.add_handler("features-request", sf_ext.supported_features)
        standalone.add_handler("features-request", sv_ext.supported_services)
        standalone.add_handler("features-request", cf_ext.qubes_features_request)
        api_sa = qubes.api.misc.QubesMiscAPI.__new__(qubes.api.misc.QubesMiscAPI)
        api_sa.app = app
        api_sa.src = standalone
        api_sa.dest = dom0
        api_sa.arg = ""
        await call_features_req(api_sa)
        print(f"[{label}] StandaloneVM accepted keys: {sorted(standalone.features.keys())}")
        assert "supported-feature.x/y:z@w" in standalone.features
        assert "supported-service.svc/a:b@c" in standalone.features
        assert "boot-mode.kernelopts.a/b:c@d" in standalone.features
        assert "boot-mode.name.a/b:c@d" in standalone.features
        assert "boot-mode.default-user.a/b:c@d" in standalone.features

        app.domains = {"dom0": dom0, "untrusted-appvm": appvm, "untrusted-standalone": standalone}
        all_poisoned = sorted(set(appvm.features.keys()) | set(standalone.features.keys()))
        if hasattr(qubes.api.admin, "_validate_feature_name"):
            rejected_count = 0
            for k in all_poisoned:
                try:
                    qubes.api.admin._validate_feature_name(k)
                except qubes.exc.ProtocolError:
                    rejected_count += 1
            print(f"[{label}] admin._validate_feature_name rejected {rejected_count}/{len(all_poisoned)} stored keys with ProtocolError")
            assert rejected_count == len(all_poisoned)

        api_rejected = 0
        for k in all_poisoned:
            try:
                qubes.api.AbstractQubesAPI(app, b"dom0", b"admin.vm.feature.Remove", b"untrusted-appvm", k.encode("ascii"))
            except qubes.exc.ProtocolError:
                api_rejected += 1
        print(f"[{label}] AbstractQubesAPI.__init__ rejected {api_rejected}/{len(all_poisoned)} stored keys with ProtocolError")
        assert api_rejected == len(all_poisoned)
        print(f"[{label}] PASS: reproduced unvalidated feature keys (/, :, @) accepted via qubes.FeaturesRequest and rejected by Admin API")

    asyncio.run(run())

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
