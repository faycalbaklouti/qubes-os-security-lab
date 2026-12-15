# scratch check for the judge, never committed
from unittest.mock import patch

from qubes_config.global_config.device_attachments import DevAttachmentHandler


def test_scratch_edit_unplugged_rule_shows_unknown_box(real_builder, test_qapp_devices):
    call = ("test-vm", "admin.vm.device.usb.Assigned", None, None)
    test_qapp_devices.expected_calls[call] += (
        "sys-usb+_ device_id='0781:5581:AA11:u080650' "
        "port_id='*' devclass='usb' "
        "backend_domain='sys-usb' mode='auto-attach' "
        "frontend_domain='test-vm'\n"
    ).encode()
    with patch("qubes_config.global_config.device_attachments.show_error"):
        handler = DevAttachmentHandler(test_qapp_devices, real_builder)
        auto_handler = handler.auto_attach_handler
        rows = [
            r
            for r in auto_handler.rule_list.get_children()
            if r.assignment_wrapper.assignments
            and r.assignment_wrapper.assignments[0].device_id == "0781:5581:AA11:u080650"
        ]
        assert len(rows) == 1
        print("SCRATCH_LABEL", repr(rows[0].dev_label.get_text()))
        auto_handler.rule_list.select_row(rows[0])
        auto_handler.edit_button.clicked()
        visible = auto_handler.edit_dialog.unknown_box.get_visible()
        sensitive = auto_handler.edit_dialog.dev_combo.get_sensitive()
        print("SCRATCH_EDIT unknown_box_visible=%s dev_combo_sensitive=%s" % (visible, sensitive))
        auto_handler.edit_dialog.cancel_button.clicked()
        assert visible
