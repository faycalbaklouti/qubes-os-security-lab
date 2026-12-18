# Context for patch round 1 on QubesOS/qubes-core-admin#1042, branch rev-d-1042 (tree 2490b1f2)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), 18 Dec 2026. The file under review is `git format-patch main..rev-d-1042`: two commits on main fb2b66d8, the fix af5bf2dd "Block a qube's address in the netvm it leaves" (`qubes/vm/mix/net.py` +60 -5) and the tests e0c8b303 "tests: check the rules left in a qube's old netvm" (`qubes/tests/vm/mix/net.py` +128, `qubes/tests/app.py` +40). `git diff --shortstat fb2b66d8`: 3 files changed, 228 insertions(+), 5 deletions(-).

## What the PR fixes (unchanged since the posted head)
A net qube keeps the firewall rules for a qube's address after the qube stops or moves to another net qube. Those rules then apply to the next qube that connects with that address, until qubes-firewall has loaded its own rules. The fix publishes the drop-all rule set for the address in the old net qube, through the existing writer `reload_firewall_for_vm()`.

## Why this revision
- The posted head 8cde6933 wrote the drop-all rules in `property-pre-set:netvm`. ben-grande asked on #1029 (review comment r4959664519) to avoid writes in pre-event handlers. Revision c99659fd saves the old net qube and the addresses in pre-set and writes in `property-set:netvm`. Its council items (`-setmove-plan`, `-setmove-patch`, `-setmove-shape`, GPT 6.3 Astra) each ended clean in round 3.
- ben-grande on our draft #1044 (17 Dec, 21:15 UTC): a `detach_network` failure in `property-set:netvm` can break the default_netvm loop for the other qubes. So the question for #1042 was whether its own write in that handler can raise for one qube.
- The answer is in the table below. Only `libvirt.libvirtError` from the shared-address check can, and this revision catches it in `block_in_netvm()` and logs it with the existing warning, as `on_domain_started_net()` logs per-qube network errors. QubesDB errors were already caught.
- Plan council `RESUBMIT-V3-core-admin-3-PR-1042-rule1044-plan`, rounds 1-3 (GPT 6.3 Astra), kept that design. Round 3's one blocking point (the pre-set probe adds a libvirt lookup for a halted client) was rejected by the orchestrator as reachable only with a mock (qubes-code-quality C3.8 (d)). The reasoning and the code path are in round 3's RESPONSES.md, at the end of this file.
- Since tree 3d32d322 (the plan rounds' tree): round 3's accepted docstring and test-comment wording only.

## Can the drop-all write in property-set:netvm raise for one qube?
| Case | Can it raise? | Code path |
|---|---|---|
| QubesDB of the old net qube not reachable | No. A failed connect makes `untrusted_qdb` return None; `rm` and `write` raise `qubesdb.Error` (a RuntimeError subclass), which is caught | qubesvm.py:1203-1213; net.py `block_in_netvm()` |
| QubesDB of the new net qube not reachable | Nothing to catch: the write goes only to the old net qube | net.py `on_property_set_netvm()` |
| Old net qube stopped | No write: the pre-set snapshot needs the old net qube running | net.py:656-662 |
| Old net qube paused | No new error: libvirt counts a paused qube as running, and the write goes to its QubesDB daemon in dom0, like main's own writes in the same handler | qubesvm.py:3065-3083 |
| Old net qube being removed | Can't happen: qubesd refuses to remove a net qube that a qube or default_netvm uses, and the setter doesn't yield between the events | app.py:1966-1993; qubes/__init__.py:230-283 |
| The qube starting or stopping | No new error: the write uses the saved addresses, not the qube's state | net.py:656-662 |
| Another qube on the old net qube with the same (manually set) address | Yes, before this revision. `other.is_running()` asks libvirt when qubesd has no cached state for that qube (after a failed kill), and raises `libvirtError` when the connection can't be reopened. Now caught and logged | net.py `reload_firewall_for_vm()`, qubesvm.py:2109-2137, app.py:63-150 |

The binding maps EINTR to `OSError`, which isn't caught. No case of it in qubesd is known (qubesd's signal handlers restart system calls), so it stays out.

## Firewall safety of a failed write
A failed update can leave the previous rules active in the old net qube, as on main. A paused qube defers its detach until it resumes; if the write succeeds, the old net qube keeps the drop-all rules after the qube resumes (test_147). A set of entries that was removed but not rewritten has no `policy` key. qubes-firewall reports that as a parse error and blocks the address when it next reads it (qubesagent/firewall.py:122-123, 313-318).

## Not in this PR
In the same set handler, main's `reload_connected_ips()` and `oldvalue.is_running()` have no catch, so an unreachable QubesDB (`qubesdb.Error`, which #1044's catch doesn't cover) or such a libvirt error still stops a default_netvm change for the later qubes. That is main's behaviour, recorded as a tracker note for the #1044 lane.

## Tests and results
New in this revision: `test_213_default_netvm_change_firewall` in `qubes/tests/app.py`, with the real `qubes.Qubes` app as in test_208 and test_209 (the `TestApp` of the net tests has no default_netvm handlers). The template stays on netvm1 with the first client's address, and its `is_running()` raises `libvirtError`. `app.default_netvm = netvm2` must complete with a warning on that client, attach both clients, and leave exactly the drop-all entries for the second client in netvm1. The default_netvm loop runs in qube name order, so `test-alt-dvm` comes before `test-dvm`. Our own net tests were compacted to keep the tests within the test-ratio limit, without dropping a check.

Unit arms in the CI container (`./run-tests` on test_213, test_208, test_209 and `qubes/tests/vm/mix/net.py`):
- rev-d-1042 (tree 2490b1f2): 19 passed, 1 skipped
- c99659fd's fix (370d5942) with these tests: test_213 fails, the `libvirtError` propagates out of the set handler (1 failed, 1 error)
- main fb2b66d8 with these tests: test_213, test_147 and test_181 fail

Full CI per commit (the repository's CI commands in a Fedora 41 container without loop devices): fix af5bf2dd 1072 passed, and the same 50 failing IDs as main (storage tests needing loop devices); pylint 10.00/10, mypy and black clean. The tests commit e0c8b303: 1076 passed, and the same 50 failing IDs as main; pylint 10.00/10, mypy and black clean.

Live run after the shape round, on bare-metal Qubes OS 4.3.2 (stock, the previous revision and this one): two running clients when the default changes, a paused client, and the default change while libvirt can't be reached after a failed kill of the qube that shares the address.

## Functions the diff touches, as on tree 2490b1f2

### qubes/vm/mix/net.py:310-328 `on_domain_shutdown_net`

```python
    @qubes.events.handler("domain-shutdown")
    def on_domain_shutdown_net(self, event, **kwargs):
        """Cleanup network interfaces of connected, running VMs.

        This will allow re-reconnecting them cleanly later.
        """
        # pylint: disable=unused-argument
        deferred_from = self.features.get("deferred-netvm-original", None)
        if deferred_from is not None:
            del self.features["deferred-netvm-original"]
        for vm in self.connected_vms:
            if not vm.is_running():
                continue
            try:
                vm.detach_network()
            except (qubes.exc.QubesException, libvirt.libvirtError):
                # ignore errors
                pass
        self.block_in_netvm(self.netvm, (self.ip, self.ip6))
```

### qubes/vm/mix/net.py:330-355 `on_domain_started_net`

```python
    @qubes.events.handler("domain-start")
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
```

### qubes/vm/mix/net.py:504-520 `block_in_netvm`

```python
    def block_in_netvm(self, netvm, addresses):
        """Replace the firewall rules for *addresses* (IPv4, IPv6) of this VM
        in *netvm* with a drop-all rule set.

        QubesDB and libvirt errors are only logged, so that a failed firewall
        update doesn't interrupt the shutdown or the netvm change. The netvm
        may be stopping too.
        """
        import qubesdb  # pylint: disable=import-error

        if netvm is None:
            return
        try:
            if netvm.untrusted_qdb is not None:
                netvm.reload_firewall_for_vm(self, blocked_addresses=addresses)
        except (qubesdb.Error, libvirt.libvirtError) as e:
            self.log.warning("Cannot block traffic in netvm: %s", e)
```

### qubes/vm/mix/net.py:522-559 `reload_firewall_for_vm`

```python
    def reload_firewall_for_vm(self, vm, blocked_addresses=None):
        """Reload the firewall rules for the vm

        :param tuple blocked_addresses: the (IPv4, IPv6) addresses the vm had \
            when it stopped or left this netvm: write a drop-all rule set for \
            them instead of its rules
        """
        if not self.is_running():
            return

        if blocked_addresses is None:
            addresses, firewall = (vm.ip, vm.ip6), vm.firewall
        else:
            # an empty rule list drops everything
            addresses = blocked_addresses
            firewall = qubes.firewall.Firewall(vm, load=False)
        for addr_family, ip in zip((4, 6), addresses):
            if ip is None:
                continue
            if blocked_addresses is not None and any(
                other is not vm
                and ip in (other.ip, other.ip6)
                and other.is_running()
                for other in self.connected_vms
            ):
                # another running qube has this address, keep its rules
                continue
            base_dir = "/qubes-firewall/{}/".format(ip)
            # remove old entries if any (but don't touch base empty entry - it
            # would trigger reload right away
            self.untrusted_qdb.rm(base_dir)
            # write new rules
            for key, value in firewall.qdb_entries(
                addr_family=addr_family
            ).items():
                self.untrusted_qdb.write(base_dir + key, value)
            # signal its done
            self.untrusted_qdb.write(base_dir[:-1], "")
```

### qubes/vm/mix/net.py:634-679 `on_property_pre_set_netvm`

```python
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

        # The default addresses depend on self.netvm, so save them before it
        # changes, and publish the drop-all rules on property-set:netvm only
        # if the change succeeds. A refused change leaves them here until the
        # next change replaces them. self.netvm is already the new netvm when
        # a deferred change is applied.
        self._netvm_left = None
        if (
            self.netvm is not None
            and newvalue != self.netvm
            and self.netvm.is_running()
        ):
            self._netvm_left = (self.netvm, (self.ip, self.ip6))

        deferred_from = self.features.get("deferred-netvm-original", None)
        if self.is_paused():
            if deferred_from is None:
                self.features["deferred-netvm-original"] = getattr(
                    oldvalue, "name", ""
                )
            return

        # don't check oldvalue, because it's missing if it was default
        if deferred_from is None:
            if self.netvm is None:
                return
            if not (self.is_running() and self.netvm.is_running()):
                return

        self.detach_network()
```

### qubes/vm/mix/net.py:681-707 `on_property_set_netvm`

```python
    @qubes.events.handler("property-set:netvm")
    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
        """Replaces the current NetVM with a new one and fires
        net-domain-connect event
        """
        # pylint: disable=unused-argument
        left, self._netvm_left = self._netvm_left, None
        if left is not None:
            self.block_in_netvm(*left)

        if oldvalue is not None and oldvalue.is_running():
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
                self.attach_network()

            newvalue.fire_event("net-domain-connect", vm=self)
```

### qubes/app.py:2037-2056 `on_property_pre_set_default_netvm`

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
                # old and new values, and perform necessary actions.
                # Especially, it needs to detach old netvm.
                vm.fire_event(
                    "property-pre-set:netvm",
                    pre_event=True,
                    name="netvm",
                    newvalue=newvalue,
                    oldvalue=oldvalue,
                )
```

### qubes/app.py:2058-2071 `on_property_set_default_netvm`

```python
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
                vm.fire_event(
                    "property-reset:netvm", name="netvm", oldvalue=oldvalue
                )
```


## Plan round 3, RESPONSES.md (as settled)

### Responses, plan round 3 (critic openai/gpt-6.3-astra), written by Claude Opus 5.5

Round 3 is the last plan round. Its blocking point was held for the orchestrator, which settled it on 18 Dec 2026 at 00:20 UTC: rejected as reachable only with a mock (qubes-code-quality C3.8 (d)). The reasoning and the code path are below, as the decision asks. The branch continues from tree 3d32d322 (fix 92df3379, tests 8425caef) with the accepted non-blocking points applied, as tree 2490b1f2 (fix af5bf2dd, tests e0c8b303, branch rev-d-1042), then a patch round and a shape round on the final tree, where the point can still be raised with new evidence.

## BLOCKING

1. The extra pre-set lookup can still introduce a failure. **Rejected, C3.8 (d), settled by the orchestrator (ORCHESTRATOR-DECISIONS.md, 2026-12-18T00:20Z).** The orchestrator's reasoning: "The point needs libvirt to fail on exactly the one extra pre-set lookup and succeed on every call around it; when libvirt really fails, main fails as well, and only an injected mock failure produces the single-call case."

   The code path (net.py line numbers are those of the final tree 2490b1f2, main's in brackets):
   - The two lookups. The pre-set probe is `self.netvm.is_running()` in `on_property_pre_set_netvm()` (net.py:656-662). The second is main's own `if oldvalue is not None and oldvalue.is_running():` in `on_property_set_netvm()` (net.py:691 [636]). For a halted client, main's pre-set makes no lookup, because `self.is_running()` short-circuits at net.py:676 [625].
   - Why both reach libvirt. `is_running()` reads `self.libvirt_domain` first (qubesvm.py:3077). A qube libvirt doesn't know returns None without being cached (`VIR_ERR_NO_DOMAIN`, qubesvm.py:1185-1193), so each call looks it up again. Any other libvirt error is re-raised after one reconnect attempt (`VirConnectWrapper` and `VirDomainWrapper`, app.py:63-150).
   - No gap between them. `qubes.property.__set__` fires `property-pre-set:netvm`, stores the value and fires `property-set:netvm` with no await in between (qubes/__init__.py:230-283). `fire_event()` runs only synchronous handlers (qubes/events.py:245-275), and the default_netvm loops in app.py:2038-2072 are synchronous too. No other qubesd code runs between the two lookups, so only the libvirt daemon itself can change state in that window.
   - What a real failure does. A connection that can't be reopened fails every call. It also fails main's own lookup, because the branch's second lookup is that same line, so main stops at that line after the new value is stored, exactly like the branch. The critic's sequence needs the first call to succeed and the second to fail while main's single call succeeds. With libvirt state over time, main's single call is the branch's second call, so the two can't differ there. The one real difference needs libvirt to fail on the probe and work again by the set handler, within one synchronous property set. Then the branch refuses the change before the value is stored (the pre-set exception reaches the caller), and main completes. It never stops after the value is stored. Only a mock that fails by call count, not by libvirt state, produces the critic's sequence.

   The two alternatives stay recorded: a probe inside `try`/`except` doesn't remove the difference (the failing call in the critic's sequence is main's line), and option (2), which drops the probe, would need new plan rounds.

## NON-BLOCKING (accepted, applied on the resumed branch)

1. Keep the two named exceptions and the qube logger in `block_in_netvm()`; leave `OSError`, `reload_connected_ips()` and detach failures out. **Accepted** (already so).
2. Docstring overstates recovery. **Accepted**: "QubesDB and libvirt errors are only logged, so that a failed firewall update doesn't interrupt the shutdown or the netvm change. The netvm may be stopping too."
3. Test comment "both qubes connected to netvm2". **Accepted**: "both qubes attempt to attach, and netvm1 blocks the second address".
4. F1 establishes continuation for halted clients. **Accepted**: F1 must fail on the previous package and complete on the new one, as planned. N1 and N2 cover attachment and resume. A hold applies if either F1 run is inconclusive.
5. "All of them are checked with `rpm -V`". **Accepted**: "Compare the restored default, qube list and service states with their saved values. Verify the stock package with `rpm -V`."
6. Firewall evidence. **Accepted**: the proof will tell a successful drop-policy write apart from enforcement, and keep the limitation that a failed write can leave earlier rules active.
7. PR structure. **Accepted**: lead with the firewall behaviour, link the #1044 comment as related work without claiming a fix for the detach failure, and regenerate the body from the final diff.
