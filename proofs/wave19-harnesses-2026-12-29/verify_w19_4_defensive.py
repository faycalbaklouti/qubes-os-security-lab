#!/usr/bin/env python3
import configparser
import importlib.util
import io
import os
import shutil
import subprocess
import sys
import tempfile
import types
import unittest
from pathlib import Path
from unittest import mock

import yaml

REPOS_ROOT = Path("./repos")
WORKDIR = Path("./w19-4-desktop-builder")

for repo_name in (
    "qubes-core-qrexec",
    "qubes-core-admin-client",
    "qubes-linux-utils/imgconverter",
    "qubes-desktop-linux-manager",
    "qubes-desktop-linux-common",
    "qubes-desktop-linux-menu",
    "qubes-builderv2",
):
    repo_path = str(REPOS_ROOT / repo_name)
    if repo_path not in sys.path:
        sys.path.insert(0, repo_path)


def make_system_info():
    return {
        "domains": {
            "dom0": {
                "icon": "dom0",
                "template_for_dispvms": False,
                "guivm": None,
                "type": "AdminVM",
                "tags": ["dom0-tag"],
            },
            "work": {
                "icon": "appvm-blue",
                "template_for_dispvms": False,
                "guivm": "dom0",
                "type": "AppVM",
                "tags": ["work-group", "created-by-dom0"],
            },
            "vault": {
                "icon": "appvm-black",
                "template_for_dispvms": False,
                "guivm": "dom0",
                "type": "AppVM",
                "tags": ["created-by-dom0"],
            },
            "untrusted": {
                "icon": "appvm-red",
                "template_for_dispvms": False,
                "guivm": "dom0",
                "type": "AppVM",
                "tags": ["created-by-dom0"],
            },
        }
    }


class StubLabel:
    def __init__(self, name, color):
        self.name = name
        self.color = color


class StubDevicesDict(dict):
    def __getitem__(self, devclass):
        if devclass not in self:
            self[devclass] = StubDeviceCollection()
        return super().__getitem__(devclass)


class StubDeviceCollection:
    def __init__(self):
        self.assigned = []
        self.unassigned = []
        self.by_port = {}

    def __getitem__(self, port_id):
        return self.by_port[port_id]

    def assign(self, assignment):
        self.assigned.append(assignment)

    def unassign(self, assignment):
        self.unassigned.append(assignment)


class StubVM:
    def __init__(self, name, klass="AppVM", color="0x3874d8", label_name="blue", tags=()):
        self.name = name
        self.klass = klass
        self.icon = f"appvm-{label_name}"
        self.label = StubLabel(label_name, color)
        self.tags = set(tags)
        self.features = {}
        self.devices = StubDevicesDict()
        self.template_for_dispvms = False

    def __str__(self):
        return self.name

    def __lt__(self, other):
        return str(self) < str(other)

    def __eq__(self, other):
        return str(self) == str(other)

    def __hash__(self):
        return hash(self.name)


class StubDomains(dict):
    def __iter__(self):
        return iter(self.values())


class StubQubes:
    def __init__(self):
        self.local_name = "dom0"
        self.domains = StubDomains(
            {
                "dom0": StubVM("dom0", "AdminVM", "0xc4c4c4", "gray"),
                "work": StubVM("work", "AppVM", "0x3874d8", "blue", tags=("work-group",)),
                "vault": StubVM("vault", "AppVM", "0x333333", "black"),
                "untrusted": StubVM("untrusted", "AppVM", "0xbd2727", "red"),
                "vm1": StubVM("vm1", "AppVM", "0x5ad840", "green"),
                "vm2": StubVM("vm2", "AppVM", "0xe79e27", "orange"),
            }
        )
        self.labels = {
            "red": StubLabel("red", "0xcc0000"),
            "yellow": StubLabel("yellow", "0xedd400"),
            "black": StubLabel("black", "0x000000"),
        }


class InMemoryPolicyClient:
    def __init__(self, initial_files):
        self.files = dict(initial_files)

    def policy_get(self, name):
        if name not in self.files:
            raise subprocess.CalledProcessError(1, "policy_get")
        return self.files[name], "tok-1"

    def policy_replace(self, name, content, token="any"):
        self.files[name] = content

    def policy_get_files(self, service):
        return []


class Wave19DesktopBuilderVerification(unittest.TestCase):
    def test_01_policy_handler_roundtrip_reorders_deny_below_allow(self):
        import gi

        gi.require_version("Gtk", "3.0")
        from gi.repository import Gtk
        from qrexec.exc import AccessDenied
        from qrexec.policy.parser import AllowResolution, Request, StringPolicy
        from qubes_config.global_config.policy_handler import PolicyHandler
        from qubes_config.global_config.policy_manager import PolicyManager
        from qubes_config.global_config.policy_rules import RuleSimple, SimpleVerbDescription
        from gi.repository import GObject

        if not GObject.signal_lookup("rules-changed", Gtk.ListBox):
            GObject.signal_new(
                "rules-changed",
                Gtk.ListBox,
                GObject.SignalFlags.RUN_LAST,
                None,
                (object,),
            )

        original_policy = (
            "qubes.Filecopy\t*\t@anyvm\tvault\tdeny\n"
            "qubes.Filecopy\t*\twork\t@anyvm\tallow\n"
            "qubes.Filecopy\t*\t@anyvm\t@anyvm\task\n"
        )
        sys_info = make_system_info()
        with self.assertRaises(AccessDenied):
            StringPolicy(policy={"__main__": original_policy}).evaluate(
                Request(
                    "qubes.Filecopy",
                    "+",
                    "work",
                    "vault",
                    system_info=sys_info,
                )
            )

        pm = PolicyManager()
        pm.policy_client = InMemoryPolicyClient({"50-config-filecopy": original_policy})
        qapp = StubQubes()
        builder = Gtk.Builder()
        glade_path = REPOS_ROOT / "qubes-desktop-linux-manager/qubes_config/global_config.glade"
        builder.add_from_file(str(glade_path))

        handler = PolicyHandler(
            qapp=qapp,
            gtk_builder=builder,
            prefix="filecopy",
            policy_manager=pm,
            default_policy="qubes.Filecopy * @anyvm @adminvm deny\nqubes.Filecopy * @anyvm @anyvm ask",
            service_name="qubes.Filecopy",
            policy_file_name="50-config-filecopy",
            verb_description=SimpleVerbDescription(
                {"ask": "ask", "allow": "allow", "deny": "deny"}
            ),
            rule_class=RuleSimple,
        )

        raw_buf = handler.raw_handler.text_buffer
        raw_shown = raw_buf.get_text(raw_buf.get_start_iter(), raw_buf.get_end_iter(), False)
        raw_lines = [ln for ln in raw_shown.splitlines() if ln and not ln.startswith("#")]
        self.assertTrue(raw_lines[0].startswith("qubes.Filecopy\t*\t@anyvm\tvault\tdeny"))

        handler.save()
        saved_policy = pm.policy_client.files["50-config-filecopy"]
        saved_lines = [ln for ln in saved_policy.splitlines() if ln and not ln.startswith("#")]
        self.assertTrue(saved_lines[0].startswith("qubes.Filecopy\t*\twork\t@anyvm\tallow"))
        self.assertTrue(saved_lines[1].startswith("qubes.Filecopy\t*\t@anyvm\tvault\tdeny"))

        post_eval = StringPolicy(policy={"__main__": saved_policy}).evaluate(
            Request(
                "qubes.Filecopy",
                "+",
                "work",
                "vault",
                system_info=sys_info,
            )
        )
        self.assertIsInstance(post_eval, AllowResolution)

        self.assertEqual(PolicyHandler.cmp_token("@tag:work-group", "@type:AppVM"), -1)

    def test_02_device_attachment_id_collision_and_sticky_readonly(self):
        from qubesadmin.device_protocol import AssignmentMode, DeviceInfo, Port, VirtualDevice
        from qubesadmin.device_protocol import DeviceAssignment
        from qubes_config.global_config.device_attachments import (
            AssignmentWrapper,
            AttachmentHandler,
            DeviceWrapper,
        )

        qapp = StubQubes()
        port1 = Port(qapp.domains["vm1"], "sda", "block")
        port2 = Port(qapp.domains["vm2"], "sda", "block")

        vdev1 = VirtualDevice(port1, device_id="*")
        vdev2 = VirtualDevice(port2, device_id="*")
        qapp.domains["vm1"].devices["block"].by_port["sda"] = DeviceInfo(port1, device_id="disk1")
        qapp.domains["vm2"].devices["block"].by_port["sda"] = DeviceInfo(port2, device_id="disk2")

        ass_auto = DeviceAssignment(
            vdev1, frontend_domain=qapp.domains["work"], mode="auto-attach", options={}
        )
        ass_ask = DeviceAssignment(
            vdev2, frontend_domain=qapp.domains["vault"], mode="ask-to-attach", options={}
        )

        id1 = AttachmentHandler.assignment_id(ass_auto)
        id2 = AttachmentHandler.assignment_id(ass_ask)
        self.assertEqual(id1, id2)

        merged = AssignmentWrapper.new_from_existing([ass_auto, ass_ask])
        self.assertEqual(merged.mode, AssignmentMode.AUTO)
        self.assertEqual(merged.device.backend_domain, qapp.domains["vm1"])
        self.assertEqual(merged.frontends, [qapp.domains["work"], qapp.domains["vault"]])

        real_dev = DeviceInfo(port1, device_id="disk1")
        dw = DeviceWrapper.new_from_device_info(real_dev)
        existing_ro = DeviceAssignment(
            real_dev,
            frontend_domain=qapp.domains["work"],
            mode="auto-attach",
            options={"read-only": "True"},
        )
        aw_ro = AssignmentWrapper(dw)
        aw_ro.assignments = [existing_ro]
        aw_ro.frontends = [qapp.domains["work"]]
        aw_ro.mode = AssignmentMode.AUTO
        aw_ro.read_only = False
        aw_ro.changed = True
        aw_ro.save()

        saved_ass = qapp.domains["work"].devices["block"].assigned
        self.assertEqual(len(saved_ass), 1)
        self.assertEqual(saved_ass[0].options.get("read-only"), "True")

    def test_03_builderv2_archlinux_pacman_conf_missing_qubes_siglevel(self):
        gen_script = (
            REPOS_ROOT
            / "qubes-builderv2/qubesbuilder/plugins/chroot_archlinux/scripts/generate-pacman"
        )
        tpl_path = (
            REPOS_ROOT
            / "qubes-builderv2/qubesbuilder/plugins/chroot_archlinux/conf/pacman.conf.j2"
        )
        with tempfile.TemporaryDirectory(dir=WORKDIR) as tmp:
            out_conf = Path(tmp) / "pacman.conf"
            subprocess.run(
                [
                    sys.executable,
                    str(gen_script),
                    str(tpl_path),
                    str(out_conf),
                    "--enable-builder-local",
                    "--use-qubes-repo-version",
                    "4.3",
                    "--use-qubes-repo-testing",
                ],
                check=True,
            )
            cfg = configparser.ConfigParser(interpolation=None, strict=False)
            cfg.read(out_conf)

            self.assertNotIn("siglevel", {k.lower() for k in cfg["options"]})
            self.assertEqual(cfg["core"]["SigLevel"], "Required DatabaseOptional")
            self.assertEqual(cfg["extra"]["SigLevel"], "Required DatabaseOptional")
            self.assertIn("qubes-r4.3-current", cfg)
            self.assertIn("qubes-r4.3-current-testing", cfg)
            self.assertNotIn("siglevel", {k.lower() for k in cfg["qubes-r4.3-current"]})
            self.assertNotIn(
                "siglevel", {k.lower() for k in cfg["qubes-r4.3-current-testing"]}
            )

    def test_04_builderv2_update_templates_cache_loop_and_nullglob(self):
        script = (
            REPOS_ROOT
            / "qubes-builderv2/qubesbuilder/plugins/installer/scripts/update-templates-cache"
        )
        with tempfile.TemporaryDirectory(dir=WORKDIR) as tmp:
            orig = Path(tmp) / "orig"
            dest = Path(tmp) / "dest"
            orig.mkdir()
            dest.mkdir()

            for fn in (
                "qubes-template-fedora-43-xfce-4.3.0-202601010000.noarch.rpm",
                "qubes-template-fedora-43-xfce-4.3.0-202612010000.noarch.rpm",
                "qubes-template-whonix-workstation-17-4.3.0-202601010000.noarch.rpm",
                "qubes-template-whonix-workstation-17-4.3.0-202612010000.noarch.rpm",
            ):
                (orig / fn).write_bytes(b"rpm-placeholder")

            env = os.environ.copy()
            env["TEMPLATE_PACKAGES"] = (
                "qubes-template-fedora-43-xfce-4.3.0 "
                "qubes-template-whonix-workstation-17-4.3.0"
            )
            res = subprocess.run(
                ["bash", str(script), str(orig), str(dest)],
                env=env,
                capture_output=True,
                text=True,
            )
            self.assertEqual(res.returncode, 0, res.stderr)

            remaining = sorted(p.name for p in dest.iterdir())
            fedora_rpms = [n for n in remaining if "fedora-43-xfce" in n]
            whonix_rpms = [n for n in remaining if "whonix-workstation-17" in n]
            self.assertEqual(len(fedora_rpms), 2)
            self.assertEqual(len(whonix_rpms), 1)

            orig2 = Path(tmp) / "orig_missing"
            orig2.mkdir()
            (orig2 / "qubes-template-fedora-43-xfce-4.3.0-202612290000.noarch.rpm").write_bytes(
                b"rpm"
            )
            res_missing = subprocess.run(
                ["bash", str(script), str(orig2), str(dest)],
                env=env,
                capture_output=True,
                text=True,
            )
            self.assertNotEqual(res_missing.returncode, 0)

    def test_05_ansible_collections_plugin_and_strategy_guard_mismatches(self):
        ac_root = REPOS_ROOT / "qubes-ansible-collections"
        u2f_pb = yaml.safe_load((ac_root / "playbooks/qubes_u2f.yml").read_text())
        install_play = next(p for p in u2f_pb if p["name"] == "Install Qubes U2F")
        self.assertEqual(install_play["connection"], "qubesos.core.qube")
        self.assertEqual(install_play["strategy"], "qubesos.security.qubes_proxy")

        qa_root = Path("/srv/lanes/STYLE-SALT/work/qubes-ansible")
        conn_dir = qa_root / "ansible_collections/qubesos/core/plugins/connection"
        self.assertTrue((conn_dir / "qubes.py").is_file())
        self.assertFalse((conn_dir / "qube.py").exists())

        split_ssh_pb = yaml.safe_load((ac_root / "playbooks/split_ssh.yml").read_text())
        first_assert = split_ssh_pb[0]["tasks"][0]["ansible.builtin.assert"]["that"]
        self.assertIn(
            "(vaults is defined) or (vault is defined and client_agents is defined)",
            first_assert,
        )
        remote_plays = [
            p
            for p in split_ssh_pb
            if p["hosts"] != "localhost"
            and p.get("connection") != "ansible.builtin.local"
        ]
        self.assertTrue(len(remote_plays) >= 3)
        for p in remote_plays:
            self.assertNotIn("strategy", p)

        guard_path = (
            qa_root
            / "ansible_collections/qubesos/security/plugins/callback/qubesos_strategy_guard.py"
        )
        fake_ansible = types.ModuleType("ansible")
        fake_plugins = types.ModuleType("ansible.plugins")
        fake_cb_mod = types.ModuleType("ansible.plugins.callback")

        class FakeDisplay:
            def __init__(self):
                self.errors = []
                self.warnings = []

            def error(self, msg, wrap_text=False):
                self.errors.append(msg)

            def warning(self, msg, formatted=False):
                self.warnings.append(msg)

            def vvv(self, msg):
                pass

        class FakeCallbackBase:
            def __init__(self):
                self._display = FakeDisplay()
                self._opts = {
                    "qubes_allow_insecure": False,
                    "qubes_insecure_quiet": False,
                }

            def get_option(self, key):
                return self._opts[key]

        fake_cb_mod.CallbackBase = FakeCallbackBase
        with mock.patch.dict(
            sys.modules,
            {
                "ansible": fake_ansible,
                "ansible.plugins": fake_plugins,
                "ansible.plugins.callback": fake_cb_mod,
            },
        ):
            spec = importlib.util.spec_from_file_location("qubesos_strategy_guard", guard_path)
            guard_mod = importlib.util.module_from_spec(spec)
            spec.loader.exec_module(guard_mod)

            class FakeVarMgr:
                def __init__(self, conn):
                    self.conn = conn

                def get_vars(self, **kwargs):
                    return {"ansible_connection": self.conn}

            class FakePlay:
                def __init__(self, strategy, conn):
                    self.strategy = strategy
                    self._vm = FakeVarMgr(conn)

                def get_variable_manager(self):
                    return self._vm

            class FakeTask:
                connection = "smart"

            cb_short = guard_mod.CallbackModule()
            cb_short.v2_playbook_on_play_start(FakePlay("linear", "qubes"))
            with self.assertRaises(SystemExit):
                cb_short.v2_runner_on_start("work", FakeTask())

            cb_fqcn = guard_mod.CallbackModule()
            cb_fqcn.v2_playbook_on_play_start(FakePlay("linear", "qubesos.core.qubes"))
            cb_fqcn.v2_runner_on_start("work", FakeTask())
            self.assertEqual(cb_fqcn._display.errors, [])

            cb_fqcn_strat = guard_mod.CallbackModule()
            cb_fqcn_strat.v2_playbook_on_play_start(
                FakePlay("qubesos.security.qubes_proxy", "qubes")
            )
            with self.assertRaises(SystemExit):
                cb_fqcn_strat.v2_runner_on_start("work", FakeTask())

    def test_06_cleared_appmenus_kde_and_salt_base_invariants(self):
        import qubesappmenus.receive as receive
        from qubes_menu.desktop_file_manager import ApplicationInfo, exec_parse
        from qubes_menu.utils import highlight_words
        import xdg.DesktopEntry

        untrusted_stream = "\n".join(
            [
                "../../evil.desktop:Name=Safe App",
                "bad.desktop:Name=<span color='red'>Spoof</span>",
                "good.desktop:Name=Good & Clean",
                "good.desktop:Exec=sh -c $(id)",
                "good.desktop:Categories=Utility;NotWhitelisted;Shell;",
            ]
        )
        with mock.patch.object(sys, "stdin", io.StringIO(untrusted_stream)):
            parsed = receive.get_appmenus(None)

        self.assertNotIn("bad", parsed)
        self.assertIn("evil", parsed)
        self.assertIn("good", parsed)
        self.assertNotIn("Exec", parsed["good"])
        self.assertEqual(parsed["good"]["Categories"], "Utility;")

        with tempfile.TemporaryDirectory(dir=WORKDIR) as tmp:
            tpl_file = Path(tmp) / "good.desktop"
            receive.create_template(str(tpl_file), "good", dict(parsed["good"]), legacy=False)
            content = tpl_file.read_text()
            self.assertIn(
                "Exec=qvm-run -q -a --service -- %VMNAME% qubes.StartApp+good\n", content
            )

            final_desktop = Path(tmp) / "org.qubes-os.dispvm._work.good.desktop"
            final_desktop.write_text(
                content.replace("\nExec=", "\nX-Qubes-NonDispvmExec=")
                .replace("\nX-Qubes-DispvmExec=", "\nExec=")
                .replace("%VMNAME%", "work")
                .replace("%XDGICON%", "appvm-blue")
            )
            entry = xdg.DesktopEntry.DesktopEntry(str(final_desktop))
            cmd_vec = exec_parse(entry)
            self.assertEqual(
                cmd_vec,
                [
                    "qvm-run",
                    "-q",
                    "-a",
                    "--service",
                    "--dispvm=work",
                    "--",
                    "qubes.StartApp+good",
                ],
            )
            qapp = StubQubes()
            app_info = ApplicationInfo(qapp, final_desktop)
            app_info.load_data(entry)
            self.assertEqual(app_info.get_command_for_vm(qapp.domains["untrusted"]), [])

            import importlib.machinery

            kde_dir = Path(tmp) / "qubes-kde"
            kde_script = REPOS_ROOT / "qubes-desktop-linux-kde/qubes-generate-color-palette"
            loader = importlib.machinery.SourceFileLoader("kde_palette", str(kde_script))
            spec = importlib.util.spec_from_loader("kde_palette", loader)
            kde_mod = importlib.util.module_from_spec(spec)
            loader.exec_module(kde_mod)
            with mock.patch("qubesadmin.Qubes", return_value=qapp):
                kde_mod.generate_palete(str(kde_dir))
            self.assertTrue((kde_dir / "red.colors").is_file())
            self.assertIn("activeForeground=0,0,0", (kde_dir / "yellow.colors").read_text())

        import gi

        gi.require_version("Gtk", "3.0")
        from gi.repository import Gtk

        lbl = Gtk.Label(label="Good & <tag>")
        highlight_words([lbl], ["good"], hl_tag="<span>")
        self.assertIn("&amp;", lbl.get_label())
        self.assertIn("&lt;tag&gt;", lbl.get_label())

        qvm_feat_path = REPOS_ROOT / "qubes-mgmt-salt-base/_pillar/qvm_features.py"
        spec_f = importlib.util.spec_from_file_location("qvm_features", qvm_feat_path)
        mod_f = importlib.util.module_from_spec(spec_f)
        spec_f.loader.exec_module(mod_f)
        qapp = StubQubes()
        qapp.domains["untrusted"].features = {
            "os-eol": "2027-01-01",
            "menu-items": "evil.desktop",
            "service.clocksync": "1",
            "vm-config.test": "ok",
        }
        with mock.patch.object(mod_f.qubesadmin, "Qubes", return_value=qapp):
            pillar_out = mod_f.ext_pillar("untrusted", {})
        self.assertEqual(
            pillar_out,
            {"qubes": {"features": {"service.clocksync": "1", "vm-config.test": "ok"}}},
        )


if __name__ == "__main__":
    unittest.main(verbosity=2)
