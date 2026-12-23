import os
import sys
import types

WORK_DIR = "<lanes>/QUBES-HARNESS-BATCH2/work"
PYMETA_DIR = os.path.join(WORK_DIR, "pymeta")
R44_ROOT = "<lanes>/qubeswave/trees/r44"

DIST_ENTRY_POINTS = {
    "qubes-4.4.0.dist-info": """[qubes.vm]
AppVM = qubes.vm.appvm:AppVM
TemplateVM = qubes.vm.templatevm:TemplateVM
StandaloneVM = qubes.vm.standalonevm:StandaloneVM
AdminVM = qubes.vm.adminvm:AdminVM
DispVM = qubes.vm.dispvm:DispVM
RemoteVM = qubes.vm.remotevm:RemoteVM

[qubes.ext]
qubes.ext.admin = qubes.ext.admin:AdminExtension
qubes.ext.audio = qubes.ext.audio:AUDIO
qubes.ext.backup_restore = qubes.ext.backup_restore:BackupRestoreExtension
qubes.ext.block = qubes.ext.block:BlockDeviceExtension
qubes.ext.core_features = qubes.ext.core_features:CoreFeatures
qubes.ext.custom_persist = qubes.ext.custom_persist:CustomPersist
qubes.ext.gui = qubes.ext.gui:GUI
qubes.ext.pci = qubes.ext.pci:PCIDeviceExtension
qubes.ext.r3compatibility = qubes.ext.r3compatibility:R3Compatibility
qubes.ext.relay = qubes.ext.relay:Relay
qubes.ext.services = qubes.ext.services:ServicesExtension
qubes.ext.supported_features = qubes.ext.supported_features:SupportedFeaturesExtension
qubes.ext.vm_config = qubes.ext.vm_config:VMConfig
qubes.ext.windows = qubes.ext.windows:WindowsFeatures

[qubes.devices]
pci = qubes.ext.pci:PCIDevice
block = qubes.ext.block:BlockDevice

[qubes.storage]
file = qubes.storage.file:FilePool
file-reflink = qubes.storage.reflink:ReflinkPool
linux-kernel = qubes.storage.kernels:LinuxKernel
lvm_thin = qubes.storage.lvm:ThinPool
callback = qubes.storage.callback:CallbackPool
zfs = qubes.storage.zfs:ZFSPool
""",
    "qubesusbproxy-4.4.0.dist-info": """[qubes.ext]
usbproxy = qubesusbproxy.core3ext:USBDeviceExtension

[qubes.devices]
usb = qubesusbproxy.core3ext:USBDevice
""",
    "qubesguidaemon-4.4.0.dist-info": """[qubes.ext]
mic = qubesguidaemon.mic:MicDeviceExtension

[qubes.devices]
mic = qubesguidaemon.mic:MicDevice
""",
}


class InMemoryQubesDB:
    _stores = {}

    def __init__(self, target=None):
        self.target = target
        self._data = InMemoryQubesDB._stores.setdefault(target, {})

    def read(self, path):
        return self._data.get(path)

    def write(self, path, value):
        if isinstance(value, str):
            value = value.encode()
        self._data[path] = value
        return True

    def rm(self, path):
        if path.endswith("/"):
            for k in [k for k in list(self._data) if k.startswith(path)]:
                del self._data[k]
        else:
            self._data.pop(path, None)
        return True

    def list(self, path):
        return sorted(k for k in self._data if k.startswith(path))

    def multiread(self, path):
        return {k: v for k, v in self._data.items() if k.startswith(path)}

    def watch(self, path):
        return True

    def unwatch(self, path):
        return True

    def close(self):
        return None


def install_qubesdb_stub():
    if "qubesdb" in sys.modules:
        return
    mod = types.ModuleType("qubesdb")

    class Error(Exception):
        pass

    class DisconnectedError(Error):
        pass

    mod.Error = Error
    mod.DisconnectedError = DisconnectedError
    mod.QubesDB = InMemoryQubesDB
    sys.modules["qubesdb"] = mod


def setup_r44_paths(include_usb=True, include_gui=True):
    install_qubesdb_stub()
    for dist_name, ep_text in DIST_ENTRY_POINTS.items():
        d = os.path.join(PYMETA_DIR, dist_name)
        os.makedirs(d, exist_ok=True)
        with open(os.path.join(d, "METADATA"), "w") as f:
            pkg, ver = dist_name.removesuffix(".dist-info").rsplit("-", 1)
            f.write(f"Metadata-Version: 2.1\nName: {pkg}\nVersion: {ver}\n")
        with open(os.path.join(d, "entry_points.txt"), "w") as f:
            f.write(ep_text)

    paths = [
        PYMETA_DIR,
        os.path.join(R44_ROOT, "qubes-core-admin"),
        os.path.join(R44_ROOT, "qubes-core-qrexec"),
    ]
    if include_usb:
        paths.append(os.path.join(R44_ROOT, "qubes-app-linux-usb-proxy"))
    if include_gui:
        paths.append(os.path.join(R44_ROOT, "qubes-gui-daemon"))
    for p in reversed(paths):
        if p not in sys.path:
            sys.path.insert(0, p)
