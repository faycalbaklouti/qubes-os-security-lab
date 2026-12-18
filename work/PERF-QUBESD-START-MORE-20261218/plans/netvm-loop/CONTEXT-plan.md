# Context: current QubesOS/qubes-core-admin main fb2b66d8 excerpts for netvm-loop

## qubes/vm/mix/net.py:69-87
```python
def _setter_netvm(self, prop, value):
    # pylint: disable=unused-argument
    if value is None:
        return None
    if not value.provides_network:
        raise qubes.exc.QubesValueError(
            "The {!s} qube does not provide network".format(value)
        )

    # skip check for netvm loops during qubes.xml loading, to avoid tricky
    # loading order
    if self.events_enabled:
        if value is self or value in self.app.domains.get_vms_connected_to(
            self
        ):
            raise qubes.exc.QubesValueError("Loops in network are unsupported")
    return value
```

## qubes/vm/mix/net.py:256-266
```python
        return "255.255.255.255" if self.is_networked() else None

    @property
    def connected_vms(self):
        """Return a generator containing all domains connected to the current
        NetVM.
        """
        for vm in self.app.domains:
            if getattr(vm, "netvm", None) is self:
                yield vm
```

## qubes/vm/mix/net.py:288-310
```python
    @qubes.events.handler("domain-load")
    def on_domain_load_netvm_loop_check(self, event):
        # pylint: disable=unused-argument
        # make sure there are no netvm loops - which could cause qubesd
        # looping infinitely
        if not self.netvm:
            return
        if self is self.netvm:
            self.log.error(
                "vm '%s' network-connected to itself, breaking the "
                "connection",
                self.name,
            )
            self.netvm = None
        elif self.netvm in self.app.domains.get_vms_connected_to(self):
            self.log.error(
                "netvm loop detected on '%s', breaking the connection",
                self.name,
            )
            self.netvm = None

    @qubes.events.handler("domain-shutdown")
    def on_domain_shutdown_net(self, event, **kwargs):
```

## qubes/app.py:885-903
```python
    def get_vms_connected_to(self, netvm):
        new_vms = {self[netvm]}
        dependent_vms = set()

        # Dependency resolving only makes sense on NetVM (or derivative)
        #       if not self[netvm_qid].is_netvm():
        #           return set([])

        while new_vms:
            cur_vm = new_vms.pop()
            for vm in cur_vm.connected_vms:
                if vm in dependent_vms:
                    continue
                dependent_vms.add(vm)
                #               if vm.is_netvm():
                new_vms.add(vm)

        return dependent_vms
```

## qubes/app.py:989-1007
```python
def _setter_default_netvm(app, prop, value):
    # skip netvm loop check while loading qubes.xml, to avoid tricky loading
    # order
    if not app.events_enabled:
        return value

    if value is None:
        return value
    # forbid setting to a value that would result in netvm loop
    for vm in app.domains:
        if not hasattr(vm, "netvm"):
            continue
        if not vm.property_is_default("netvm"):
            continue
        if value == vm or value in app.domains.get_vms_connected_to(vm):
            raise qubes.exc.QubesPropertyValueError(
                app, prop, value, "Network loop on '{!s}'".format(vm)
            )
    return value
```

## qubes/ext/gui.py:48-66
```python

    @staticmethod
    def displays_itself(vm, guivm, default_guivm):
        seen = set()
        while guivm is not None:
            if guivm is vm:
                return True
            if guivm in seen:
                return True
            seen.add(guivm)
            if not hasattr(guivm, "guivm"):
                return False
            if guivm.property_is_default("guivm"):
                guivm = default_guivm
            else:
                guivm = guivm.guivm
        return False

    @qubes.ext.handler("property-pre-set:guivm")
```

## qubes/ext/gui.py:94-107
```python

    @qubes.ext.handler("domain-load")
    def on_domain_load_guivm_loop_check(self, vm, event):
        # pylint: disable=unused-argument
        # A guivm loop crashes qubesd
        if not hasattr(vm, "guivm"):
            return
        if self.displays_itself(vm, vm.guivm, vm.app.default_guivm):
            vm.log.error(
                "guivm loop detected on '%s' through '%s', removing its guivm",
                vm.name,
                vm.guivm,
            )
            vm.guivm = None
```

## qubes/tests/vm/mix/net.py:109-123
```python
    def test_143_netvm_loopback(self):
        vm = self.get_vm()
        self.app.domains = {1: vm, vm: vm}
        self.addCleanup(self.app.domains.clear)
        self.assertPropertyInvalidValue(vm, "netvm", vm)

    def test_144_netvm_loopback2(self):
        vm = self.get_vm()
        self.setup_netvms(vm)
        vm.netvm = None
        self.netvm2.netvm = self.netvm1
        vm.provides_network = True
        self.netvm1.netvm = vm
        self.assertPropertyInvalidValue(vm, "netvm", self.netvm2)
```
