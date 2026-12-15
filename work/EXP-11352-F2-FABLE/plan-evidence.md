# Evidence for PLAN.md (EXP-11352-F2-FABLE)

Code read at QubesOS/qubes-core-admin `main` `a9419362d5b9acfb72f855c8037f8d7323180505` (4.4.1) and QubesOS/qubes-core-agent-linux `main` `573c5c057134b6966c2d507e671d7f55dfbd5e1b`, both fetched 2026-12-14. The quoted functions are the same on the shipped 4.3.2 tags (`v4.3.53`, `v4.3.48`) except that `on_property_set_netvm` on the tag calls `create_qdb_entries()` where `main` calls `update_qdb_netvm_entries()`. Line numbers are those of `main`.

## E1. What was measured (verifier lane, bare metal, stock packages)

Host: Qubes OS 4.3.2 on bare metal, KSM off, Xen 4.19.6, `qubes-core-dom0-4.3.53-1.fc41`, net qubes on `fedora-44-xfce` with `qubes-core-agent-networking-4.3.48-1.fc44`, `rpm -V` clean, no injected faults in dom0 or in the net qubes. A client sends, every 20 ms on fresh sockets, one allowed UDP packet (203.0.113.10:9999), two blocked UDP packets (198.51.100.77 and .78, port 53531) and every fifth round one blocked TCP SYN (198.51.100.77:80). An observer on the uplink qube counts them on a packet socket. A DNS responder on the uplink delays answers for the test names (2.5 s, 3 s, 12 s). The verifier ran on Gemini 4 Neon and confirmed a lead from an Opus 5.5 lane.

| Run | Scenario | Chain for the client's address while the new rules load | Blocked packets at the uplink (UDP .77 / UDP .78 / TCP SYN) | Span |
|---|---|---|---|---|
| F2-1 | control: client connects to a net qube that never saw its address; rules: one hostname accept, then drop | empty (forward policy drop) | 0 / 0 / 0 | none |
| F2-2 | client had allow-all on fw1, moved to fw2, tightened to hostname accept + drop there, moved back to fw1 | `accept` (old) | 121 / 121 / 24 | 2.44 s |
| F2-3 | as F2-2 but the new rules use addresses only; fw1's worker is busy 3 s resolving another address's hostname | `accept` (old) | 127 / 127 / 26 | 2.56 s |
| F2-4 | client had allow-all on fw1, halted, tightened while halted (hostname with a 12 s lookup + drop), started; no netvm change | `accept` (old) | 286 / 286 / 57 | 5.83 s |
| F2-5 | a qube with allow-all is deleted; a new qube gets its qid and address, is given hostname accept + drop before it ever connects, then connects to fw1 | `accept` (old qube's) | 237 / 237 / 48 | 4.78 s |

With address-only rules and an idle worker the same switch-back leaked nothing in 13 runs (the rules are applied before the interface is up).

## E2. The code paths

qubesd publishes a client's rules in the net qube's QubesDB only through `reload_firewall_for_vm()` (https://github.com/QubesOS/qubes-core-admin/blob/a9419362d5b9acfb72f855c8037f8d7323180505/qubes/vm/mix/net.py#L502-L521); nothing removes or changes them when the client stops or leaves:

```python
 502      def reload_firewall_for_vm(self, vm):
 503          """Reload the firewall rules for the vm"""
 504          if not self.is_running():
 505              return
 506  
 507          for addr_family in (4, 6):
 508              ip = vm.ip6 if addr_family == 6 else vm.ip
 509              if ip is None:
 510                  continue
 511              base_dir = "/qubes-firewall/{}/".format(ip)
 512              # remove old entries if any (but don't touch base empty entry - it
 513              # would trigger reload right away
 514              self.untrusted_qdb.rm(base_dir)
 515              # write new rules
 516              for key, value in vm.firewall.qdb_entries(
 517                  addr_family=addr_family
 518              ).items():
 519                  self.untrusted_qdb.write(base_dir + key, value)
 520              # signal its done
 521              self.untrusted_qdb.write(base_dir[:-1], "")
```

Callers: `on_pre_spawn` (before the domain exists, L765-772), `on_net_domain_connect` (after `attach_network()` on a netvm change, L631-658), `on_firewall_changed` (running qube only, L758-762), `on_domain_started_net` and `on_domain_qdb_create` (net qube start).

```python
 630      @qubes.events.handler("property-set:netvm")
 631      def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
 632          """Replaces the current NetVM with a new one and fires
 633          net-domain-connect event
 634          """
 635          # pylint: disable=unused-argument
 636          if oldvalue is not None and oldvalue.is_running():
 637              oldvalue.reload_connected_ips()
 638  
 639          if newvalue is None:
 640              return
 641  
 642          if newvalue.is_running():
 643              newvalue.reload_connected_ips()
 644  
 645          if self.is_running():
 646              # refresh only network-related entries to avoid resetting
 647              # unrelated QubesDB entries such as keyboard layout
 648              self.update_qdb_netvm_entries()
 649              if not self.is_paused():
 650                  self.attach_network()
 651  
 652              newvalue.fire_event("net-domain-connect", vm=self)
 653  
 654      @qubes.events.handler("net-domain-connect")
 655      def on_net_domain_connect(self, event, vm):
 656          """Reloads the firewall config for vm"""
 657          # pylint: disable=unused-argument
 658          self.reload_firewall_for_vm(vm)
```

```python
 764      @qubes.events.handler("domain-pre-spawn")
 765      def on_pre_spawn(self, event, **kwargs):
 766          """Prepare qubesdb in netvm entries before relevant interface
 767          is created"""
 768          # pylint: disable=unused-argument
 769          if self.netvm:
 770              self.netvm.reload_connected_ips()
 771              self.netvm.set_mapped_ip_info_for_vm(self)
 772              self.netvm.reload_firewall_for_vm(self)  # pylint: disable=no-member
```

The shutdown handler of the mixin today (the client side does nothing for the net qube):

```python
 309      @qubes.events.handler("domain-shutdown")
 310      def on_domain_shutdown_net(self, event, **kwargs):
 311          """Cleanup network interfaces of connected, running VMs.
 312  
 313          This will allow re-reconnecting them cleanly later.
 314          """
 315          # pylint: disable=unused-argument
 316          deferred_from = self.features.get("deferred-netvm-original", None)
 317          if deferred_from is not None:
 318              del self.features["deferred-netvm-original"]
 319          for vm in self.connected_vms:
 320              if not vm.is_running():
 321                  continue
 322              try:
 323                  vm.detach_network()
 324              except (qubes.exc.QubesException, libvirt.libvirtError):
 325                  # ignore errors
 326                  pass
```

The agent applies a rule set like this (https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L619-L643). A new address gets an empty chain first, so it falls through to `policy drop` while `prepare_rules()` resolves hostnames; a known address keeps its old chain until `run_nft()`:

```python
 619      def apply_rules_family(self, source, rules, family):
 620          """
 621          Apply rules for given source address.
 622          Handle only rules for given address family (IPv4 or IPv6).
 623  
 624          :param source: source address
 625          :param rules: rules list
 626          :param family: address family, either 4 or 6
 627          :return: None
 628          """
 629  
 630          chain = self.chain_for_addr(source)
 631          if chain not in self.chains[family]:
 632              self.create_chain(source, chain, family)
 633  
 634          (nft, dns) = self.prepare_rules(chain, rules, family)
 635          self.run_nft(nft)
 636          self.update_dns_info(source, dns)
 637  
 638          connections = self.conntrack_get_connections(family, source)
 639          for con in connections:
 640              is_blocked = self.is_blocked(rules, con, dns)
 641              if is_blocked:
 642                  self.conntrack_drop(source, con)
 643  
```

No code in `qubesagent/firewall.py` deletes or flushes a `qbs-<ip>` chain except `cleanup()` at service stop (it deletes the tables). The main loop handles one QubesDB event at a time (L344-407); hostname lookups are blocking `socket.getaddrinfo()` calls (L137-154).

## E3. What the worker hears when a client leaves

- Netvm changed away: `/connected-ips` and `/connected-ips6` are rewritten (https://github.com/QubesOS/qubes-core-admin/blob/a9419362d5b9acfb72f855c8037f8d7323180505/qubes/vm/mix/net.py#L544-L561). The list is every qube whose `netvm` is this qube, running or not, and it holds `visible_ip`, which differs from the routed address when `net.fake-ip` is set.
- Client stops: nothing. Client deleted: nothing.

```python
 544      def reload_connected_ips(self):
 545          """
 546          Update list of IPs possibly connected to this machine.
 547          This is used by qubes-firewall to implement anti-spoofing.
 548          """
 549          connected_ips = [
 550              str(vm.visible_ip)
 551              for vm in self.connected_vms
 552              if vm.visible_ip is not None
 553          ]
 554          connected_ips6 = [
 555              str(vm.visible_ip6)
 556              for vm in self.connected_vms
 557              if vm.visible_ip6 is not None
 558          ]
 559  
 560          self.untrusted_qdb.write("/connected-ips", " ".join(connected_ips))
 561          self.untrusted_qdb.write("/connected-ips6", " ".join(connected_ips6))
```

## E4. What a released agent does with a drop-only rule set, and with removed entries

```python
 115      def read_rules(self, target):
 116          """Read rules from QubesDB and return them as a list of dicts"""
 117          entries = self.qdb.multiread('/qubes-firewall/{}/'.format(target))
 118          assert isinstance(entries, dict)
 119          # drop full path
 120          entries = dict(((k.split('/')[3], v.decode())
 121                          for k, v in entries.items()))
 122          if 'policy' not in entries:
 123              raise RuleParseError('No \'policy\' defined')
 124          policy = entries.pop('policy')
 125          rules = []
 126          for ruleno, rule in sorted(entries.items()):
 127              if len(ruleno) != 4 or not ruleno.isdigit():
 128                  raise RuleParseError(
 129                      'Unexpected non-rule found: {}={}'.format(ruleno, rule))
 130              rule_dict = dict(elem.split('=') for elem in rule.split(' '))
 131              if 'action' not in rule_dict:
 132                  raise RuleParseError('Rule \'{}\' lack action'.format(rule))
 133              rules.append(rule_dict)
 134          rules.append({'action': policy})
 135          return rules
```

`{"policy": "drop"}` gives `rules == [{'action': 'drop'}]`: the chain is replaced by one reject rule, no lookup, no error. Removed entries give `RuleParseError("No 'policy' defined")`, which `handle_addr()` reports through `log_error()` (`notify-send` in the net qube) before it applies drop, and it does so again for every address still listed at each reload (`for source_addr in self.list_targets(): self.handle_addr(source_addr)`, L359 and L368):

```python
 309      def handle_addr(self, addr):
 310          try:
 311              rules = self.read_rules(addr)
 312              self.apply_rules(addr, rules)
 313          except RuleParseError as e:
 314              self.log_error(
 315                  'Failed to parse rules for {} ({}), blocking traffic'.format(
 316                      addr, str(e)
 317                  ))
 318              self.apply_rules(addr, [{'action': 'drop'}])
 319          except RuleApplyError as e:
 320              self.log_error(
 321                  'Failed to apply rules for {} ({}), blocking traffic'.format(
 322                      addr, str(e))
 323              )
 324              # retry with fallback rules
 325              try:
 326                  self.apply_rules(addr, [{'action': 'drop'}])
 327              except RuleApplyError:
 328                  self.log_error(
 329                      'Failed to block traffic for {}'.format(addr))
 330  
 331          self.update_handled(addr)
```

## E5. Why the netvm change is handled in `property-pre-set:netvm`

```python
 596      @qubes.events.handler("property-pre-set:netvm")
 597      def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
 598          """Run sanity checks before setting a new NetVM"""
 599          # pylint: disable=unused-argument
 600          if newvalue is not None:
 601              if (
 602                  not self.app.vmm.offline_mode
 603                  and self.is_running()
 604                  and not newvalue.is_running()
 605              ):
 606                  raise qubes.exc.QubesVMNotStartedError(
 607                      newvalue,
 608                      "Cannot dynamically attach to stopped qube {!s}".format(
 609                          newvalue
 610                      ),
 611                  )
 612  
 613          deferred_from = self.features.get("deferred-netvm-original", None)
 614          if self.is_paused():
 615              if deferred_from is None:
 616                  self.features["deferred-netvm-original"] = getattr(
 617                      oldvalue, "name", ""
 618                  )
 619              return
 620  
 621          # don't check oldvalue, because it's missing if it was default
 622          if deferred_from is None:
 623              if self.netvm is None:
 624                  return
 625              if not (self.is_running() and self.netvm.is_running()):
 626                  return
 627  
 628          self.detach_network()
```

`qubes/app.py` L2047-2049, in `on_property_pre_set_default_netvm`: "Use pre-set event instead of pre-reset, so it can get both old and new values, and perform necessary actions. Especially, it needs to detach old netvm."

After the change the qube's addresses on the old net qube are gone:

```python
  49  def _default_ip(self):
  50      if not self.is_networked():
  51          return None
  52      if self.netvm is not None:
  53          return self.netvm.get_ip_for_vm(self)  # pylint: disable=no-member
  54  
  55      return self.get_ip_for_vm(self)
  56  
  57  
  58  def _default_ip6(self):
  59      if not self.is_networked():
  60          return None
  61      if not self.features.check_with_netvm("ipv6", False):
  62          return None
  63      if self.netvm is not None:
  64          return self.netvm.get_ip6_for_vm(self)  # pylint: disable=no-member
  65  
  66      return self.get_ip6_for_vm(self)
```

`property-pre-set:netvm` has no other handler in qubes-core-admin. `apply_deferred_netvm()` fires it a second time on unpause with `newvalue=self.netvm` (L374-380); `self.netvm` is then the new net qube, so the patch skips the drop on this second call (`newvalue != self.netvm`); the rules are published there when the interface is attached.

## E6. Qubes sharing a manually set address

marmarek, https://github.com/QubesOS/qubes-issues/issues/11365#issuecomment-7620971537 (11 Dec 2026): "This should be okay, as long as they are not running at the same time. In fact, it may be desirable, for example if you have different versions of some network service, and want easy way to switch between them."

New qubes get the lowest free qid, and the default address is derived from it (`get_new_unused_qid`, `qubes/app.py` L906-911; `get_ip_for_vm`, `net.py` L212-221), so a new qube takes over the address of the last deleted one at once. Disposables use a random `dispid` that is not reused for a week (`app.py` L754-756, L913-927).

## E7. A QubesDB write to a net qube that is shutting down

From the verifier's run on stock 4.3.53 (client started 0.2 to 1.1 s after its net qube began to shut down, 5 of 5):

```
qubesd[...]: ERROR: vm.<client>: Start failed: (104, 'Connection reset by peer')
qubesd[...]: ERROR: unhandled exception while calling src=b'dom0' meth=b'admin.vm.Start' dest=b'<client>' arg=b'' len(untrusted_payload)=0
  File ".../qubes/vm/qubesvm.py", line 1479, in start
    await self.fire_event_async("domain-pre-spawn", pre_event=True, start_guid=start_guid)
```

`domain-shutdown` handlers in qubes-core-admin besides the net mixin: `qubes/vm/dispvm.py:860` (removes the disposable), `qubes/vm/appvm.py:185`, `qubes/vm/templatevm.py:111`, `qubes/vm/mix/dvmtemplate.py:162`, `qubes/ext/block.py:641`. Handlers run in order and an exception in one skips the rest (`qubes/events.py` `_fire_event`). The mixin's handler already ignores errors from `vm.detach_network()` (L321-326).

## E8. The existing report and the tracker rule

QubesOS/qubes-issues#6733, "Firewall rules are not cleaned up" (3hhh, 24 Jun 2021, R4.0; labels `P: default`, `C: networking`, `eol-4.0`; closed as not planned by the EOL bot on 5 Aug 2023, no fix):

> When VMs are shut down, deleted or attached to other netvms, firewall rules in their firewall VM are not cleaned up. [...] This may be bad in combination with race conditions (old rules still in place when a new VM is attached): if IPs are re-used; if a VM is temporarily attached to another netvm, rules are changed and is attached back to its original netvm

unman (member), https://github.com/QubesOS/qubes-issues/issues/6733#issuecomment-867580459: "When the qube is attached to a new netvm, the existing rules are overwritten, so *that* shouldn't be an issue. The same applies if an IP is reused. [...] nft provides atomic writes which should occur before the interface is brought up - worth checking the scope for a race, but I don't think it can happen."

The bot's closing comment: "If anyone believes that this issue should be reopened and reassigned to an active milestone, please leave a brief comment. (For example, if a bug still affects Qubes OS 4.1, then the comment "Affects 4.1" will suffice.)"

https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html, "New issues should not be duplicates of existing issues": "For bug reports, if you find an issue that is the same as or subsumes yours, leave a comment on the existing bug report issue rather than opening a new one, even if the existing bug report is closed (unless the existing issue was fixed a long time ago, in which case it's likely a different bug with similar symptoms). [...] If a bug report was closed due to all affected releases reaching end of life at the time, and you're experiencing the same bug on a currently-supported release, please leave a comment saying so. We will reopen the issue and update it to reflect the fact that it has been reported to affect the currently-supported release."

Duplicate search, 14 Dec 2026 (GitHub search without login, open and closed issues and PRs in QubesOS/*, 16 queries; our `submissions.md`, both ACTIONS.md files, the judge queue and the tracker): no open issue or PR covers this. Related and different: #11365 with core-admin#1011 (two running qubes with one address), #11372 with core-admin#1015 (preloaded disposables), #11352 (stopping the firewall service), #2248 (forwarding when the service fails), #164 (2011, per-vif iptables rules, closed 2015). Our open core-admin PRs #1011, #1029 and #999 touch `qubes/vm/mix/net.py`; overlap is checked with `git apply --3way --check` once the patch exists.

## E9. Commit subjects of this file

`git log --no-merges -- qubes/vm/mix/net.py` on `main`: "Fix deferred netvm detachment", "Set deferred netvm for paused clients on shutdown", "Create qubesdb entries in netvm earlier in qube startup sequence", "Enable changing netvm when old netvm is halted", "vm: update only network QDB entries on netvm change", "vm/net: make 'dns' property visible in Admin API", "net: avoid assigning .0 and .255 IPs for higher VM ID".

## E10. The stated design, and the precedent for per-address cleanup in the vif script

marmarek, qubes-core-agent-linux commit 68b61c2c6d1b18dff4db1c06f6c82521202b7a2c (19 Dec 2019, "network: setup anti-spoofing firewall rules before enabling the interface"), https://github.com/QubesOS/qubes-core-agent-linux/commit/68b61c2c6d1b18dff4db1c06f6c82521202b7a2c :

> Note the rules for actual VM traffic (qvm-firewall) are properly enforced - until those rules are loaded, traffic from appropriate vif interface is blocked. But this relies on proper source IP address, anti-spoofing rules need to be setup race-free.

That holds for an address the worker sees for the first time (`create_chain()` makes an empty chain, E2). It doesn't hold once a chain exists.

Demi Marie Obenour, commit a8588c4e9c0a7b03de9888eb75be564db3fcad80 (6 Dec 2020, "Purge stale connection tracking entries"): "This ensures that a VM cannot use connection tracking entries created by another VM." The purge is in `network/vif-route-qubes` (L215-218 on `main`) and runs for every address of the interface at `online` and at `offline`, before `ip link set dev "${vif}" group 2 up` (L233).

marmarek, qubes-core-admin commit 9bbac9005ffb31eb1a903b33041d7f80e44cbb51 (22 Jun 2024, "Create qubesdb entries in netvm earlier in qube startup sequence"): the entries are written at `domain-pre-spawn` because the "vif hotplug script is called in netvm when libvirt creates connected the domain, even if it's created paused".

## E11. The worker re-reads every published entry

At service start and at each reload the worker applies whatever is published, for every address (https://github.com/QubesOS/qubes-core-agent-linux/blob/573c5c057134b6966c2d507e671d7f55dfbd5e1b/qubesagent/firewall.py#L358-L370):

```python
 358          # initial load
 359          for source_addr in self.list_targets():
 360              self.handle_addr(source_addr)
 361          self.update_connected_ips(4)
 362          self.update_connected_ips(6)
 363          while not self.terminate_requested:
 364              if self.reload_requested:
 365                  clock_monotonic = time.clock_gettime(time.CLOCK_MONOTONIC)
 366                  clock_monotonic = int(clock_monotonic * 1_000_000)
 367                  self.sd_notify(f'RELOADING=1\nMONOTONIC_USEC={clock_monotonic}')
 368                  for source_addr in self.list_targets():
 369                      self.handle_addr(source_addr)
 370                  self.reload_requested = False
```

A reload is requested by SIGHUP (`Type=notify-reload` in `vm-systemd/qubes-firewall.service`), which `network/qubes-setup-dnat-to-ns` sends whenever the net qube's DNS servers change:

```python
 144      if os.path.exists('/run/qubes-service/qubes-firewall'):
 145          subprocess.call(["systemctl",
 146                           "--no-block",
 147                           "try-reload-or-restart",
 148                           "qubes-firewall.service"
 149          ])
```

So after a chain is emptied inside the net qube, the next reload fills it from QubesDB again, with the rules of the qube that left.

## E12. One address on two interfaces

An HVM's emulated network card uses an interface of its stubdomain, and its PV interface has the same address. `vif-route-qubes offline` runs for the stubdomain's interface when the guest's PV drivers unplug the emulated card (our QubesOS/qubes-core-admin#1029 relies on that: it refuses a netvm change "while the stubdomain has a vif"). The script's existing per-address cleanup at `offline` already ignores this (it purges the address's conntrack entries and deletes it from the `downstream` set, L215-225). Emptying the firewall chain there would leave the PV interface without rules until the next reload; a qube without qrexec gets none after `domain-start`.

## Sketch of option B (not the final patch)

```diff
@@ def on_domain_shutdown_net(self, event, **kwargs):
         if deferred_from is not None:
             del self.features["deferred-netvm-original"]
+        if self.netvm is not None:
+            self.netvm.reload_firewall_for_vm(self, attached=False)
         for vm in self.connected_vms:
@@
-    def reload_firewall_for_vm(self, vm):
-        """Reload the firewall rules for the vm"""
+    def reload_firewall_for_vm(self, vm, attached=True):
+        """Reload the firewall rules for the vm
+
+        :param bool attached: False when the vm has stopped or is leaving \
+            this netvm: drop its traffic, so that its rules do not apply \
+            to the next qube that connects with the same address
+        """
@@
             self.untrusted_qdb.rm(base_dir)
             # write new rules
-            for key, value in vm.firewall.qdb_entries(
-                addr_family=addr_family
-            ).items():
+            entries = {"policy": "drop"}
+            if attached:
+                entries = vm.firewall.qdb_entries(addr_family=addr_family)
+            for key, value in entries.items():
                 self.untrusted_qdb.write(base_dir + key, value)
@@ def on_property_pre_set_netvm(self, event, name, newvalue, oldvalue=None):
         deferred_from = self.features.get("deferred-netvm-original", None)
+        if self.is_running() and self.netvm is not None:
+            self.netvm.reload_firewall_for_vm(self, attached=False)
         if self.is_paused():
```
