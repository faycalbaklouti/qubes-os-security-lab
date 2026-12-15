"""Tests for the Qubes OS screen of Initial Setup (gui/spokes/qubes_os.py).

The real QubesOsSpoke and its check box classes run against small fake Gtk
widgets: refresh() is called when the screen is shown and apply() when the
user leaves it, as anaconda does. GTK, anaconda, dasbus and pyudev are
replaced by stubs, so no display or installer environment is needed.
"""

import importlib.util
import os
import pathlib
import sys
import types
from unittest import mock

import pytest

REPO = pathlib.Path(os.environ["ADDON_REPO"]).resolve()
SPOKE = REPO / "org_qubes_os_initial_setup" / "gui" / "spokes" / "qubes_os.py"

KEYBOARD = "choice_allow_usb_keyboard"
SYS_USB = "choice_usb"

# Initial Setup service state (service/qubes.py) on a machine with one USB
# keyboard, under the D-Bus property names that the spoke reads and writes.
SERVICE_DEFAULTS = {
    "TemplatesAliases": {"debian-13-xfce": "Debian 13", "fedora-44-xfce": "Fedora 44"},
    "TemplatesToInstall": ["debian-13-xfce", "fedora-44-xfce"],
    "DefaultTemplate": "fedora-44-xfce",
    "WhonixAvailable": False,
    "DispPreloadAvailable": True,
    "UsbvmAvailable": True,
    "LvmSetup": False,
    "SystemVms": True,
    "DispFirewallvmAndUsbvm": True,
    "DispNetvm": False,
    "DispPreload": True,
    "DefaultVms": True,
    "WhonixVms": False,
    "WhonixDefault": False,
    "Usbvm": True,
    "UsbvmWithNetvm": False,
    "AllowUsbMouse": False,
    "AllowUsbKeyboard": True,
    "UsbKeyboardsDetected": ["Example USB Keyboard"],
    "Skip": False,
}
NO_USB_KEYBOARD = {"UsbKeyboardsDetected": [], "AllowUsbKeyboard": False}


class FakeWidget:
    """Gtk widget: tracks sensitivity and emits the signals the spoke uses."""

    def __init__(self, *args, **kwargs):
        self.handlers = {}
        self.sensitive = True

    def __getattr__(self, name):
        # layout calls that do not matter here (pack_start, set_padding, ...)
        return lambda *args, **kwargs: None

    def connect(self, signal, callback, *args):
        self.handlers.setdefault(signal, []).append((callback, args))

    def emit(self, signal):
        for callback, args in self.handlers.get(signal, []):
            callback(self, *args)

    def set_sensitive(self, sensitive):
        if bool(sensitive) != self.sensitive:  # like Gtk, notify changes only
            self.sensitive = bool(sensitive)
            self.emit("notify::sensitive")

    def get_sensitive(self):
        return self.sensitive


class FakeCheckButton(FakeWidget):
    """Gtk.CheckButton: emits "toggled" when its tick changes."""

    def __init__(self, label=None):
        super().__init__()
        self.label = label
        self.active = False

    def set_active(self, active):
        if bool(active) != self.active:
            self.active = bool(active)
            self.emit("toggled")

    def get_active(self):
        return self.active

    def click(self):
        """A click by the user; a greyed-out box cannot be clicked."""
        assert self.sensitive, "the user cannot click a greyed-out box"
        self.set_active(not self.active)


class FakeComboBoxText(FakeWidget):
    """Gtk.ComboBoxText: emits "changed" when the active item changes."""

    def __init__(self):
        super().__init__()
        self.items = []
        self.index = -1

    def append_text(self, text):
        self.items.append(text)

    def remove_all(self):
        self.items = []
        self._select(-1)

    def set_active(self, index):
        self._select(index if 0 <= index < len(self.items) else -1)

    def get_active_text(self):
        return self.items[self.index] if self.index >= 0 else None

    def _select(self, index):
        if index != self.index:
            self.index = index
            self.emit("changed")


class FakeNormalSpoke:
    """anaconda's NormalSpoke, reduced to what QubesOsSpoke.__init__ uses."""

    def __init__(self, data, storage, payload):
        self.builder = types.SimpleNamespace(get_object=lambda name: FakeWidget())


class FakeFirstbootOnlySpokeMixIn:
    """anaconda's FirstbootOnlySpokeMixIn; nothing of it is used here."""


def stub_modules():
    """Modules that qubes_os.py imports and that only exist in the installer."""
    gtk = types.SimpleNamespace(
        Alignment=FakeWidget,
        Box=FakeWidget,
        CheckButton=FakeCheckButton,
        ComboBoxText=FakeComboBoxText,
        IconTheme=mock.Mock(),
        Image=mock.Mock(),
        Label=FakeWidget,
    )
    contents = {
        "gi": {"require_version": lambda *args: None},
        "gi.repository": {"Gtk": gtk},
        "pyanaconda.core.dbus": {"DBus": None},
        "pyanaconda.modules.common.constants.namespaces": {"ADDONS_NAMESPACE": ()},
        "pyanaconda.ui.categories.system": {"SystemCategory": None},
        "pyanaconda.ui.common": {
            "FirstbootOnlySpokeMixIn": FakeFirstbootOnlySpokeMixIn
        },
        "pyanaconda.ui.gui.spokes": {"NormalSpoke": FakeNormalSpoke},
        "dasbus.identifier": {"DBusServiceIdentifier": mock.Mock},
        "pyudev": {"Device": None},
    }
    modules = {}
    for name, attributes in contents.items():
        modules[name] = types.ModuleType(name)
        vars(modules[name]).update(attributes)
    return modules


def load_spoke_module():
    """Import gui/spokes/qubes_os.py against the stubs above."""
    spec = importlib.util.spec_from_file_location("qubes_os_spoke", SPOKE)
    module = importlib.util.module_from_spec(spec)
    with (
        mock.patch.dict(sys.modules, stub_modules()),
        mock.patch.object(sys, "path", [str(REPO), *sys.path]),
    ):
        spec.loader.exec_module(module)
    return module


@pytest.fixture(name="open_screen")
def fixture_open_screen():
    """open_screen(**state) shows the screen and returns (spoke, service)."""
    spoke_module = load_spoke_module()  # a fresh module has no stale choices

    def open_screen(**state):
        service = types.SimpleNamespace(**{**SERVICE_DEFAULTS, **state})
        with (
            mock.patch.object(spoke_module, "QUBES_INITIAL_SETUP") as identifier,
            mock.patch.object(spoke_module.QubesOsSpoke, "init_cache"),
        ):
            identifier.get_proxy.return_value = service
            spoke = spoke_module.QubesOsSpoke(data=None, storage=None, payload=None)
        spoke.refresh()  # anaconda refreshes a spoke each time it is shown
        return spoke, service

    return open_screen


def click(spoke, *boxes):
    """Click check boxes of the screen, in this order, as the user would."""
    for box in boxes:
        getattr(spoke, box).widget.click()


@pytest.mark.parametrize(
    "box, prop",
    [
        (KEYBOARD, "AllowUsbKeyboard"),
        ("choice_allow_usb_mouse", "AllowUsbMouse"),
        ("choice_disp_preload", "DispPreload"),
    ],
)
def test_apply_saves_an_unticked_box(open_screen, box, prop):
    spoke, service = open_screen(**{prop: True})
    assert getattr(spoke, box).widget.get_active()
    click(spoke, box)
    spoke.apply()
    assert getattr(service, prop) is False


@pytest.mark.parametrize(
    "state, clicks, ticked",
    [
        pytest.param({}, [], True, id="detected-left-ticked"),
        pytest.param({}, [KEYBOARD], False, id="detected-user-unticks"),
        pytest.param(NO_USB_KEYBOARD, [], False, id="undetected-left-unticked"),
        pytest.param(NO_USB_KEYBOARD, [KEYBOARD], True, id="undetected-user-ticks"),
    ],
)
def test_apply_saves_the_usb_keyboard_box(open_screen, state, clicks, ticked):
    """The saved choice is the tick the user sees when leaving the screen."""
    spoke, service = open_screen(**state)
    click(spoke, *clicks)
    assert getattr(spoke, KEYBOARD).widget.get_active() is ticked
    spoke.apply()
    assert service.AllowUsbKeyboard is ticked
