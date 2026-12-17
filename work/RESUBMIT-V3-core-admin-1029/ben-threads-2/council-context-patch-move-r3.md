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


## Decided plan (PLAN.md, plan council rounds 1-3, round 3 clean)
# PLAN: rework QubesOS/qubes-core-admin#1029 after ben-grande's answers of 17 Dec

Written 17 Dec 2026 by Claude Opus 5.5, revised after plan rounds 1 and 2 (round-N/RESPONSES.md) (lane RESUBMIT-V3-core-admin-1029), from PR head 5d9c809f, `main` fb2b66d8, QubesOS/qubes-vmm-xen#231 (13c2c99c) and QubesOS/qubes-vmm-xen-stubdom-linux#78 (3d6d8ac7).

## Problem

ben answered both threads: regression tests are "worth it" even after #231 and #78 merge (r4959710479, on net.py:622), and moving `detach_network()` to `property-set:netvm` is "worth it ... Even if it is a PR separate from this one", because "`pre_event` handlers should really avoid writing things" (r4959664519, on app.py:2052). The refusal #1029 adds would block the switch #231 and #78 make work, so it goes.

## Facts the plan rests on (perf3bm, stock packages, boot_id 7824a2b8)

- `main` already reads the vif to detach from the live libvirt XML; only a guard needs `self.netvm`. `pre-set` also writes `deferred-netvm-original` for paused qubes.
- On `main`, `qubes-prefs default_netvm <same value>` detaches every running qube using it: `pre-set` detaches, then `on_property_reset_netvm()` returns early because new equals old, so nothing reattaches (`_property_set` has no equality check). The move fixes this too.
- Automatic template discovery skips `os=Windows` templates (e6edbabf, marmarek, 2018; `QUBES_TEST_TEMPLATES` bypasses it), and openQA's QWT jobs don't run these tests (`system_tests.pm` loads before `windows_install.pm`).
- A Windows qube with Qubes Windows Tools (clone of another lane's qube) unplugs the emulated card at boot and uses "Xen PV Network Device #0". After `qvm-prefs netvm` while it runs, on stock packages, its adapter has only 169.254.25.67 and no reply in 120 s, with no stubdomain vif involved. QWT's `network-setup.exe` is started from the registry's `Autostart` list and adds the address with `AddIPAddress`. The patched result is reported only after it runs.
- The unit test makes libvirt report a detach failure; a timeout alone triggers forced removal in libxl. On `main` the change is then refused; with the move the new value is set and the old vif kept. A retry repairs a direct change to another net qube, but not a change to none or a `default_netvm` change (work/retry-results.txt).

## Options: shape of the PRs

A. #1029 becomes the HVM regression tests (its topic, QubesOS/qubes-issues#6829, needs #231/#78 to pass); the handler move is a new PR that doesn't depend on the Xen fixes and stays a draft until the failed-detach handling is decided. Chosen.
B. Both in #1029: two unrelated changes with different merge dependencies (tests wait for vmm-xen, the move doesn't); our C1.6 rule says one problem per PR.
C. #1029 becomes the move, tests a new PR: the 622 thread asked for the tests on #1029, and #1029's title and tag belong to #6829.

## Options: the tests

T1. In `VmNetworkingMixin` (qubes/tests/integ/network.py, next to test_110/test_111): a normal HVM from the template, and an HVM kept on its emulated card with the issue's reproducer options (`xen_emul_unplug=ide-disks module_blacklist=xen_netfront`), the path Windows without the PV network driver takes. Ping an address reachable only through the new net qube (take `test0` down in the old one), with the existing `ping_deadline_ip`; assert which path each HVM uses from the stubdomain's `device/vif`. Chosen.
T2. Add a Windows test that looks up an `os=Windows` template: new lookup code, never runs in openQA, and the stock run lost the address for a QWT reason. Not now: the net.py reply asks ben whether a Windows test should check which net qube the vif uses even when Windows loses its address, or whether the Linux tests plus the Windows run on the proof page are enough.
T3. An openQA Perl test in the QWT jobs: another repository, same QWT failure. Left for the maintainers' answer.

## Options: the move

M1. `pre-set` keeps only the `QubesVMNotStartedError` check; `set` writes the deferred feature (paused) or detaches (running, old netvm running, or a deferred change pending) before attaching; `apply_deferred_netvm()` fires `property-set` also for netvm none; `detach_network()` drops its netvm guard. Chosen: it is what ben asked, and pre-set no longer writes. Because of the two cases a retry doesn't repair, the new PR opens as a draft: its body states them and asks how a failed detach in `property-set:netvm` should be handled, and the app.py reply asks the same. Deciding the detach from the live interface was tried and rejected (it breaks `test_145`/`test_209`, which test behaviour).
M2. Move only `detach_network()`, keep the feature write in `pre-set`: still writes in a pre-event, against ben's reason.

## Maintainers' preference (evidence)

- ben, r4959664519 and r4959710479 (above); marmarek, core-admin#859: write the failing test first; core-admin#1006: tests in their own commits.
- Repository idiom: HVM integration tests set `virt_mode = "hvm"` on a test qube (devices_pci.py, misc.py); dynamic netvm tests ping in a bounded loop (test_110, test_111).
- core-admin guide: subjects under 60 characters, `tests:` prefix for test commits, a `Requires:` line for companion PRs.

## Commits

- #1029 (branch fix/hvm-stubdom-netvm-change, force-pushed): `tests: change netvm of a running HVM`. The body says a PV network driver unplugs the emulated card at boot (ben, 4947973959) and that the emulated-card test needs #231 and #78.
- New draft PR (branch netvm-detach-on-set): `Detach the old netvm in property-set:netvm`, then `tests: keep qubes connected if default_netvm doesn't change` with two TC_90_Qubes tests (same default_netvm value; a change refused after a running and a paused qube passed), both failing on `main` and with the fix reverted.

## Proof

perf3bm under LOCK. Tests: qubesd stopped, tree on PYTHONPATH (as PERF-855-BEN did): the new tests on stock xen/stubdomain packages (emulated card fails), with the #231/#78 builds (both pass), stock again (fails). Move: `qubes-core-dom0` 4.3.53 plus M1 built as an RPM and installed: `qubes-prefs default_netvm <same>` with a running qube on the default, stock, patched, stock again; with the patched package also netvm changes of running PVH and HVM qubes, netvm none, a paused qube; existing network tests 000, 001_*, 110, 111, 112, 113, 114 with the move on PYTHONPATH. Windows: the clone with the #231/#78 builds too, and re-running `network-setup.exe` after the switch.

## Choice

A + T1 + M1, the M1 PR as a draft until ben says how a failed detach should be handled. Plan council: round 1 blocking (3 points), round 2 blocking (1 point), round 3 clean; every point answered in round-N/RESPONSES.md.



## Unit arms
```
Unit arms (CI container localhost/qubes-ci-ca: qubes/tests/vm/mix/net.py plus TC_90_Qubes test_208..211), tests commit 8bea6f57
=== main + tests
content tree dd426377
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
2 failed, 15 passed, 1 skipped, 26 subtests passed in 2.07s

=== fix + tests
content tree ef1bd7e4
17 passed, 1 skipped, 26 subtests passed in 2.10s

=== fix reverted
content tree dd426377
FAILED qubes/tests/app.py::TC_90_Qubes::test_210_default_netvm_set_same
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
2 failed, 15 passed, 1 skipped, 26 subtests passed in 2.30s

=== mutant: early deferred write only
content tree f7fab3aa
FAILED qubes/tests/app.py::TC_90_Qubes::test_211_default_netvm_change_refused
1 failed, 16 passed, 1 skipped, 26 subtests passed in 2.49s

```
## Failed-detach retry experiment
```
Scratch unit experiment (not committed; work/scratch_detach_fail.py): detach_network() raises libvirtError on the first attempt and succeeds on the retry. In-memory values only; nothing is saved (admin.property.Set saves only after setattr returns).
=== main (fb2b66d8)
RESULT reset-to-default first: libvirtError
RESULT reset-to-default first attempt: detach called for ['test-inst-test'] netvm after: test-inst-netvm2 default: False
RESULT reset-to-default retry: detach called for ['test-inst-test'] netvm: test-inst-netvm1
FRESULT direct-to-netvm2 first: libvirtError
RESULT direct-to-netvm2 first attempt: detach called for ['test-inst-test'] netvm after: test-inst-netvm1
RESULT direct-to-netvm2 retry: detach called for ['test-inst-test'] netvm: test-inst-netvm2
FRESULT direct-to-none first: libvirtError
RESULT direct-to-none first attempt: detach called for ['test-inst-test'] netvm after: test-inst-netvm1
RESULT direct-to-none retry: detach called for ['test-inst-test'] netvm: None
FRESULT default first: libvirtError
RESULT default first attempt: detach called for ['test-alt-dvm']
RESULT default after failure: default netvm1 appvm netvm netvm1 appvm_alt netvm netvm1
RESULT default retry: detach called for ['test-alt-dvm', 'test-dvm']

=== move (b1e6a3c1)
RESULT reset-to-default first: libvirtError
RESULT reset-to-default first attempt: detach called for ['test-inst-test'] netvm after: test-inst-netvm1 default: True
RESULT reset-to-default retry: detach called for [] netvm: test-inst-netvm1
FRESULT direct-to-netvm2 first: libvirtError
RESULT direct-to-netvm2 first attempt: detach called for ['test-inst-test'] netvm after: test-inst-netvm2
RESULT direct-to-netvm2 retry: detach called for ['test-inst-test'] netvm: test-inst-netvm2
FRESULT direct-to-none first: libvirtError
RESULT direct-to-none first attempt: detach called for ['test-inst-test'] netvm after: None
RESULT direct-to-none retry: detach called for [] netvm: None
FRESULT default first: libvirtError
RESULT default first attempt: detach called for ['test-alt-dvm']
RESULT default after failure: default netvm2 appvm netvm netvm2 appvm_alt netvm netvm2
RESULT default retry: detach called for ['test-template']

```
## Round 1 responses
# Responses to move patch round 1 (critic: GPT 6.3 Astra), by Claude Opus 5.5

## Blocking

1. Failed detach leaves the setting inconsistent with the running qube. Accepted as the open question, not fixed in code. The PR goes out as a draft; its body states both cases a retry doesn't repair (a removal, a `default_netvm` change; work/retry-results.txt) and asks ben how a failed detach in `property-set:netvm` should be handled. Making both recoverable before merge, with regression tests from the scratch experiment, depends on his answer (accept it as a reported error, or fail closed), so it isn't decided here.
2. Running templates get a `detach_network()` call. Fact accepted, change rejected as out of scope (C3.8 outcome c):
   - Only `TemplateVM` defines its own netvm default (`qubes/vm/templatevm.py:60-66`, `default=None`); every other class uses `NetVMMixin.netvm` (`default=lambda self: self.app.default_netvm`). A template whose netvm is left at default has no vif, so `detach_network()` reads the live XML, finds no interface and returns without calling libvirt (`net.py:470-487`); a template with an explicit netvm isn't in the loop (`property_is_default`).
   - The cause is on `main`: `on_property_set_default_netvm()` passes the old global value as `oldvalue` to every qube with a default netvm, templates included, and `main` already acts on it for them (`oldvalue.reload_connected_ips()`, and `pre-set:netvm` checks the new global value for templates). Limiting that propagation is a change to `app.py` beyond ben's request; a value filter can't tell a template from a follower when the new default is none. It goes to the tracker as its own item.
   - `test_210` asserts about the qube that uses the default, which is the behaviour the commit message names; the template's no-op call is the pre-existing propagation, not that behaviour.

## Non-blocking

- Event ownership and deferred changes: agreed, no change.
- Successful transitions: agreed; integration results come from the perf3bm run.
- Fixtures: `_add_netvm()` stays limited to the new tests; `test_208`/`test_209` are left as they are, because changing tests whose behaviour isn't the bug is churn (C4.3). The unused attach and `create_qdb_entries` patches are removed from `test_211`; it still fails on `main`, passes with the fix, fails with the fix reverted, and the early-deferred-write mutant still fails it alone (work/unit-arms.txt).
- Fix commit wording: all five suggestions applied: symptom first, the mechanism ("property-reset:netvm then skips the reattachment because the old and new values match"), the long sentence split, "Move the detachment and the deferred change to property-set:netvm, and leave only validation in the pre-set handler.", "A deferred change to no net qube must fire property-set:netvm too, to detach the old interface." style-check: 0 failures, 0 warnings.
- Scope and disclosure: agreed; the draft explains the open failure semantics; neither commit claims to fix the HVM issue.

## Round 2 responses
# Responses to move patch round 2 (critic: GPT 6.3 Astra), by Claude Opus 5.5

## Blocking

1. Failed detach, now with the reset case. Accepted as a discussion draft, as the critic's own choice says. The scratch experiment now has the reset case too (work/retry-results.txt): with the move, `del vm.netvm` with a failing detach drops the override (netvm1 by default) and keeps the old vif, and the retry calls nothing; on `main` the reset is refused and the retry applies it. The draft's body names all three cases a retry doesn't repair (a removal, a reset to the default, a `default_netvm` change) and asks ben how a failed detach in `property-set:netvm` should be handled; recovery and its regression tests depend on his answer. The queue item says draft, and the reply in the app.py thread asks the same question.

## Non-blocking

- Event ownership and scope: agreed, no change.
- Deferred removal and interface selection: agreed, no change; `test_145` and `test_146` keep their expectations.
- Template handling: agreed; the proof page and the item notes record it exactly: one extra `detach_network()` call per running template whose netvm is left at default, which reads the domain XML and returns without a libvirt detach; the propagation fix stays separate (tracker).
- Regression tests: the unused `create_qdb_entries` mock is removed from `test_210`; the four arms still hold (main + tests: both fail; fix: 17 passed; fix reverted: both fail; early-deferred-write mutant: `test_211` fails alone).
- Commit wording: subject is now "Detach the old net qube in property-set:netvm"; the tests commit says "A refusal must not queue a new change on a paused qube." Both messages: 0 failures, 0 warnings.
- Commit structure: agreed. The branch size warning: the fix commit changes 44 lines in net.py and 3 in app.py because moving the detach also moves the deferred-feature write (ben's reason), needs the deferred removal to fire `property-set`, and makes the `self.netvm` guard in `detach_network()` wrong (the new value can be none when it runs); each of the three is needed for the move to work, so they stay one change.

Lint on the final branch: All done! ✨ 🍰 ✨
3 files would be left unchanged.
Your code has been rated at 10.00/10

## Planned framing of the draft PR (the body is written later from the final facts; this is its decision content)

- Opened as a draft. Lead: setting the default net qube to its current value disconnects running qubes that use it.
- Visible question: a libvirt error while detaching now comes after the new value is set, so the qube keeps its old vif while netvm shows the new one. Retrying a direct switch calls detach again, but retrying a removal, a reset to the default or a default_netvm change calls nothing. How should a failed detach in property-set:netvm be handled: as a reported error, as a failed attach is today, or by failing closed?
- The reply in ben's app.py thread links the draft and asks the same question.
