#!/usr/bin/env python3
"""Global Config saves the update proxies before Whonix is installed.

Composes qubes-desktop-linux-manager (the rules it saves),
qubes-core-admin (90-default.policy) and qubes-core-qrexec (the policy
parser), and then checks where a Whonix template updates.
"""

import shutil
import tempfile
from pathlib import Path
from types import SimpleNamespace
from unittest import mock

from _common import checkout, expect, finish

checkout("DESKTOP_LINUX_MANAGER")
checkout("CORE_ADMIN_CLIENT")
checkout("CORE_QREXEC")
ADMIN = checkout("CORE_ADMIN")

from qrexec.policy.parser import AllowResolution, FilePolicy, Request
from qubes_config.global_config.policy_manager import PolicyManager
from qubes_config.global_config.updates_handler import UpdateProxy


def domain(klass, tags):
    return {
        "type": klass,
        "tags": tags,
        "default_dispvm": None,
        "template_for_dispvms": False,
        "power_state": "Running",
        "guivm": "dom0",
        "icon": "black",
        "uuid": "00000000-0000-0000-0000-000000000000",
    }


SYSTEM_INFO = {
    "domains": {
        "dom0": domain("AdminVM", []),
        "sys-net": domain("AppVM", []),
        "sys-whonix": domain("AppVM", ["anon-gateway"]),
        "fedora-41": domain("TemplateVM", []),
        "whonix-workstation-18": domain(
            "TemplateVM", ["anon-vm", "whonix-updatevm"]
        ),
        "whonix-gateway-18": domain(
            "TemplateVM", ["anon-gateway", "whonix-updatevm"]
        ),
    }
}


class NoWhonixProxy(UpdateProxy):
    """UpdateProxy of a system without Whonix, saved without exceptions"""

    current_exception_rules = []

    def __init__(self, saved):
        # pylint: disable=super-init-not-called
        self.has_whonix = False
        self.service_name = "qubes.UpdatesProxy"
        self.policy_file_name = "50-config-updates"
        self.updatevm_model = SimpleNamespace(get_selected=lambda: "sys-net")
        self.qapp = SimpleNamespace(domains=[])
        self.current_token = None
        self.is_changed = lambda: True
        self.policy_manager = SimpleNamespace(
            new_rule=PolicyManager.new_rule,
            save_rules=lambda name, rules, token: saved.extend(rules),
            get_rules_from_filename=lambda name, text: ([], "token"),
        )


def target_of(policy, template):
    resolution = policy.evaluate(
        Request(
            "qubes.UpdatesProxy",
            "+",
            template,
            "@default",
            system_info=SYSTEM_INFO,
        )
    )
    assert isinstance(resolution, AllowResolution)
    return resolution.target


def main():
    saved = []
    with mock.patch(
        "qubes_config.global_config.updates_handler.apply_feature_change"
    ):
        NoWhonixProxy(saved).save()
    saved_text = "".join(str(rule) + "\n" for rule in saved)
    print("saved:", saved_text.replace("\t", " ").strip().replace("\n", " | "))

    tmp = Path(tempfile.mkdtemp(prefix="policy-"))
    try:
        shutil.copy(ADMIN + "/qubes-rpc-policy/90-default.policy", tmp)
        (tmp / "50-config-updates.policy").write_text(saved_text)
        policy = FilePolicy(policy_path=tmp)
        results = [
            expect(
                target_of(policy, "fedora-41") == "sys-net",
                "a Fedora template updates through sys-net",
                "a Fedora template does not update through sys-net",
            )
        ]
        for template in ("whonix-workstation-18", "whonix-gateway-18"):
            target = target_of(policy, template)
            results.append(
                expect(
                    target == "sys-whonix",
                    f"{template} updates through sys-whonix",
                    f"{template} updates through {target}",
                )
            )
    finally:
        shutil.rmtree(tmp)
    finish(results)


main()
