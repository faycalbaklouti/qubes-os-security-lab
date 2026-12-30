#!/usr/bin/env python3
"""A netvm advertises qubes.AudioInputDisable, then the microphone is detached.

Composes qubes-core-agent-linux (templates advertise their services),
qubes-core-admin (qubes.FeaturesRequest and the features lookups) and
qubes-gui-daemon (the microphone extension).
"""

import asyncio
import unittest.mock as mock

from _common import checkout, expect, finish, read

AGENT = checkout("CORE_AGENT_LINUX")
checkout("CORE_ADMIN")
checkout("GUI_DAEMON")

import qubes.features
import qubes.vm
from qubes.ext.supported_features import SupportedFeaturesExtension
from qubesguidaemon import mic

SERVICE = "supported-rpc.qubes.AudioInputDisable"


def make_vm(name, **attrs):
    vm = mock.Mock(spec=qubes.vm.BaseVM)
    vm.name = name
    vm.netvm = None
    vm.active_template = None
    vm.is_running = mock.Mock(return_value=True)
    vm.untrusted_qdb = mock.Mock()
    for attr, value in attrs.items():
        setattr(vm, attr, value)
    vm.features = qubes.features.Features(vm)
    return vm


async def detach(audiovm):
    ext = mic.MicDeviceExtension()
    vm = mock.Mock()
    vm.name = "work"
    vm.audiovm = audiovm
    vm.app.domains = [mock.Mock()]
    audiovm.run_service_for_stdio = mock.AsyncMock()
    await ext.on_device_pre_detach_mic(
        vm, "device-pre-detach:mic", ext.get_device(vm.app).port
    )
    return audiovm


def main():
    script = read(AGENT, "qubes-rpc/post-install.d/10-qubes-core-agent-rpc.sh")
    results = [
        expect(
            'qvm-features-request supported-rpc."${srv_name}"=1' in script,
            "the agent advertises the services of its template",
            "the agent script does not advertise services",
        )
    ]

    template = make_vm("audio-template")
    netvm = make_vm("sys-net")
    audiovm = make_vm("sys-audio", netvm=netvm, active_template=template)

    # the compromised netvm asks dom0 to record that it supports the service
    SupportedFeaturesExtension().supported_rpc(
        netvm, "features-request", untrusted_features={SERVICE: "1"}
    )
    results.append(
        expect(
            netvm.features.get(SERVICE) == "1",
            "dom0 stored the service for the netvm",
            "dom0 did not store the service for the netvm",
        )
    )

    audiovm = asyncio.run(detach(audiovm))
    results.append(
        expect(
            not audiovm.run_service_for_stdio.await_count,
            "detach does not call a service that only the netvm advertised",
            "detach called qubes.AudioInputDisable, which the template lacks",
        )
    )
    results.append(
        expect(
            audiovm.untrusted_qdb.write.call_args_list
            == [mock.call("/audio-input-config/work", "0")],
            "the microphone is switched off in QubesDB",
            "the microphone stays attached",
        )
    )

    SupportedFeaturesExtension().supported_rpc(
        template, "features-request", untrusted_features={SERVICE: "1"}
    )
    audiovm = asyncio.run(detach(audiovm))
    results.append(
        expect(
            audiovm.run_service_for_stdio.await_args_list
            == [mock.call("qubes.AudioInputDisable+work")],
            "a service of the template is still used",
            "a service of the template is not used",
        )
    )
    finish(results)


main()
