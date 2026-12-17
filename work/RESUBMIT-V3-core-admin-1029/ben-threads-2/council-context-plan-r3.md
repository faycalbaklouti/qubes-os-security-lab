# Context for the plan council: rework of QubesOS/qubes-core-admin#1029

## The review comments being answered (verbatim, from the PR)
### ben-grande 2026-12-16T13:58:02Z qubes/vm/mix/net.py:622 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947011327
`detach_network` at the end. Does checking it here blocks switching netvm of any HVM?

### ben-grande 2026-12-16T13:59:28Z qubes/app.py:2052 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947035467
Why? It is already being called inside `pre-set` event in `vm/mix/net.py`.

### faycalbaklouti 2026-12-16T14:53:43Z qubes/app.py:2052 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947852989
The second loop fires `property-pre-set:netvm` per qube. Since the handler ends with `detach_network()`, a later qube could refuse after earlier ones had already detached. The refusal leaves `default_netvm` unchanged, so `on_property_set_default_netvm()` never runs and those qubes stay disconnected. The first loop checks all qubes before detaching any. Without those three lines, the new app test fails because `detach_network()` is called twice. The `pre-set` check covers direct `netvm` changes and has no side effects when repeated.

Written with AI assistance (code read and the unit test run by Claude Opus 5.5, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).


### faycalbaklouti 2026-12-16T14:53:55Z qubes/vm/mix/net.py:622 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947856162
No, only an HVM still using the emulated card. It blocks a running qube only if its stubdomain still lists an interface under `device/vif` in xenstore. PV and PVH qubes have no stubdomain, so they never reach the xenstore read. PV network drivers unplug the emulated card at boot. On `DEVICE_DELETED`, the Linux stubdomain removes the interface, leaving `device/vif` empty so the running HVM can switch netvm. In a live test, PV, PVH and PV-driver HVM qubes changed netvm. Only the HVM booted with `module_blacklist=xen_netfront` was refused. Checking first rejects the change before setting `deferred-netvm-original` or calling `detach_network()`.

Written with AI assistance (code and test records checked by Claude Opus 5.5, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).


### ben-grande 2026-12-16T15:00:37Z qubes/vm/mix/net.py:622 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4947973959
This behavior of unplugging at boot should be included in the commit message. Also, please write integration tests for normal HVM and for Windows HVM.

### ben-grande 2026-12-16T15:13:08Z qubes/app.py:2052 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4948174133
I am trying to understand this response. What you mean is that you are moving part of the `pre-set` check earlier because the `pre-set` has `detach_network`, and if some qube fails on `pre-set`, it could stop loading for other qubes. But the new function is not theonly possible failure/rejection on `pre-set`, there is also the `QubesVMNotStartedError` if the new netvm is not running.

Can you try to move the `detach_network` to `property-set:netvm` instead? One of the reasons the deferred feature is being set on `pre-set` is because `detach_network` is there, if it could be moved to `set`, we'd have less of such issues.

### faycalbaklouti 2026-12-17T04:34:19Z qubes/vm/mix/net.py:622 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4957300141
I haven't done either yet, because I'm not sure this PR should stay. With QubesOS/qubes-vmm-xen#231 and QubesOS/qubes-vmm-xen-stubdom-linux#78, a running HVM on its emulated card moves to the new net qube. This check would block the switch because the stubdomain still has its vif at that point. Once both are installed, we'd have to revert the check and remove any integration tests for the refusal. I tested the switch with a Linux HVM on its emulated card, not with Windows.

Should I close this PR in favour of those two PRs? Should I instead write integration tests for the switch on both normal and Windows HVMs?

Written with AI assistance (code read by Claude Opus 5.5, fixes and their tests by Claude Fable 5.1 and reviewed by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).


### faycalbaklouti 2026-12-17T04:40:16Z qubes/app.py:2052 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4957341345
Yes, but only the new check runs earlier. When `default_netvm` changes, a first pass checks every qube using the default before any gets `property-pre-set:netvm`. `pre-set` still starts with that check for direct `netvm` changes. The rest of `pre-set` stays put, including `QubesVMNotStartedError`, the deferred netvm feature and `detach_network()`.

`pre-set` ends by detaching a running qube from its net qube. The new check depends on each qube's stubdomain, so it can refuse a later qube after earlier ones have passed and detached. The refusal prevents storing the new value, so `property-set:default_netvm` never fires and nothing reattaches them. They stay without network while their settings still show the old net qube. The first pass catches the refusal before any detach, so all qubes stay on the old default net qube.

`QubesVMNotStartedError` works differently because every qube gets the same new net qube. If that net qube stays stopped, the first running qube refuses the change before any qube is detached.

Moving `detach_network()` to `property-set:netvm` would keep the earlier qubes attached when a later check refuses. I haven't tried it yet because we're still discussing whether to keep this PR in the other thread. If it closes, the first pass goes with it.

Written with AI assistance (code read by Claude Opus 5.5 and checked by GPT 6.3 Astra, reply drafted by Claude Opus 5.5 and trimmed by GPT 6.3 Astra).


### ben-grande 2026-12-17T09:03:44Z qubes/app.py:2052 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959664519
> Moving `detach_network()` to `property-set:netvm` would keep the earlier qubes attached when a later check refuses. I haven't tried it yet because we're still discussing whether to keep this PR in the other thread. If it closes, the first pass goes with it.

It is worth it, because in the future, there might be a some rejection/exception raised on `property-pre-set:netvm`, and `pre_event` handlers should really avoid writing things. Even if it is a PR separate from this one.

### ben-grande 2026-12-17T09:07:53Z qubes/vm/mix/net.py:622 https://github.com/QubesOS/qubes-core-admin/pull/1029#discussion_r4959710479
> Should I close this PR in favour of those two PRs? Should I instead write integration tests for the switch on both normal and Windows HVMs?

Yes. Even if both PRs on vmm-xen amd vmm-xen-stubdom-linux are merged, it is worth it to have regression tests.

### ben-grande 2026-12-16T13:54:05Z issue comment https://github.com/QubesOS/qubes-core-admin/pull/1029#issuecomment-7773044561
> The real fix belongs in libxl and the stubdomain.

Interested in doing that?

### marmarek 2026-12-16T15:27:36Z issue comment https://github.com/QubesOS/qubes-core-admin/pull/1029#issuecomment-7776100555
> The real fix belongs in libxl and the stubdomain.

I would insist on a proper fix here. Preferably also sent upstream (but parallel PR to our repo is okay too).

### faycalbaklouti 2026-12-16T23:03:30Z issue comment https://github.com/QubesOS/qubes-core-admin/pull/1029#issuecomment-7788648817
The fix is in two PRs. https://github.com/QubesOS/qubes-vmm-xen/pull/231 carries a libxl patch, written for upstream Xen without a Signed-off-by, that removes and adds the vif of the stubdomain together with the guest's vif on NIC hotplug. https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78 makes the Linux stubdomain bridge a vif that arrives after boot and drop it when no emulated NIC needs it. I ran the issue's Linux reproducer on bare-metal Qubes OS 4.3.2. After switching net qubes on stock packages, the old net qube received 20 packets from the running HVM in 20 s and the new one received none. With both changes, the old received 0 and the new 20. Traffic stopped on `netvm none`. PV, PVH and PV-driver HVM qubes still switch as before.

Once the two land, this PR can close. Should we keep its refusal until then, so a running HVM with only an emulated NIC gets an error instead of silently staying on the old net qube? Ben's inline requests (integration tests and moving `detach_network` to `property-set:netvm`) concern that refusal, so I'll wait for your decision.

Written with AI assistance (patches and test scripts by Claude Fable 5.1, reviewed by GPT 6.3 Astra, reply drafted by Claude Fable 5.1, trimmed by GPT 6.3 Astra).



## qubes-core-admin main fb2b66d8: qubes/vm/mix/net.py (apply_deferred_netvm, detach_network, reset/pre-set/set handlers)
```python
    async def apply_deferred_netvm(self):
        """Apply deferred netvm changes in case qube could not apply it at the
        time it was requested."""
        if getattr(self, "is_preload", False):
            # Networking of preloaded disposable must be done when it is being
            # marked as used, so we guarantee that it finishes before the user
            # can use the disposable.
            return
        deferred_from = self.features.get("deferred-netvm-original", None)
        if deferred_from is None:
            return
        oldvalue = None
        if deferred_from in self.app.domains:
            oldvalue = self.app.domains[deferred_from]
        if self.netvm and not self.netvm.is_running():
            # Too early to create routing table. Happens when shutting down
            # netvm and not starting it before attempting to use the client.
            # This function will be called again by domain-start of the netvm.
            return
        self.fire_event(
            "property-pre-set:netvm",
            pre_event=True,
            name="netvm",
            newvalue=self.netvm,
            oldvalue=oldvalue,
        )
        if self.netvm:
            self.fire_event(
                "property-set:netvm",
                name="netvm",
                newvalue=self.netvm,
                oldvalue=oldvalue,
            )
        del self.features["deferred-netvm-original"]
        # Guarantee that uplink has been concluded (established or absent).
        await asyncio.wait_for(
            self.run_service_for_stdio(
                "qubes.WaitForNetworkUplink", user="root"
            ),
            timeout=10,
        )
...
    def detach_network(self):
        """Detach machine from it's netvm"""

        if not self.is_running():
            raise qubes.exc.QubesVMNotRunningError(self)
        deferred_from = self.features.get("deferred-netvm-original", None)
        if self.netvm is None and deferred_from is None:
            raise qubes.exc.QubesVMError(
                self, "netvm should not be {}".format(self.netvm)
            )

        # Properties extracted from libvirt_domain to support deferred netvm.
        root = lxml.etree.fromstring(self.libvirt_domain.XMLDesc())
        eth = root.find(".//interface[@type='ethernet']")

        if self.is_paused():
            self.log.warning(
                "Deferred detaching libvirt net device because qube is paused"
            )
            if deferred_from is not None or eth is None:
                return
            backend = eth.find("backenddomain")
            if backend is None:
                return
            backend_name = backend.get("name")
            if backend_name not in self.app.domains:
                return
            self.features["deferred-netvm-original"] = str(backend_name)
            return

        if eth is None:
            return
        self.libvirt_domain.detachDevice(lxml.etree.tostring(eth).decode())

...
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

    @qubes.events.handler("property-set:netvm")
    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
        """Replaces the current NetVM with a new one and fires
        net-domain-connect event
        """
        # pylint: disable=unused-argument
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

    @qubes.events.handler("net-domain-connect")
    def on_net_domain_connect(self, event, vm):
        """Reloads the firewall config for vm"""
        # pylint: disable=unused-argument
        self.reload_firewall_for_vm(vm)

    @qubes.events.handler("property-set:ip", "property-reset:ip")

```

## main: qubes/app.py default_netvm handlers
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

## main: qubes/tests/__init__.py list_templates (Windows excluded since e6edbabf, 2018)
```python


def list_templates():
    """Returns tuple of template names available in the system."""
    global _templates
    if _templates is None:
        if "QUBES_TEST_TEMPLATES" in os.environ:
            _templates = os.environ["QUBES_TEST_TEMPLATES"].split()
    if _templates is None:
        try:
            app = qubes.Qubes()
            _templates = tuple(
                vm.name
                for vm in app.domains
                if isinstance(vm, qubes.vm.templatevm.TemplateVM)
                and vm.features.get("os", None) != "Windows"
            )
            app.close()
            del app
        except OSError:
            _templates = ()

```

## main: qubes/tests/integ/network.py (existing dynamic tests and ping commands)
```python
    def test_110_dynamic_attach(self):
        self.testvm1.netvm = None
        self.loop.run_until_complete(self.start_vm(self.testvm1))
        self.testvm1.netvm = self.testnetvm
        # wait for it to settle down
        ping_cmd = f"until ping -W 1 -n -c 1 {self.test_ip}; do sleep 1; done"
        self.assertEqual(self.run_cmd(self.testvm1, ping_cmd, timeout=10), 0)

    def test_111_dynamic_detach_attach(self):
        self.loop.run_until_complete(self.start_vm(self.testvm1))
        self.testvm1.netvm = None
        # wait for it to settle down
        self.loop.run_until_complete(
            self.testvm1.run_for_stdio("udevadm settle")
        )
        self.testvm1.netvm = self.testnetvm
        ping_cmd = f"until ping -W 1 -n -c 1 {self.test_ip}; do sleep 1; done"
        self.assertEqual(self.run_cmd(self.testvm1, ping_cmd, timeout=10), 0)

    def test_112_reattach_after_provider_shutdown(self):
class VmNetworkingMixin:
    test_ip = "192.168.123.45"
    test_name = "test.example.com"

    ping_cmd = "ping -W 1 -n -c 1 {target}"
    ping_ip = ping_cmd.format(target=test_ip)
    ping_name = ping_cmd.format(target=test_name)
    ping_deadline_cmd = (
        "i=0;"
        "while test $i -le 10; do "
        "  if ping -w 2 -n -c 1 {target}; then exit 0; fi;"
        "  i=$((i+1)); sleep 1; "
        "done; exit 4"
    )
    ping_deadline_ip = ping_deadline_cmd.format(target=test_ip)
    ping_deadline_name = ping_deadline_cmd.format(target=test_name)

    # filled by load_tests
    template = None


```

## openQA (openqa-tests-qubesos main.pm): `system_tests.pm` is loaded in the SYSTEM_TESTS block, before the WINDOWS_VERSION block that loads `windows_install.pm`; the QWT jobs (system_tests_qwt_win10, _win11) set WINDOWS_VERSION and TEST_WINDOWS_GUI_INTERACTIVE but no SYSTEM_TESTS.

## Windows probe 2 on perf3bm (bare metal Qubes OS 4.3.2, stock packages, clone of a Windows qube with Qubes Windows Tools), decisive lines
```
== probe2 start 2026-12-17T14:53:15Z host=perf3bm boot_id=7824a2b8-eb42-41a8-83e8-a7c58072aefd KSM run=0
xen-libs-4.19.6-7.fc41.x86_64 xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch 
2026-12-17T14:53:16Z starting e2e-r1029t-win (netvm e2e-r1029t-fwa)
  start exit 0 at 2026-12-17T14:53:41Z
-- 2026-12-17T14:53:41Z vifs: guest [backend=677 state=4 ] stubdomain [backend=677 state=-1 ]; fwa=677 fwb=678
-- QWT and drivers:
LogDir           : Q:\Qubes Logs
LogLevel         : 3
LogRetention     : 604800
LogSafeFlush     : 0
InstallDir       : C:\Program Files\Qubes Tools\
SeamlessMode     : 0
DisableCursor    : 1
GuiAgentPath     : C:\Program Files\Qubes Tools\bin\gui-agent.exe
Autostart        : {C:\Program Files\Qubes Tools\bin\network-setup.exe}
FullscreenWidth  : 1024
FullscreenHeight : 768
PSPath           : Microsoft.PowerShell.Core\Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Invisible Things Lab\Qubes Tools
PSParentPath     : Microsoft.PowerShell.Core\Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Invisible Things Lab
PSChildName      : Qubes Tools
PSDrive          : HKLM
PSProvider       : Microsoft.PowerShell.Core\Registry
FriendlyName                           Status InstanceId             
------------                           ------ ----------             
Xen PV Network Device #0               OK     XENVIF\VEN_XP&DEV_NET\0
Microsoft Kernel Debug Network Adapter OK     ROOT\KDNIC\0000        
  (exit 0)
-- waiting up to 180 s for a reply from 192.168.123.45 through e2e-r1029t-fwa:
reply after 0 s: Reply from 192.168.123.45: bytes=32 time<1ms TTL=64
  (exit 0)
Name       InterfaceDescription     Status MacAddress       
----       --------------------     ------ ----------       
Ethernet 2 Xen PV Network Device #0 Up     00-16-3E-5E-6C-00
InterfaceAlias              IPAddress   PrefixOrigin
--------------              ---------   ------------
Ethernet 2                  10.137.0.13       Manual
Loopback Pseudo-Interface 1 127.0.0.1      WellKnown
InterfaceAlias NextHop    
-------------- -------    
Ethernet 2     10.137.0.10
  (exit 0)
2026-12-17T14:53:57Z qvm-prefs e2e-r1029t-win netvm e2e-r1029t-fwb
  exit 0
  test0 down in e2e-r1029t-fwa
-- 2026-12-17T14:53:57Z vifs: guest [backend=678 state=4 ] stubdomain [backend=677 state=-1 ]; fwa=677 fwb=678
-- waiting up to 120 s for a reply from 192.168.123.45 (only e2e-r1029t-fwb has it now):
no reply in 120 s
  (exit 1)
Name       InterfaceDescription     Status MacAddress       
----       --------------------     ------ ----------       
Ethernet 2 Xen PV Network Device #0 Up     00-16-3E-5E-6C-00
InterfaceAlias              IPAddress     PrefixOrigin
--------------              ---------     ------------
Ethernet 2                  169.254.25.67    WellKnown
Loopback Pseudo-Interface 1 127.0.0.1        WellKnown
  (exit 1)
-- 2026-12-17T14:56:07Z vifs: guest [backend=678 state=4 ] stubdomain [backend=677 state=-1 ]; fwa=677 fwb=678
-- qubesdb seen by the guest network config:
   dom0 view: ip=10.137.0.13 visible_gateway=10.137.0.11
2026-12-17T14:56:08Z shutting down e2e-r1029t-win
  shutdown exit 0
== probe2 end 2026-12-17T14:56:20Z
PROBE2-EXIT-0
```

## Qubes Windows Tools network-setup (qubes-core-agent-windows 02d51a1, src/network-setup/qubes-network-setup.c excerpts)
```c

#include <qubesdb-client.h>
#include <log.h>

// TODO: make this configurable
const PSTR g_VmAdapterDescriptions[] = { "Xen PV Network Device #0", "Realtek RTL8139C+ Fast Ethernet NIC", "Intel(R) PRO/1000 MT Network Connection"};

BOOL AdapterNameMatch(IN PSTR adapterName)
{
    for (int i = 0; i < ARRAYSIZE(g_VmAdapterDescriptions); i++)
    {
        if (0 == strcmp(adapterName, g_VmAdapterDescriptions[i]))
            return TRUE;
    }

    return FALSE;
}
                        goto cleanup;
                    }
                    addrCurrent = addrCurrent->Next;
                }

                LogInfo("Adding IP 0x%x (0x%x)", ip, netmask);
                status = AddIPAddress(ip, netmask, adapterInfoCurrent->Index, &nteContext, &nteInstance);
                if (status != ERROR_SUCCESS)
                {
                    win_perror2(status, "AddIPAddress");
                    goto cleanup;
}

int __cdecl wmain(int argc, WCHAR *argv[])
{
    UNREFERENCED_PARAMETER(argc);
    UNREFERENCED_PARAMETER(argv);
    return SetupNetwork();
}

```

## Round 1 and round 2 responses
# Responses to plan round 1 (critic: GPT 6.3 Astra), by Claude Opus 5.5

## Blocking

1. Failed detach after the property write. Accepted in part.
   - Exercised it: a scratch test in the unit fixture (`vm.netvm = netvm2` with `detach_network()` raising `libvirtError`, not committed; work/scratch_detach_fail.py and work/unit-arms.txt). On `main` the exception comes from `pre-set`: netvm stays netvm1, attach not called. With M1 it comes from `set`: netvm is netvm2 in memory, the old vif stays, attach not called, and `admin.property.Set` doesn't save. A failure in the `default_netvm` loop also stops the qubes after it.
   - How likely: libxl falls back to a forced remove when a vif removal times out (`tools/libs/light/libxl_device.c:1186-1188`, "Timeout reached, initiating forced remove"), so this needs a libvirt-level error, not a stuck backend.
   - Not changed in code: `qubes.property.__set__` stores the value before `property-set` fires, and a set handler can't restore the old value without firing the netvm events again. `main` already has the same post-write failure for `attach_network()` in this handler. ben asked for exactly this move ("`pre_event` handlers should really avoid writing things").
   - Put to ben: the new PR states the trade-off in one visible sentence, and the reply in the app.py thread asks whether it is acceptable. Rejected only the "before submitting" timing: the PR with the code in front of him is the concrete form of his "Can you try...", and nothing merges before his review.
2. Windows. Accepted. T1 stays as Linux coverage. The reply in the net.py thread asks ben directly whether a Windows test should check which net qube the Windows HVM's vif uses, even when Windows loses its address, or whether the Linux tests plus the Windows run on the proof page are enough. The Windows part stays open until he answers. The Windows clone also runs with the #231/#78 builds before the reply reports a patched result.
3. Installed package. Accepted.
   - `test_211` now has a paused qube that passes validation before the refusing qube; it asserts no detach, the old default and no `deferred-netvm-original`. Three arms (work/unit-arms.txt): fails on `main` with the tests, passes with M1 (17 passed), fails with M1 reverted (same content tree as `main` + tests, dda7f278).
   - Build `qubes-core-dom0` from v4.3.53 (installed on perf3bm) plus M1, install it under LOCK, and run `qubes-prefs default_netvm <same value>` with a running qube that uses the default: stock, patched, stock again, checking the qube's vif and a ping. With the patched package also: netvm change of running PVH and HVM qubes, netvm none, a paused qube's deferred change.

## Non-blocking

- A versus B/C: agreed, no change.
- T1 design: accepted. One helper for the switch sequence, connectivity checked before the switch, `test0 down` asserted, `ping_deadline_ip` reused, and each test now asserts which path the HVM uses through the stubdomain's `device/vif` (empty after the PV driver unplugged the card; present with the emulated card).
- M1 details: accepted. The old netvm's running state is computed once and used for the detach and for `reload_connected_ips()`; the stale comment about a missing oldvalue is gone; `property-set` is fired for netvm none; the detach happens before the early return; existing paused, reset and provider-restart tests are kept and pass.
- Commits and dependencies: accepted. `tests:` subject, the unplug-at-boot explanation in the body, a bare `QubesOS/qubes-issues#6829` line (related, not closing), `Requires:` lines for #231 and #78 in the PR body, fix and its tests in separate commits, the guide's lint and unit checks on both trees.
- Wording: all four accepted. "Automatic template discovery excludes Windows, and the QWT jobs don't run these tests"; "the Windows qube lost its address after the switch on stock packages" (patched result reported only after it runs); "an address reachable only through the new net qube"; the Windows question asked directly in the net.py thread, and the handler thread answered separately with the new PR's link.
- PR presentation: accepted; the bodies follow D2.6 (behaviour first, bold Testing and verification spoiler, decisive trace folds, disclosure).

# Responses to plan round 2 (critic: GPT 6.3 Astra), by Claude Opus 5.5

## Blocking

1. A failed detach that a retry doesn't repair. Accepted.
   - Added the retries to the experiment (work/scratch_detach_fail.py, results in work/retry-results.txt; detach raises `libvirtError` once, then succeeds):

     | Case | `main` after failure | `main` retry | M1 after failure | M1 retry |
     |---|---|---|---|---|
     | `vm.netvm` to another net qube | refused, netvm1 | detach, netvm2 | netvm2 set, old vif | detach runs, repaired |
     | `vm.netvm` to none | refused, netvm1 | detach, none | none set, old vif | no detach, not repaired |
     | `default_netvm` change | refused, default netvm1 | detach for both qubes | default netvm2, old vifs | no detach for them, not repaired |

   - Tried deciding the detach from the live interface instead of `oldvalue` (detach whenever the qube runs and isn't paused): it repairs the "none" retry, but `test_145` ("connecting netvm again") and `test_209` assert no detach for a qube that had no net qube, which is behaviour, not the bug, so it isn't the fix. The `default_netvm` retry can't be repaired in this handler at all, because an unchanged default fires no `property-set:netvm` (that is also what fixes the same-value disconnect).
   - So, as suggested: the handler move goes out as a draft PR, not as ready to merge. Its body states the two cases in one visible sentence with a direct question (how should a failed detach in `property-set:netvm` be handled: accept it as a reported error like a failed attach today, or make it fail closed), and the reply in the app.py thread links the draft and asks the same. I don't claim the existing `attach_network()` failure is equivalent; the body says only that a failed attach already happens after the write.

## Non-blocking

- A versus B/C: agreed, no change.
- T1: agreed; the initial ping, the asserted `test0 down` and the stubdomain vif checks stay; #1029 keeps both `Requires:` links.
- Windows: agreed. The net.py reply asks whether a backend assertion is enough (which net qube the vif uses, even when Windows loses its address) or whether he wants the QWT jobs (T3). The proof page reports the unassisted Windows result and the result after rerunning `network-setup.exe` separately.
- M1 apart from the failure path: agreed; it matches the reviewed branch (stopped-provider check in `pre-set`, both writes in `set`, the original deferred value kept, detach before the `None` return, `property-set` fired for a deferred removal, `oldvalue_running` reused, stale comment removed).
- Unit tests and proof: agreed; provider-restart cases (`test_112`, `test_113`, `test_114`) join the regression run; the proof page keeps the installed-RPM arms apart from the `PYTHONPATH` integration runs.
- Commits: agreed; one `tests:` commit on #1029, fix and its tests separate on the new branch.
- Wording, all accepted and applied: "Windows lost its configured address after the switch on stock packages" (no cause claimed); "The unit test makes libvirt report a detach failure. A timeout alone triggers forced removal in libxl."; the #1029 commit body now says "Without the Xen PV network driver, the HVM keeps its emulated card. Traffic then goes through the stubdomain's vif." with "net qube" in prose and `netvm` for the property (also in the `test_116` docstring); the unit-test commit body is now the suggested two sentences.
- Presentation: agreed; behaviour first, the failed-detach consequence visible in the new PR, testing in the bold fold, decisive trace folds, references and disclosure last, one reply per thread.

## Branch netvm-detach-on-set (new draft PR), diff against main
```diff
commit 920624c6
tests: keep qubes connected if default_netvm doesn't change

Running qubes must stay connected when the default net qube stays the
same or another qube refuses the change. A refusal must leave no
deferred change on a paused qube.

commit 3458516f
Detach the old netvm in property-set:netvm

The property-pre-set:netvm handler detached a running qube from its net
qube before the change was accepted. When the change then didn't
happen, nothing attached the qube again. Setting default_netvm to its
current value disconnected every running qube that uses it, and a later
qube refusing a default_netvm change left the earlier ones disconnected,
or with a deferred change if they were paused.

Detach in property-set:netvm, right before attaching the new net qube,
and set deferred-netvm-original for a paused qube there too, so
property-pre-set:netvm only checks the new value. Fire
property-set:netvm from apply_deferred_netvm() also when there is no
new net qube, since the detach happens there now. detach_network()
takes the interface from the libvirt domain, so it no longer needs the
netvm property.

diff --git a/qubes/app.py b/qubes/app.py
index f1c806e9..f83b8b40 100644
--- a/qubes/app.py
+++ b/qubes/app.py
@@ -2045,8 +2045,7 @@ class Qubes(qubes.PropertyHolder):
         for vm in self.domains:
             if hasattr(vm, "netvm") and vm.property_is_default("netvm"):
                 # Use pre-set event instead of pre-reset, so it can get both
-                # old and new values, and perform necessary actions.
-                # Especially, it needs to detach old netvm.
+                # old and new values, and perform necessary checks.
                 vm.fire_event(
                     "property-pre-set:netvm",
                     pre_event=True,
diff --git a/qubes/tests/app.py b/qubes/tests/app.py
index 1b66fe22..06d97cf9 100644
--- a/qubes/tests/app.py
+++ b/qubes/tests/app.py
@@ -1504,6 +1504,82 @@ class TC_90_Qubes(qubes.tests.QubesTestCase):
 
         self.app.default_netvm = None
 
+    def test_210_default_netvm_set_same(self):
+        netvm = self.app.add_new_vm(
+            "AppVM",
+            name="netvm1",
+            template=self.template,
+            label="red",
+            provides_network=True,
+            netvm=None,
+        )
+        self.app.default_netvm = netvm
+        with (
+            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
+            mock.patch(
+                "qubes.vm.mix.net.NetVMMixin.attach_network"
+            ) as mock_attach,
+            mock.patch(
+                "qubes.vm.mix.net.NetVMMixin.detach_network", autospec=True
+            ) as mock_detach,
+            mock.patch("qubes.vm.qubesvm.QubesVM.create_qdb_entries"),
+        ):
+            self.app.default_netvm = netvm
+            detached = [call.args[0] for call in mock_detach.call_args_list]
+            self.assertNotIn(self.appvm, detached)
+            mock_attach.assert_not_called()
+
+        self.app.default_netvm = None
+
+    def test_211_default_netvm_change_refused(self):
+        netvm1 = self.app.add_new_vm(
+            "AppVM",
+            name="netvm1",
+            template=self.template,
+            label="red",
+            provides_network=True,
+            netvm=None,
+        )
+        netvm2 = self.app.add_new_vm(
+            "AppVM",
+            name="netvm2",
+            template=self.template,
+            label="red",
+            provides_network=True,
+            netvm=None,
+        )
+        refusing_vm = self.app.add_new_vm(
+            "AppVM", name="test-vm", template=self.template, label="red"
+        )
+        self.app.default_netvm = netvm1
+
+        def refuse(subject, event, **kwargs):
+            # pylint: disable=unused-argument
+            raise qubes.exc.QubesValueError("refused")
+
+        refusing_vm.add_handler("property-pre-set:netvm", refuse)
+        self.addCleanup(
+            refusing_vm.remove_handler, "property-pre-set:netvm", refuse
+        )
+        with (
+            mock.patch("qubes.vm.qubesvm.QubesVM.is_running", lambda x: True),
+            mock.patch(
+                "qubes.vm.qubesvm.QubesVM.is_paused",
+                lambda vm: vm is self.appvm_alt,
+            ),
+            mock.patch("qubes.vm.mix.net.NetVMMixin.attach_network"),
+            mock.patch(
+                "qubes.vm.mix.net.NetVMMixin.detach_network"
+            ) as mock_detach,
+            mock.patch("qubes.vm.qubesvm.QubesVM.create_qdb_entries"),
+        ):
+            with self.assertRaises(qubes.exc.QubesValueError):
+                self.app.default_netvm = netvm2
+            mock_detach.assert_not_called()
+
+        self.assertIs(self.appvm.netvm, netvm1)
+        self.assertNotIn("deferred-netvm-original", self.appvm_alt.features)
+
     def test_300_preload_default_dispvm(self):
         """Fire event for new setting from no previous one."""
         self.appvm.features["preload-dispvm-max"] = "1"
diff --git a/qubes/vm/mix/net.py b/qubes/vm/mix/net.py
index 8fabb070..e8e23e56 100644
--- a/qubes/vm/mix/net.py
+++ b/qubes/vm/mix/net.py
@@ -378,13 +378,12 @@ class NetVMMixin(qubes.events.Emitter):
             newvalue=self.netvm,
             oldvalue=oldvalue,
         )
-        if self.netvm:
-            self.fire_event(
-                "property-set:netvm",
-                name="netvm",
-                newvalue=self.netvm,
-                oldvalue=oldvalue,
-            )
+        self.fire_event(
+            "property-set:netvm",
+            name="netvm",
+            newvalue=self.netvm,
+            oldvalue=oldvalue,
+        )
         del self.features["deferred-netvm-original"]
         # Guarantee that uplink has been concluded (established or absent).
         await asyncio.wait_for(
@@ -458,10 +457,6 @@ class NetVMMixin(qubes.events.Emitter):
         if not self.is_running():
             raise qubes.exc.QubesVMNotRunningError(self)
         deferred_from = self.features.get("deferred-netvm-original", None)
-        if self.netvm is None and deferred_from is None:
-            raise qubes.exc.QubesVMError(
-                self, "netvm should not be {}".format(self.netvm)
-            )
 
         # Properties extracted from libvirt_domain to support deferred netvm.
         root = lxml.etree.fromstring(self.libvirt_domain.XMLDesc())
@@ -610,30 +605,25 @@ class NetVMMixin(qubes.events.Emitter):
                     ),
                 )
 
+    @qubes.events.handler("property-set:netvm")
+    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
+        """Replaces the current NetVM with a new one and fires
+        net-domain-connect event
+        """
+        # pylint: disable=unused-argument
+        oldvalue_running = oldvalue is not None and oldvalue.is_running()
         deferred_from = self.features.get("deferred-netvm-original", None)
         if self.is_paused():
             if deferred_from is None:
                 self.features["deferred-netvm-original"] = getattr(
                     oldvalue, "name", ""
                 )
-            return
-
-        # don't check oldvalue, because it's missing if it was default
-        if deferred_from is None:
-            if self.netvm is None:
-                return
-            if not (self.is_running() and self.netvm.is_running()):
-                return
-
-        self.detach_network()
+        elif self.is_running() and (
+            deferred_from is not None or oldvalue_running
+        ):
+            self.detach_network()
 
-    @qubes.events.handler("property-set:netvm")
-    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
-        """Replaces the current NetVM with a new one and fires
-        net-domain-connect event
-        """
-        # pylint: disable=unused-argument
-        if oldvalue is not None and oldvalue.is_running():
+        if oldvalue_running:
             oldvalue.reload_connected_ips()
 
         if newvalue is None:

```

## Branch fix/hvm-stubdom-netvm-change (#1029), diff against main
```diff
commit 418fc677
tests: change netvm of a running HVM

An HVM unplugs its emulated network card at boot when its Xen PV
network driver loads, and then uses its own vif like a PVH qube.
Without the Xen PV network driver, the HVM keeps its emulated card.
Traffic then goes through the stubdomain's vif.

Test a net qube change of a running HVM in both cases, with a ping to an
address reachable only through the new net qube. The test with the
emulated card needs QubesOS/qubes-vmm-xen#231 and
QubesOS/qubes-vmm-xen-stubdom-linux#78; without them the traffic stays
on the old net qube.

QubesOS/qubes-issues#6829

diff --git a/qubes/tests/integ/network.py b/qubes/tests/integ/network.py
index 37fd25a6..4b04d180 100644
--- a/qubes/tests/integ/network.py
+++ b/qubes/tests/integ/network.py
@@ -1105,6 +1105,51 @@ class VmNetworkingMixin:
         self.loop.run_until_complete(self.start_vm(self.proxy))
         self.assertEqual(self.run_cmd(self.testvm1, self.ping_ip), 0)
 
+    def _stubdom_vifs(self):
+        return self.app.vmm.xs.ls(
+            "", "/local/domain/{}/device/vif".format(self.testvm1.stubdom_xid)
+        )
+
+    def _dynamic_netvm_change(self):
+        self.assertEqual(self.run_cmd(self.testvm1, self.ping_ip), 0)
+        self.testvm1.netvm = self.testnetvm2
+        # only the new netvm can answer now
+        self.assertEqual(
+            self.run_cmd(self.testnetvm, "ip link set test0 down"), 0
+        )
+        self.assertEqual(self.run_cmd(self.testvm1, self.ping_deadline_ip), 0)
+
+    def test_115_dynamic_netvm_change_hvm(self):
+        """Change netvm of a running HVM
+
+        Its Xen PV network driver unplugs the emulated network card at boot,
+        so its traffic goes through its own vif.
+        """
+        self.testvm1.virt_mode = "hvm"
+        self.loop.run_until_complete(self.start_vm(self.testvm1))
+        self.assertFalse(self._stubdom_vifs())
+        self._dynamic_netvm_change()
+
+    def test_116_dynamic_netvm_change_hvm_emulated_nic(self):
+        """Change netvm of a running HVM that uses the emulated network card
+
+        Without a Xen PV network driver, the card stays, and its traffic goes
+        through the vif of the stubdomain.
+        """
+        self.testvm1.virt_mode = "hvm"
+        self.testvm1.kernelopts += (
+            " xen_emul_unplug=ide-disks module_blacklist=xen_netfront"
+        )
+        self.loop.run_until_complete(self.start_vm(self.testvm1))
+        self.assertTrue(self._stubdom_vifs())
+        cmd = (
+            "dev=$(basename $(dirname /sys/class/net/*/device)) && "
+            "ip addr add {ip} dev $dev && ip link set $dev up && "
+            "ip route add {gw} dev $dev && ip route add default via {gw}"
+        ).format(ip=self.testvm1.visible_ip, gw=self.testvm1.visible_gateway)
+        self.assertEqual(self.run_cmd(self.testvm1, cmd), 0)
+        self._dynamic_netvm_change()
+
     def test_200_fake_ip_simple(self):
         """Test hiding VM real IP
 

```

## Unit arms
```
=== base+tests
tree 4cd79f25 (content tree dda7f278)
RESULT exception: detach failed
RESULT netvm after: test-inst-netvm1 attach called: False
1 passed in 0.38s
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
2 failed, 15 passed, 1 skipped, 26 subtests passed in 2.43s

=== fix+tests
tree 1f79737d (content tree c385f5e7)
RESULT exception: detach failed
RESULT netvm after: test-inst-netvm2 attach called: False
1 passed in 0.28s
17 passed, 1 skipped, 26 subtests passed in 2.06s

=== fix-reverted
tree a2953602 (content tree dda7f278)
RESULT exception: detach failed
RESULT netvm after: test-inst-netvm1 attach called: False
1 passed in 0.37s
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
2 failed, 15 passed, 1 skipped, 26 subtests passed in 1.51s

```
## Failed-detach retry experiment
```
Scratch unit experiment (not committed): detach_network() raises libvirtError on the first attempt, succeeds on the retry.
=== main (fb2b66d8)
RESULT direct-to-netvm2 first: libvirtError
RESULT direct-to-netvm2 after failure: netvm test-inst-netvm1
RESULT direct-to-netvm2 retry: detach called True netvm test-inst-netvm2
FRESULT direct-to-none first: libvirtError
RESULT direct-to-none after failure: netvm test-inst-netvm1
RESULT direct-to-none retry: detach called True netvm None
FRESULT default first: libvirtError
RESULT default after failure: default netvm1 appvm netvm netvm1 appvm_alt netvm netvm1
RESULT default retry: detach called 2 times

=== move (85cf8463)
RESULT direct-to-netvm2 first: libvirtError
RESULT direct-to-netvm2 after failure: netvm test-inst-netvm2
RESULT direct-to-netvm2 retry: detach called True netvm test-inst-netvm2
FRESULT direct-to-none first: libvirtError
RESULT direct-to-none after failure: netvm None
RESULT direct-to-none retry: detach called False netvm None
FRESULT default first: libvirtError
RESULT default after failure: default netvm2 appvm netvm netvm2 appvm_alt netvm netvm2
RESULT default retry: detach called 1 times

```
