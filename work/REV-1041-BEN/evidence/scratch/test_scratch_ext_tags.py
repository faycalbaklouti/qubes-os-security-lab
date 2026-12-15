# Scratch check for REV-1041-BEN (not for submission): run the real Whonix and
# Kicksecure extension handlers against qubes-core-admin's AppVM fixtures and
# print the qube's tags around a template change of a running and of a halted
# qube. Run once with the add-ons as on main and once with the proposed change.
from unittest import mock

import qubes.tests
import qubes.tests.vm.appvm
import qubes.vm.appvm
import qubes.vm.templatevm

import qubeskicksecure
import qubeswhonix

WATCHED = ("anon-vm", "sdwdate-gui-client")


class TC_99_ScratchExtTags(qubes.tests.vm.appvm.TC_90_AppVM):
    def setUp(self):
        super().setUp()
        self.fedora = self.template
        self.ws = self.template_alt
        self.kick = qubes.vm.templatevm.TemplateVM(
            self.app, None, qid=21, name=qubes.tests.VMPREFIX + "kick"
        )
        self.app.domains[self.kick.name] = self.kick
        self.app.domains[self.kick] = self.kick
        self.addCleanup(self.drop_refs)
        self.ws.features["whonix-ws"] = True
        self.kick.features["kicksecure"] = True
        qubeswhonix.QubesWhonixExtension()
        qubeskicksecure.QubesKicksecureExtension()

    def drop_refs(self):
        self.kick.close()
        del self.fedora, self.ws, self.kick

    def tags(self, vm):
        return sorted(t for t in vm.tags if t in WATCHED)

    def run_case(self, label, start, new, running=True, back=False):
        vm = self.get_vm()
        vm.template = start
        vm.fire_event("domain-load")
        before = self.tags(vm)
        state = "Running" if running else "Halted"
        with mock.patch.object(vm, "get_power_state", return_value=state):
            vm.template = new
            during = self.tags(vm)
            if back:
                vm.template = start
                during = self.tags(vm)
        with (
            mock.patch.object(vm, "get_power_state", return_value="Halted"),
            mock.patch.object(vm.app, "save", create=True),
        ):
            qubes.vm.appvm.apply_deferred_template(vm)
        after = self.tags(vm)
        print(
            f"CASE {label}: before={before} after-change={during} "
            f"after-shutdown={after} active={vm.active_template.name}"
        )

    def test_000_fedora_to_ws_running(self):
        self.run_case("fedora->ws running", self.fedora, self.ws)

    def test_001_ws_to_fedora_running(self):
        self.run_case("ws->fedora running", self.ws, self.fedora)

    def test_002_kick_to_ws_running(self):
        self.run_case("kick->ws running", self.kick, self.ws)

    def test_003_fedora_to_kick_running(self):
        self.run_case("fedora->kick running", self.fedora, self.kick)

    def test_004_fedora_to_ws_halted(self):
        self.run_case("fedora->ws halted", self.fedora, self.ws, running=False)

    def test_005_ws_to_fedora_and_back_running(self):
        self.run_case(
            "ws->fedora->ws running", self.ws, self.fedora, back=True
        )

    def test_006_ws_to_kick_halted(self):
        self.run_case("ws->kick halted", self.ws, self.kick, running=False)
