"""Probe: what a qube that inherits default_guivm or default_audiovm sees
when the default is reset, compared with setting the default to dom0
explicitly.

Not a Qubes OS run: a real qubes.Qubes() object in offline mode with the real
extensions, built like TC_90_Qubes in qubes/tests/app.py. Only QubesDB and
is_running() are mocked, as in the unit tests.

Run from a qubes-core-admin checkout:
  PYTHONPATH=test-packages:../qubes-core-qrexec \
    python3 -m pytest -q -s -p no:cacheprovider <this file>
Every result line starts with "PROBE ".
"""

import json
import os
import tempfile
from unittest import mock

import qubes
import qubes.api.internal
import qubes.tests
import qubes.vm.appvm

WATCHED = (
    "property-set:guivm",
    "property-reset:guivm",
    "property-set:audiovm",
    "property-reset:audiovm",
)


class TC_99_Probe(qubes.tests.QubesTestCase):
    def setUp(self):
        super().setUp()
        self.xml = tempfile.mktemp(prefix="probe-qubes-", suffix=".xml")
        self.app = qubes.Qubes(self.xml, load=False, offline_mode=True)
        self.app.default_kernel = "dummy"
        self.addCleanup(self.cleanup_qubes)
        patcher = mock.patch(
            "qubes.config.qmemman_avail_mem_file",
            "/nonexistent/qmemman-avail-mem",
        )
        patcher.start()
        self.addCleanup(patcher.stop)
        self.app.load_initial_values()
        self.template = self.app.add_new_vm(
            "TemplateVM", name="test-template", label="green"
        )

    def cleanup_qubes(self):
        self.app.close()
        del self.app
        del self.template
        if os.path.exists(self.xml):
            os.unlink(self.xml)

    @staticmethod
    def tags(vm):
        return sorted(
            t for t in vm.tags if t.startswith(("guivm-", "audiovm-"))
        )

    def system_info(self, name):
        info = qubes.api.internal.SystemInfoCache.get_system_info(self.app)
        entry = info["domains"][name]
        return {
            "guivm": entry["guivm"],
            "tags": sorted(
                t for t in entry["tags"] if t.startswith(("guivm-", "audiovm-"))
            ),
        }

    def run_case(self, prop, how):
        default = "default_" + prop
        provider = self.app.add_new_vm(
            "AppVM",
            name="sys-" + prop[:-2],
            template=self.template,
            label="red",
            **{prop: "dom0"},
        )
        appvm = self.app.add_new_vm(
            "AppVM", name="test-vm", template=self.template, label="red"
        )
        setattr(self.app, default, provider)
        events = []
        original_fire_event = appvm.fire_event

        def recording_fire_event(event, **kwargs):
            if event in WATCHED or event.startswith("domain-tag-"):
                events.append(event)
            return original_fire_event(event, **kwargs)

        qdb_writes = []
        qdb = mock.MagicMock()
        qdb.write.side_effect = lambda *args: qdb_writes.append(list(args))
        qdb.rm.side_effect = lambda *args: qdb_writes.append(["rm", *args])

        before = {
            "default": str(getattr(self.app, default)),
            "tags": self.tags(appvm),
            "system_info": self.system_info("test-vm"),
        }
        appvm.fire_event = recording_fire_event
        with mock.patch(
            "qubes.vm.qubesvm.QubesVM.untrusted_qdb", qdb
        ), mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True):
            if how == "reset":
                delattr(self.app, default)
            else:
                setattr(self.app, default, self.app.domains["dom0"])
        appvm.fire_event = original_fire_event
        tags_right_after = self.tags(appvm)
        info_right_after = self.system_info("test-vm")
        appvm.fire_event("domain-load")
        tags_after_domain_load = self.tags(appvm)
        after = {
            "default": str(getattr(self.app, default)),
            "tags": tags_right_after,
            "tags_after_domain_load": tags_after_domain_load,
            "system_info": info_right_after,
            "events_on_test_vm": events,
            "qdb_writes_for_running_qubes": qdb_writes[-1:],
        }
        print(
            "PROBE "
            + json.dumps(
                {"case": f"{default} {how}", "before": before, "after": after},
                sort_keys=True,
            )
        )

    def test_000_guivm_reset(self):
        self.run_case("guivm", "reset")

    def test_001_guivm_set_dom0(self):
        self.run_case("guivm", "set-dom0")

    def test_010_audiovm_reset(self):
        self.run_case("audiovm", "reset")

    def test_011_audiovm_set_dom0(self):
        self.run_case("audiovm", "set-dom0")
