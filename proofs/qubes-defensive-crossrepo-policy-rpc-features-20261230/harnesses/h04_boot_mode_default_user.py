#!/usr/bin/env python3
"""A qube advertises a boot mode with a bad default user.

Composes qubes-core-agent-linux (the services that evaluate the user in a
shell), qubes-core-admin (qubes.FeaturesRequest, admin.vm.feature.Set and
the user that qrexec-client is run with).
"""

import asyncio
import fnmatch
from unittest.mock import MagicMock

from _common import checkout, expect, finish, read

AGENT = checkout("CORE_AGENT_LINUX")
checkout("CORE_ADMIN")

import qubes.exc
import qubes.features
import qubes.vm
from qubes.ext.core_features import CoreFeatures
from qubes.vm.qubesvm import QubesVM

BAD_USERS = ("-k", "user:QUBESRPC", "user;id", "$(id)", "")


class Standalone(qubes.vm.BaseVM):
    """A qube that runs the pre-set handlers of QubesVM"""

    def __init__(self):
        self.name = "standalone"
        self.default_user = "user"
        self.features = qubes.features.Features(self)
        self.log = MagicMock()

    def fire_event(self, event, pre_event=False, **kwargs):
        if not pre_event:
            return
        for pattern, handlers in QubesVM.__handlers__.items():
            if fnmatch.fnmatchcase(event, pattern):
                for handler in handlers:
                    handler(self, event, **kwargs)

    async def fire_event_async(self, *args, **kwargs):
        pass

    def property_get_def(self, name):
        return name

    @property
    def bootmode(self):
        return self.features.get("boot-mode.active", "default")


def request(vm, user):
    asyncio.run(
        CoreFeatures().qubes_features_request(
            vm,
            "features-request",
            {
                "boot-mode.kernelopts.m": "quiet",
                "boot-mode.default-user.m": user,
                "boot-mode.active": "m",
            },
        )
    )


def main():
    results = []
    appmenus = read(AGENT, "qubes-rpc/qubes.GetAppmenus")
    results.append(
        expect(
            'eval echo "~$user"' in appmenus,
            "qubes.GetAppmenus evaluates the user from QubesDB in a shell",
            "qubes.GetAppmenus does not evaluate the user",
        )
    )
    for user in BAD_USERS:
        vm = Standalone()
        request(vm, user)
        results.append(
            expect(
                QubesVM.get_default_user(vm) == "user",
                f"qubes.FeaturesRequest ignores the user {user!r}",
                f"qubes.FeaturesRequest set the user {user!r}",
            )
        )
        vm = Standalone()
        try:
            vm.features["boot-mode.default-user.m"] = user
            stored = True
        except qubes.exc.QubesValueError:
            stored = False
        results.append(
            expect(
                not stored,
                f"admin.vm.feature.Set refuses the user {user!r}",
                f"admin.vm.feature.Set stored the user {user!r}",
            )
        )

    vm = Standalone()
    asyncio.run(
        CoreFeatures().qubes_features_request(
            vm,
            "features-request",
            {
                "boot-mode.kernelopts.a": "opt1",
                "boot-mode.name.a": "Mode A",
                "boot-mode.default-user.a": "user",
                "boot-mode.kernelopts.b": "opt2",
                "boot-mode.name.b": "Mode B",
                "boot-mode.default-user.b": "user",
            },
        )
    )
    results.append(
        expect(
            "boot-mode.kernelopts.a" in vm.features
            and "boot-mode.kernelopts.b" in vm.features,
            "two boot modes can run as the same user",
            "two boot modes with the same user were all dropped",
        )
    )
    finish(results)


main()
