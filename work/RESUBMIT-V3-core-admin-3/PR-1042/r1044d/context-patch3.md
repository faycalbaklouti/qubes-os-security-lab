# Context for patch round 3 on QubesOS/qubes-core-admin#1042, branch rev-f-1042 (tree 6412cf53)

Written by Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-3), 18 Dec 2026. The file under review is `git format-patch main..rev-f-1042`: two commits on main fb2b66d8, the fix 0a640718 "Block a qube's address in the netvm it leaves" (`qubes/vm/mix/net.py` +72 -5) and the tests 7c42d876 "tests: check the rules left in a qube's old netvm" (`qubes/tests/vm/mix/net.py` +128, `qubes/tests/app.py` +51). `git diff --shortstat fb2b66d8`: 3 files changed, 251 insertions(+), 5 deletions(-) (round 2's tree 63f1a955: 230 insertions, 5 deletions).

## What changed since round 2 (details in round 2's RESPONSES.md below)
- Blocking point 1 (a disposable with dispid 0 has no IPv4 address, so the new reads raised `ValueError`): a module-level `_address(vm, addr_family)` next to `_default_ip()`/`_default_ip6()` returns None when the address can't be computed. It catches `ValueError` around the property read only. The shared-address check, the pre-set snapshot and the shutdown call use it. The check still compares only the matching family, before `is_running()`.
- test_213 is renamed `test_213_firewall_lookup_errors` and also covers that disposable: the template's shutdown next to it on netvm1, its own shutdown, and its netvm set to None.
- Commit messages: the address sentence, the limitation sentence and the two wording points of round 2.

## Unit arms (`./run-tests` on test_213, test_208, test_209 and `qubes/tests/vm/mix/net.py`, CI container)
- rev-f-1042 (tree 6412cf53): 18 passed, 1 skipped
- round 2's fix 313e3a22 with these tests: test_213 fails with `ValueError: vmid out of range` (the template's shutdown)
- round 1's fix af5bf2dd: test_213 (the same `ValueError`) and test_147 (the netvm loop) fail
- c99659fd's fix 370d5942: test_213 (the `libvirtError` propagates) and test_147 (the loop) fail
- main fb2b66d8: test_213, test_147 and test_181 fail

Full CI per commit (the repository's CI commands in a Fedora 41 container without loop devices): fix 0a640718 1072 passed, tests 7c42d876 1075 passed, each with the same 50 failing IDs as main (storage tests that need loop devices); pylint 10.00/10, mypy and black clean on both.

style-check: both commit messages 0 failures, 0 warnings; `--kind shape` 0 failures, WARN size (77 changed non-test lines), test ratio INFO (128 test code lines for 44 non-test lines).

## Unchanged
The drop-all write in property-set:netvm can raise for one qube only through `libvirt.libvirtError` from the shared-address check, and `block_in_netvm()` catches it with `qubesdb.Error` and logs it, so a default_netvm change goes on for the other qubes. Plan round 3's point about the pre-set probe was rejected by the orchestrator as mock-only (C3.8 (d)). Main's own `reload_connected_ips()` and `oldvalue.is_running()` in the same handler have no catch, and main's `reload_connected_ips()` also raises on the dispid-0 disposable's address; both are main's behaviour and tracker notes. The live run follows the shape round, on bare-metal Qubes OS 4.3.2.

## Functions the diff touches, as on tree 6412cf53

### qubes/vm/mix/net.py:69-75 `_address`

```python
def _address(vm, addr_family):
    """The IPv4 or IPv6 address of *vm*, or None if it has none or the address
    can't be computed (a disposable with dispid 0 has no IPv4 address)"""
    try:
        return vm.ip6 if addr_family == 6 else vm.ip
    except ValueError:
        return None
```

### qubes/vm/mix/net.py:319-337 `on_domain_shutdown_net`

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
        self.block_in_netvm(self.netvm, (_address(self, 4), _address(self, 6)))
```

### qubes/vm/mix/net.py:339-364 `on_domain_started_net`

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

### qubes/vm/mix/net.py:513-529 `block_in_netvm`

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

### qubes/vm/mix/net.py:531-568 `reload_firewall_for_vm`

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
                and ip == _address(other, addr_family)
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

### qubes/vm/mix/net.py:643-691 `on_property_pre_set_netvm`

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
        # a deferred change is applied. Loading qubes.xml breaks a netvm loop
        # here, and the IPv6 address can't be looked up through the loop.
        self._netvm_left = None
        if (
            self.netvm is not None
            and newvalue != self.netvm
            and self.netvm.is_running()
            and self.netvm not in self.app.domains.get_vms_connected_to(self)
        ):
            addresses = (_address(self, 4), _address(self, 6))
            self._netvm_left = (self.netvm, addresses)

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

### qubes/vm/mix/net.py:693-719 `on_property_set_netvm`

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


## Patch round 2, RESPONSES.md


Round 2 judged tree 63f1a955 (fix 313e3a22, tests f9442474). The revision is tree 6412cf53 on main fb2b66d8: fix 0a640718, tests 7c42d876, branch rev-f-1042. `git diff --shortstat fb2b66d8`: before 3 files changed, 230 insertions(+), 5 deletions(-); after 3 files changed, 251 insertions(+), 5 deletions(-). The growth is the fix for blocking point 1: an 8-line module helper, one line at the snapshot, and 11 test lines inside test_213.

## BLOCKING

1. A halted disposable with dispid 0 makes the new address reads raise `ValueError: vmid out of range`. **Accepted. Reproduced, and fixed at the address lookup in the owner (C3.8 (a)).** `get_new_unused_dispid()` draws `randrange(qubes.config.max_dispid)`, 0 to 9999 as the DispVM docstring says, and `vmid_to_ipv4()` rejects 0, so such a disposable has no IPv4 address. The revision reads the address in three new places, which main's handlers don't: the shared-address check (other qubes on the old net qube, during a shutdown), the snapshot, and the shutdown call (the qube's own addresses).
   - Fix: a module-level `_address(vm, addr_family)` next to `_default_ip()` and `_default_ip6()`, the file's place for such helpers. It returns `vm.ip6 if addr_family == 6 else vm.ip`, or None on `ValueError`. The try covers only the property read. The other family keeps its address. The three places use it. The shared-address check still compares only the matching family and still reads the address before `is_running()`, so libvirt is asked only about a qube that has the address. A module function also avoids a protected access on another instance (`other._address()`).
   - Main's own reads stay as they are: the normal reload path and main's `reload_connected_ips()`, which reads `visible_ip` of every qube on the net qube. main already raises there with such a disposable, so a netvm change that touches that net qube fails on main too, and starting a qube behind it fails in `domain-pre-spawn`. That is main's defect, not this PR's. The allocator or the address mapping is the place to fix it, as the critic says, and it goes in a tracker note (TRACKER-NOTES.md of this lane), not into this PR.
   - Test: test_213, renamed `test_213_firewall_lookup_errors`, reuses its net qube, QubesDB fixture and template. After the default change, a DispVM from the fixture's `test-dvm` with `dispid=0` is put on netvm1 next to the template. With netvm1 counted as running, the template's and the disposable's shutdown handlers run, then the disposable's netvm is set to None. The test checks that the template's address gets the drop policy and that the netvm change went through. These two operations don't run main's `reload_connected_ips()` on a net qube that the disposable is still connected to, so main's own defect doesn't hide the result.
   - Arms (`./run-tests` on test_213, test_208, test_209 and `qubes/tests/vm/mix/net.py`, CI container): tree 6412cf53 18 passed, 1 skipped. Round 2's fix 313e3a22 with these tests fails test_213 with `ValueError: vmid out of range` from the template's shutdown (my reproduction of the critic's point), plus the fixture's leak check at teardown. Round 1's fix af5bf2dd fails test_213 the same way and test_147 on the netvm loop. c99659fd's fix 370d5942 fails test_213 on the `libvirtError` and test_147 on the loop. main fails test_213 (no warning logged), test_147 and test_181.

## NON-BLOCKING

1. The design: one owner, snapshot cleared before reuse, loop skip. **Kept.**
2. One writer, the address tuple, the per-family ownership check, the departing qube excluded. **Kept.** The per-family check now goes through `_address()`.
3. The exception boundary. **Kept**: `qubesdb.Error` and `libvirt.libvirtError`, the missing-connection check and the qube logger. The address failure is handled at the lookup, not in `block_in_netvm()`, so the handler still catches nothing else.
4. The paused sub-test passes even if the resume writes the drop rules again. **Not taken, with the reason.** The claim is that the old net qube still holds the drop rules after the resume, not that nothing is written again. A second write of the same entries is harmless, and the commit message claims nothing more.
5. The shape checker's warnings. **Recorded.** Size, 77 changed non-test lines: the snapshot with its comment and loop condition, the address helper, the writer's address parameter, the shared-address check, the error path, three call sites and the docstrings. Test ratio: 128 test code lines for 44 non-test lines, now INFO only. The split into a fix commit and a `tests:` commit stays.
6. Tests commit wording, S2/S3. **Taken, with one correction**: "When qubesd loads a netvm loop of running qubes, it must break the loop without looking up their IPv6 addresses." The suggested "before looking up" would be wrong: the snapshot doesn't look the addresses up at all.
7. "a libvirt error while checking such a qube". **Taken**: "a libvirt error while checking another qube with the same address".
8. The limitation sentence. **Taken**: "The old rules can still apply until qubes-firewall has processed the drop-all rules, or if writing them fails." The symptom stays first, then the parse-error reason and the bare issue line.

Both commit messages pass `style-check --kind commit-msg` with 0 failures and 0 warnings. `--kind shape` gives 0 failures and the size warning above.

## Patch round 1, RESPONSES.md


Round 1 judged tree 2490b1f2 (fix af5bf2dd, tests e0c8b303). The revision is tree 63f1a955 on main fb2b66d8: fix 313e3a22, tests f9442474, branch rev-e-1042. `git diff --shortstat fb2b66d8`: before 3 files changed, 228 insertions(+), 5 deletions(-); after 3 files changed, 230 insertions(+), 5 deletions(-). The two added lines are the loop condition and one comment line of blocking point 1. Its test moved into test_147, so the test code stays at 119 lines.

## BLOCKING

1. Breaking a netvm loop on load can hang qubesd when the old net qube is running. **Accepted. Reproduced in the fixture and fixed in the owner (C3.8 (a)), the snapshot condition.** The trace is right, and my earlier answer (setmove patch round 2) only argued about the qube's own running state. The setter refuses loops whenever events are enabled (`_setter_netvm()`, net.py:78-85), so a loop reaches `property-pre-set:netvm` only when loading qubes.xml breaks one in `on_domain_load_netvm_loop_check()`. A loop edited into qubes.xml while its net qubes run gives exactly the critic's case. The snapshot now also requires that the old net qube isn't connected to the qube itself, `self.netvm not in self.app.domains.get_vms_connected_to(self)`. That is the predicate the load check uses, and a qube connected to itself is in its own set too. It is evaluated last, only when the old net qube runs and the netvm changes. Main's own handlers already run that way: they read addresses only after `_property_init()` has broken the loop.
   - Test: test_148 ran offline, so `is_running()` was always false, as the critic says. Its check moved into test_147's patched block as the sub-test "loading a netvm loop of running qubes". There, `is_running()` is true for every qube, `detach_network()` is patched, and netvm2 has the QubesDB fixture that main's `reload_connected_ips()` needs. netvm2 is connected to itself, and its `features.check_with_netvm` raises instead of following the loop.
   - Arms (`./run-tests` on test_213, test_208, test_209 and `qubes/tests/vm/mix/net.py`, CI container): tree 63f1a955 18 passed, 1 skipped. rev-d's fix af5bf2dd with these tests fails test_147 with `AssertionError: followed the netvm loop` (the hang, bounded), plus the fixture's leak check at teardown, because the traceback still holds the test qubes. c99659fd's fix 370d5942 fails test_213 and test_147. main fails test_213, test_147 and test_181.
   - Live: the run after the shape round adds a check for stock and this package. qubesd restarts with a loop between two running net qubes, edited into qubes.xml. On the previous builds that would hang qubesd (the unit arm shows it bounded), so they don't run this check: the host is shared, and qubesd stays down until qubes.xml is restored.
   - C3.7 count: `get_vms_connected_to(` in net.py, 2 places on main (the setter and the load check), 3 on head. The third is needed because only the snapshot reads addresses before the loop is broken, and the IPv6 address follows the netvm chain.

## NON-BLOCKING

1. The lifecycle hooks and the snapshot have the right responsibilities. **Kept.**
2. The shared-address check evaluates both address properties of every candidate. **Taken**, after it was raised in every round since the set-move plan: `ip == (other.ip6 if addr_family == 6 else other.ip)`. That is the file's own idiom (main's loop used `vm.ip6 if addr_family == 6 else vm.ip`), so only the matching family's getter runs. The line count is unchanged, and there's no second pass or cache.
3. The exception boundary matches the scope. **Kept**: two named exceptions, the missing-QubesDB check and the qube logger. Detach and connected-IP failures stay with #1044, and the proof keeps the limitation that a failed update can leave earlier rules active.
4. test_181 makes `rm()` fail while the commit says "write". **Taken** in the tests commit: "Check that qubesd logs a failed QubesDB update".
5. The shape checker's warnings. **Recorded.** Size, 67 changed non-test lines: the snapshot, its comment and its loop condition, the writer's address parameter, the shared-address check, the error path, three call sites and the docstrings. The two lifecycle paths share one writer with an address parameter, because after a netvm change the old addresses can't be read from the qube any more. The default-change test needs the real `qubes.Qubes` app, because the `TestApp` of the net tests has no default_netvm handlers. Test ratio: 119 test code lines for 38 non-test lines (3.1). The loop check now reuses test_147's block instead of its own patches.
6. "netvm" in the subjects. **Rejected, with the repository's own usage.** In `git log main -- qubes/vm/mix/net.py`, 20 subjects say "netvm" and none says "net qube". Across the repository it's 173 to 0. The fix subject is also the title of the posted PR. The bodies use "net qube" for the object and `netvm` for the property.
7. "This also affects a qube restarted with stricter rules." **Taken**: "A restarted qube can also inherit its earlier, less restrictive rules."
8. The long logging sentence. **Taken in substance**: "Log QubesDB and libvirt errors instead of interrupting the shutdown or the netvm change. The net qube may be shutting down at the same time, and a default_netvm change must still reach the other qubes." It keeps the shutdown case, which the suggested sentence dropped.
9. The loop claim in the tests commit. **Kept, now covered**: "Loading a saved netvm loop of running qubes must still break the loop without looking up the IPv6 address." The sub-test runs with the net qubes counted as running.

Both commit messages pass `style-check --kind commit-msg` with 0 failures and 0 warnings. `--kind shape` gives 0 failures and the two warnings above.

## Plan round 3, RESPONSES.md (as settled; its net.py line numbers are those of tree 2490b1f2)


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
