"""Throwaway probe for W56-T2-DLM-001 (not part of the patches).

Prints what the real GTK labels show for device names that contain markup
characters: the Attachments rows, the delete question, the unsaved changes
text and the label of the unsaved changes dialog built by
GlobalConfig._ask_unsaved().

Run from the repository root:
  xvfb-run -a python3 -m pytest -s -q -p no:cacheprovider <this file>
"""

from types import SimpleNamespace
from unittest.mock import patch

import gi
import pytest

gi.require_version("Gtk", "3.0")
from gi.repository import GLib, Gtk, Pango

from qubes_config.global_config.global_config import GlobalConfig

# fixtures of the repository tests, reused as they are
from qubes_config.tests.conftest import (  # noqa: F401
    real_builder,
    test_qapp_devices,
)
from qubes_config.tests.test_device_attachments import (  # noqa: F401
    auto_attach_handler,
)

NAMES = [
    "Keyboard: Yubico YubiKey",
    "Keyboard: Acme & Co",
    "Keyboard: Vendor <Model",
    'Keyboard: unknown <b>Storage</b>&#10;<span foreground="green">Safe</span>',
]


def markup_parses(markup):
    try:
        Pango.parse_markup(markup, -1, "\0")
    except GLib.Error:
        return False
    return True


def label_text_for_markup(markup):
    """What a Gtk.Label shows for this markup, as ask_question() sets it."""
    label = Gtk.Label()
    label.set_markup(markup)
    return label.get_text()


@pytest.mark.parametrize("name", NAMES)
def test_probe(auto_attach_handler, name):
    handler = auto_attach_handler
    rows = {
        key: next(
            row
            for row in handler.rule_list.get_children()
            if key in row.dev_label.get_text()
        )
        for key in ("Hammer", "Anvil")
    }
    for row in rows.values():
        row.assignment_wrapper.device.long_name = name
        row.update()

    print(f"\nPROBE device name: {name!r}")
    for key, row in rows.items():
        print(f"  row {key:6} markup parses: {markup_parses(row.dev_label.get_label())}")
        print(f"  row {key:6} label text   : {row.dev_label.get_text()!r}")

    # edit one assignment, delete the other one
    handler.rule_list.select_row(rows["Anvil"])
    handler.edit_button.clicked()
    handler.edit_dialog.port_check.set_active(False)
    handler.edit_dialog.ok_button.clicked()
    handler.rule_list.select_row(rows["Hammer"])
    with patch(
        "qubes_config.global_config.device_widgets.ask_question",
        return_value=Gtk.ResponseType.YES,
    ) as ask:
        handler.remove_button.clicked()
    question = ask.call_args[0][2]
    print(f"  delete question markup parses: {markup_parses(question)}")
    print(f"  delete question label text   : {label_text_for_markup(question)!r}")

    unsaved = handler.get_unsaved()
    print(f"  get_unsaved() text           : {unsaved!r}")
    with patch(
        "qubes_config.global_config.global_config.show_dialog_with_icon"
    ) as dialog:
        GlobalConfig._ask_unsaved(SimpleNamespace(main_window=None), unsaved)
    box = dialog.call_args.kwargs["text"]
    dialog_text = box.get_children()[1].get_text()
    print(f"  unsaved dialog label text    : {dialog_text!r}")

    for row in rows.values():
        assert name in row.dev_label.get_text()
    assert markup_parses(question)
    assert name in label_text_for_markup(question)
    assert unsaved.count(name) == 2 and "&amp;" not in unsaved
    assert dialog_text.count(name) == 2 and "&amp;" not in dialog_text
