# Context for the patch round: QubesOS/qubes-core-admin#1044 revision (branch netvm-detach-v2, tree 6ffe600d050a9c3662df6133b439c9e4a441a8e8)

Request: ben-grande, #1044 comment 7821201640 (17 Dec 21:15 UTC), verbatim: "> Draft because a failed libvirt detach now leaves `netvm` changed but the old vif attached\n\nOk, I don't like how it was and neither how it is now. It also doesn't fix the original issue: https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989, because `detach_network` failure can break the loop also."

Plan (PLAN.md, plan council rounds 1-3 by GPT 6.3 Astra): option A, catch per qube in the default_netvm set loop like on_domain_started_net; B (block traffic through the old net qube after a failed detach) is a question for ben; #1044 stays a draft. Commit 1 is new; commit 2 is the reviewed move commit, content unchanged; commit 3 is the reviewed tests commit plus test_212.

## Unit-test arms (CI container localhost/qubes-ci-ca, pytest on TC_90_Qubes test_208-212 and qubes/tests/vm/mix/net.py)

| arm | test_212[detach_network] | test_212[attach_network] | test_210/test_211 |
|---|---|---|---|
| reviewed tree ef1bd7e4 + tests commit | fails (libvirtError escapes) | fails | pass |
| revision (this branch) | passes | passes | pass (18 passed, 28 subtests) |
| revision with commit 1 reverted | fails | fails | pass |
| main + commit 1 + tests commit | fails (detach still in pre-set) | passes | fail (need commit 2) |
| main + tests commit | fails | fails | fail |

## Lint (CI commands, same container): black -l80 134 files unchanged; pylint 10.00/10; mypy the same 3 pre-existing errors on main and on the head; outputs identical apart from the header.

## style-check

```
INFO subject: 52 characters; QubesOS/qubes-core-admin subjects: median 44, p90 61
result: 0 failures, 0 warnings
INFO subject: 45 characters; QubesOS/qubes-core-admin subjects: median 44, p90 61
result: 0 failures, 0 warnings
INFO subject: 56 characters; QubesOS/qubes-core-admin subjects: median 44, p90 61
result: 0 failures, 0 warnings
INFO tree: 6ffe600d050a9c3662df6133b439c9e4a441a8e8 (record this hash with the shape review; push only this tree)
WARN size: 58 changed non-test code lines (above 30 needs a written reason, C3.1)
WARN test-ratio: 72 test code lines for 17 non-test lines (4.2; WARN above 60, FAIL above 120 lines at ratio > 3.0, C4.3)
WARN same-stmt: qubes/app.py:2072 `except (qubes.exc.QubesException, libvirt.libvirtE` written 3 or more times (C3.7)
INFO review-gap: 0.8 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 3 warnings```

## Code around the change on the branch (qubes/app.py loops; net.py handlers and on_domain_started_net)

```python
    @qubes.events.handler(
        "property-pre-set:default_netvm", "property-pre-reset:default_netvm"
    )
    def on_property_pre_set_default_netvm(
        self, event, name, newvalue=None, oldvalue=None
    ):
        # pylint: disable=unused-argument,invalid-name
        # on reset, newvalue is not given: the default is None
        for vm in self.domains:
            if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                # Use pre-set event instead of pre-reset, so it can get both
                # old and new values, and perform necessary checks.
                vm.fire_event(
                    "property-pre-set:netvm",
                    pre_event=True,
                    name="netvm",
                    newvalue=newvalue,
                    oldvalue=oldvalue,
                )

    @qubes.events.handler(
        "property-set:default_netvm", "property-reset:default_netvm"
    )
    def on_property_set_default_netvm(
        self, event, name, newvalue=None, oldvalue=None
    ):
        # pylint: disable=unused-argument
        for vm in self.domains:
            if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                # fire property-reset:netvm as it is responsible for resetting
                # netvm to its default value
                try:
                    vm.fire_event(
                        "property-reset:netvm", name="netvm", oldvalue=oldvalue
                    )
                except (qubes.exc.QubesException, libvirt.libvirtError):
                    vm.log.warning("Cannot update network", exc_info=1)

    @qubes.events.handler(
        "property-set:default_allowed_reboots",
# ---- qubes/vm/mix/net.py
    async def on_domain_started_net(self, event, **kwargs):
        """Connect this domain to its downstream domains. Also reload firewall
        in its netvm.

        This is needed when starting netvm *after* its connected domains.
        """  # pylint: disable=unused-argument

        if self.netvm:
            self.netvm.reload_firewall_for_vm(self)  # pylint: disable=no-member

        if not self.provides_network:
            return

        for vm in self.connected_vms:
            if not vm.is_running() or vm.is_paused():
                continue
            vm.log.info("Attaching network")
            try:
                deferred_from = vm.features.get("deferred-netvm-original", None)
                if deferred_from is not None:
                    await vm.apply_deferred_netvm()
                else:
                    vm.attach_network()
            except (qubes.exc.QubesException, libvirt.libvirtError):
                vm.log.warning("Cannot attach network", exc_info=1)

    async def apply_deferred_netvm(self):
    @qubes.events.handler("property-pre-reset:netvm")
    def on_property_pre_reset_netvm(self, event, name, oldvalue=None):
        """Sets the NetVM to default NetVM"""
        # pylint: disable=unused-argument
        # we are changing to default netvm
        newvalue = type(self).netvm.get_default(self)
        # check for netvm loop
        _setter_netvm(self, type(self).netvm, newvalue)
        if newvalue == oldvalue:
            return
        self.fire_event(
            "property-pre-set:netvm",
            pre_event=True,
            name="netvm",
            newvalue=newvalue,
            oldvalue=oldvalue,
        )

    @qubes.events.handler("property-reset:netvm")
    def on_property_reset_netvm(self, event, name, oldvalue=None):
        """Sets the NetVM to default NetVM"""
        # pylint: disable=unused-argument
        # we are changing to default netvm
        newvalue = self.netvm
        if newvalue == oldvalue:
            return
        self.fire_event(
            "property-set:netvm",
            name="netvm",
            newvalue=newvalue,
            oldvalue=oldvalue,
        )

    @qubes.events.handler("property-pre-set:netvm")
    def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
        """Run sanity checks before setting a new NetVM"""
        # pylint: disable=unused-argument
        if newvalue is not None:
            if (
                not self.app.vmm.offline_mode
                and self.is_running()
                and not newvalue.is_running()
            ):
                raise qubes.exc.QubesVMNotStartedError(
                    newvalue,
                    "Cannot dynamically attach to stopped qube {!s}".format(
                        newvalue
                    ),
                )

    @qubes.events.handler("property-set:netvm")
    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
        """Replaces the current NetVM with a new one and fires
        net-domain-connect event
        """
        # pylint: disable=unused-argument
        oldvalue_running = oldvalue is not None and oldvalue.is_running()
        deferred_from = self.features.get("deferred-netvm-original", None)
        if self.is_paused():
            if deferred_from is None:
                self.features["deferred-netvm-original"] = getattr(
                    oldvalue, "name", ""
                )
        elif self.is_running() and (
            deferred_from is not None or oldvalue_running
        ):
            self.detach_network()

        if oldvalue_running:
            oldvalue.reload_connected_ips()

        if newvalue is None:
            return

        if newvalue.is_running():
            newvalue.reload_connected_ips()

        if self.is_running():
            # refresh only network-related entries to avoid resetting
            # unrelated QubesDB entries such as keyboard layout
            self.update_qdb_netvm_entries()
            if not self.is_paused():
                self.attach_network()```
