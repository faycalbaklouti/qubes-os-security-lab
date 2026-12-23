#!/usr/bin/env python3
import asyncio
import qubes.ext.core_features as cf

ext = cf.CoreFeatures()
class FakeVM:
    def __init__(self):
        self.features = {}
        self.log = type("L", (), {"warning": lambda *a: None, "info": lambda *a: None})()

vm = FakeVM()
asyncio.run(ext.qubes_features_request(vm, "features-request", {
    "boot-mode.kernelopts.m1": "",
    "boot-mode.default-user.m1": "-x",
    "boot-mode.active": "m1",
}))
print("CoreFeatures stored features:", vm.features)
assert vm.features.get("boot-mode.default-user.m1") == "-x"
assert vm.features.get("boot-mode.active") == "m1"
print("CONFIRMED: CoreFeatures.qubes_features_request accepts leading-dash boot-mode.default-user.m1='-x' for TemplateVM/StandaloneVM (no template attr).")
