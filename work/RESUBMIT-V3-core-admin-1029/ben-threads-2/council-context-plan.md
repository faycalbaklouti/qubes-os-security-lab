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

## Draft of the move (M1), uncommitted diff against main
```diff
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
diff --git a/qubes/vm/mix/net.py b/qubes/vm/mix/net.py
index 8fabb070..19039ea6 100644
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
@@ -610,29 +605,24 @@ class NetVMMixin(qubes.events.Emitter):
                     ),
                 )
 
+    @qubes.events.handler("property-set:netvm")
+    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
+        """Replaces the current NetVM with a new one and fires
+        net-domain-connect event
+        """
+        # pylint: disable=unused-argument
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
+            deferred_from is not None
+            or (oldvalue is not None and oldvalue.is_running())
+        ):
+            self.detach_network()
 
-    @qubes.events.handler("property-set:netvm")
-    def on_property_set_netvm(self, event, name, newvalue, oldvalue=None):
-        """Replaces the current NetVM with a new one and fires
-        net-domain-connect event
-        """
-        # pylint: disable=unused-argument
         if oldvalue is not None and oldvalue.is_running():
             oldvalue.reload_connected_ips()
 

```
