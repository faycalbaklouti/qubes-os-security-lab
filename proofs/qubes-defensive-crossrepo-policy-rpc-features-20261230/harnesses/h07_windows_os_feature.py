#!/usr/bin/env python3
"""A Linux standalone qube advertises os=Windows.

Composes qubes-core-agent-linux (it reports os=Linux when installed) and
qubes-core-admin (qubes.FeaturesRequest and the Windows defaults).
"""

import unittest.mock as mock

from _common import checkout, expect, finish, read

AGENT = checkout("CORE_AGENT_LINUX")
checkout("CORE_ADMIN")

import qubes.features
import qubes.vm
from qubes.ext.windows import WindowsFeatures


def make_standalone():
    vm = mock.Mock(spec=qubes.vm.BaseVM)
    vm.template = None
    vm.log = mock.Mock()
    vm.features = qubes.features.Features(vm)
    return vm


def main():
    script = read(
        AGENT, "qubes-rpc/post-install.d/10-qubes-core-agent-features.sh"
    )
    results = [
        expect(
            'qvm-features-request os="$(uname -s)"' in script,
            "the Linux agent reports os=Linux",
            "the Linux agent does not report its os",
        )
    ]
    vm = make_standalone()
    vm.features["os"] = "Linux"
    WindowsFeatures().qubes_features_request(
        vm,
        "features-request",
        untrusted_features={"os": "Windows", "qrexec": "1"},
    )
    results.append(
        expect(
            dict(vm.features) == {"os": "Linux"},
            "the os feature of a Linux qube stays Linux",
            f"the features of a Linux qube changed to {dict(vm.features)}",
        )
    )
    results.append(
        expect(
            not hasattr(vm, "maxmem") and not hasattr(vm, "qrexec_timeout"),
            "memory ballooning and the qrexec timeout are untouched",
            "maxmem or qrexec_timeout was set",
        )
    )

    windows = make_standalone()
    WindowsFeatures().qubes_features_request(
        windows,
        "features-request",
        untrusted_features={"os": "Windows", "qrexec": "1"},
    )
    results.append(
        expect(
            windows.features.get("os") == "Windows"
            and windows.features.get("audio-model") == "ich6"
            and windows.maxmem == 0,
            "a new Windows qube still gets the Windows defaults",
            "a new Windows qube does not get the Windows defaults",
        )
    )
    finish(results)


main()
