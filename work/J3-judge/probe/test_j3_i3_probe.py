"""J3 judge probe for kit i-3: what apply() saves for a few click sequences.

Uses the kit's harness (real spoke code, fake Gtk). Prints only; run against
stock, the kit commit, PR #27, and PR #27 + the kit commit.
"""
import os
import sys

sys.path.insert(0, os.environ["KIT_TESTS"])
from test_qubes_os_spoke import (  # noqa: E402,F401
    fixture_open_screen,
    click,
    KEYBOARD,
    SYS_USB,
)


def _state(spoke, service):
    box = getattr(spoke, KEYBOARD).widget
    return "sys-usb=%s keyboard saved=%s (box ticked=%s, greyed=%s)" % (
        service.Usbvm,
        service.AllowUsbKeyboard,
        box.get_active(),
        not box.get_sensitive(),
    )


def test_s1_untick_sys_usb(open_screen):
    spoke, service = open_screen()
    click(spoke, SYS_USB)
    spoke.apply()
    print("\nJ3I3 | S1 keyboard detected; untick sys-usb; Done | " + _state(spoke, service))


def test_s2_untick_then_retick_sys_usb(open_screen):
    spoke, service = open_screen()
    click(spoke, SYS_USB)
    spoke.apply()
    spoke.refresh()  # the user opens the screen again
    click(spoke, SYS_USB)
    spoke.apply()
    print("\nJ3I3 | S2 as S1; reopen; tick sys-usb again; Done | " + _state(spoke, service))


def test_s3_untick_keyboard(open_screen):
    spoke, service = open_screen()
    click(spoke, KEYBOARD)
    spoke.apply()
    print("\nJ3I3 | S3 keyboard detected; untick keyboard; Done | " + _state(spoke, service))


def test_s4_defaults(open_screen):
    spoke, service = open_screen()
    spoke.apply()
    print("\nJ3I3 | S4 keyboard detected; change nothing; Done | " + _state(spoke, service))
