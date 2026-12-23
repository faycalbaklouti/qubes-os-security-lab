#!/usr/bin/env python3
import sys, logging

def test_tree(label, admin_root, qrexec_root):
    sys.path.insert(0, admin_root)
    sys.path.insert(0, qrexec_root)
    from qubes.ext.windows import WindowsFeatures

    class FakeFeatures(dict):
        def check_with_template(self, feature, default=None):
            return self.get(feature, default)

    class FakeVM:
        def __init__(self, name, template=None):
            self.name = name
            self.template = template
            self.features = FakeFeatures({"os": "Linux"})
            self.maxmem = 4000
            self.qrexec_timeout = 60
            self.log = logging.getLogger(name)

    ext = WindowsFeatures()

    appvm = FakeVM("normal-appvm", template=object())
    ext.qubes_features_request(appvm, "features-request", {"os": "Windows", "qrexec": "1"})
    print(f"[{label}] control AppVM (template!=None): os={appvm.features['os']!r}, maxmem={appvm.maxmem}, qrexec_timeout={appvm.qrexec_timeout}")
    assert appvm.features["os"] == "Linux"
    assert appvm.maxmem == 4000

    for kind in ("StandaloneVM", "TemplateVM"):
        vm = FakeVM(f"linux-{kind.lower()}", template=None)
        ext.qubes_features_request(vm, "features-request", {"os": "Windows", "qrexec": "1"})
        print(f"[{label}] {kind} AFTER spoofed features-request: os={vm.features['os']!r}, rpc-clipboard={vm.features.get('rpc-clipboard')}, maxmem={vm.maxmem}, qrexec_timeout={vm.qrexec_timeout}, stubdom-qrexec={vm.features.get('stubdom-qrexec')}, audio-model={vm.features.get('audio-model')!r}, timezone={vm.features.get('timezone')!r}, no-monitor-layout={vm.features.get('no-monitor-layout')}")
        assert vm.features["os"] == "Windows"
        assert vm.features["rpc-clipboard"] is True
        assert vm.maxmem == 0
        assert vm.qrexec_timeout == 6000
        assert vm.features["stubdom-qrexec"] is True
        assert vm.features["audio-model"] == "ich6"
        assert vm.features["timezone"] == "localtime"
        assert vm.features["no-monitor-layout"] is True

    print(f"[{label}] PASS: reproduced WindowsFeatures overwrite on StandaloneVM and TemplateVM")

if __name__ == "__main__":
    test_tree(sys.argv[1], sys.argv[2], sys.argv[3])
