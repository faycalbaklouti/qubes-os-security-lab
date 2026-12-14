# Defensive regression test for EXP-U14-04:
# Global Config QMemManHelper /etc/qubes/qmemman.conf corruption, MemoryHandler &
# UpdatesHandler post-save reset revert, UpdateProxy.is_changed non-Whonix slice,
# and GlobalConfig._ok closing on save failure.
from configparser import ConfigParser
from unittest.mock import MagicMock, patch

from qubes_config.global_config.basics_handler import MemoryHandler, QMemManHelper
from qubes_config.global_config.global_config import GlobalConfig
from qubes_config.global_config.policy_manager import PolicyManager
from qubes_config.global_config.updates_handler import UpdateProxy, UpdatesHandler


def test_qmemman_helper_save_values_with_commented_defaults_does_not_corrupt_conf(
    tmp_path,
):
    """Shipped /etc/qubes/qmemman.conf has [global] with commented defaults
    (#vm-min-mem = 200MiB). Saving via QMemManHelper must write valid 'key = value'
    lines instead of bare dictionary keys that break ConfigParser."""
    conf = tmp_path / "qmemman.conf"
    conf.write_text(
        "# The Qubes qmemman configuration\n"
        "[global]\n"
        "#vm-min-mem = 200MiB\n"
        "#dom0-mem-boost = 350MiB\n"
        "cache-margin-factor = 1.3\n",
        encoding="utf-8",
    )
    helper = QMemManHelper()
    helper.QMEMMAN_CONFIG_PATH = str(conf)

    # Reading when keys are commented under [global] must fall back to defaults, not raise NoOptionError
    assert helper.get_values() == {"vm-min-mem": 200, "dom0-mem-boost": 350}

    helper.save_values({"vm-min-mem": 300, "dom0-mem-boost": 500})

    parsed = ConfigParser()
    parsed.read(str(conf))
    assert parsed.get("global", "vm-min-mem") == "300MiB"
    assert parsed.get("global", "dom0-mem-boost") == "500MiB"
    assert helper.get_values() == {"vm-min-mem": 300, "dom0-mem-boost": 500}


def test_memory_handler_preserves_saved_values_across_post_save_reset(
    tmp_path, real_builder
):
    """GlobalConfig.perform_save calls page.save() followed immediately by page.reset().
    MemoryHandler must update initial_values on save() so reset() does not snap back."""
    conf = tmp_path / "qmemman.conf"
    conf.write_text(
        "[global]\nvm-min-mem = 200MiB\ndom0-mem-boost = 350MiB\n",
        encoding="utf-8",
    )
    with patch.object(QMemManHelper, "QMEMMAN_CONFIG_PATH", str(conf)):
        handler = MemoryHandler(real_builder)
        handler.min_memory_spin.set_value(250)
        handler.dom0_memory_spin.set_value(450)
        assert handler.is_changed()

        handler.save()
        handler.reset()  # mirrors GlobalConfig.perform_save()

        assert int(handler.min_memory_spin.get_value()) == 250
        assert int(handler.dom0_memory_spin.get_value()) == 450
        assert not handler.is_changed()


def test_update_proxy_non_whonix_is_changed_and_dom0_updatevm_post_save_reset(
    real_builder, test_qapp
):
    """On a non-Whonix system (1 default @type:TemplateVM rule, 1 exception rule),
    UpdateProxy.is_changed() must be False when untouched, and UpdatesHandler.save()
    followed by reset() must keep the newly saved dom0 updatevm selected."""
    pm = MagicMock(spec=PolicyManager)
    real_pm = PolicyManager()
    pm.text_to_rules.side_effect = real_pm.text_to_rules
    pm.new_rule.side_effect = real_pm.new_rule
    initial_policy = (
        "qubes.UpdatesProxy * test-standalone @default allow target=sys-net\n"
        "qubes.UpdatesProxy * @type:TemplateVM @default allow target=sys-net\n"
    )
    pm.get_rules_from_filename.return_value = (
        real_pm.text_to_rules(initial_policy),
        "tok1",
    )
    pm.get_conflicting_policy_files.return_value = []

    # test_qapp has no Whonix VMs
    test_qapp.expected_calls[
        ("test-standalone", "admin.vm.feature.Get", "service.updates-proxy-setup", None)
    ] = b"0\x001"
    proxy = UpdateProxy(
        gtk_builder=real_builder,
        qapp=test_qapp,
        policy_manager=pm,
        policy_file_name="50-config-updates",
        service_name="qubes.UpdatesProxy",
    )
    assert not proxy.has_whonix
    assert proxy.is_changed() is False

    with patch(
        "qubes_config.global_config.updates_handler.qrexec_call",
        return_value=(
            "qubes-dom0-current-testing\0c\0disabled\n"
            "qubes-dom0-security-testing\0c\0disabled\n"
            "qubes-dom0-current\0c\0enabled\n"
            "qubes-templates-itl-testing\0c\0disabled\n"
            "qubes-templates-itl\0c\0enabled\n"
            "qubes-templates-community-testing\0c\0disabled\n"
            "qubes-templates-community\0c\0disabled"
        ),
    ):
        uhandler = UpdatesHandler(
            qapp=test_qapp,
            policy_manager=pm,
            gtk_builder=real_builder,
        )
        assert uhandler.get_unsaved() == ""
        uhandler.dom0_updatevm_model.select_value("sys-firewall")
        assert uhandler.dom0_updatevm_model.is_changed()
        test_qapp.expected_calls[
            ("dom0", "admin.property.Set", "updatevm", b"sys-firewall")
        ] = b"0\x00"
        uhandler.repo_handler.save = MagicMock()
        uhandler.save()
        uhandler.reset()
        assert str(uhandler.dom0_updatevm_model.get_selected()) == "sys-firewall"
        assert not uhandler.dom0_updatevm_model.is_changed()


def test_global_config_ok_does_not_quit_when_save_fails(test_qapp):
    """Clicking OK in GlobalConfig must not quit and discard edits if saving fails."""
    pm = MagicMock(spec=PolicyManager)
    app = GlobalConfig(test_qapp, pm)
    fake_page = MagicMock()
    app.get_current_page = MagicMock(return_value=fake_page)
    app.save_page = MagicMock(return_value=False)
    app._quit = MagicMock()

    app._ok(None)
    app._quit.assert_not_called()


def test_qmemman_save_values_directly_does_not_write_bare_keys(tmp_path):
    conf = tmp_path / "qmemman.conf"
    conf.write_text(
        "[global]\n#vm-min-mem = 200MiB\n#dom0-mem-boost = 350MiB\n",
        encoding="utf-8",
    )
    helper = QMemManHelper()
    helper.QMEMMAN_CONFIG_PATH = str(conf)
    helper.save_values({"vm-min-mem": 300, "dom0-mem-boost": 500})
    parsed = ConfigParser()
    parsed.read(str(conf))
    assert parsed.get("global", "vm-min-mem") == "300MiB"
    assert parsed.get("global", "dom0-mem-boost") == "500MiB"
