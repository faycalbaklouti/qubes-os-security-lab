# Context: current QubesOS/qubes-core-admin main fb2b66d8 excerpts for sort-key

## qubes/app.py:741-800
```python
class VMCollection:
    """A collection of Qubes VMs

    VMCollection supports ``in`` operator. You may test for ``qid``, ``name``
    and whole VM object's presence.

    Iterating over VMCollection will yield machine objects.
    """

    def __init__(self, app):
        self.app = app
        self._dict = {}
        # Recently used disposable IDs: dispid -> destroy seconds since epoch
        self._recent_dispids = {}
        # Avoid reuse of disposable IDs for one week
        self._no_dispid_reuse_period = 7 * 24 * 60 * 60

    def close(self):
        del self.app
        self._dict.clear()
        del self._dict

    def __repr__(self):
        return "<{} {!r}>".format(
            self.__class__.__name__, list(sorted(self.keys()))
        )

    def items(self):
        """Iterate over ``(qid, vm)`` pairs"""
        for qid in self.qids():
            yield (qid, self[qid])

    def qids(self):
        """Iterate over all qids

        qids are sorted by numerical order.
        """

        return iter(sorted(self._dict.keys()))

    keys = qids

    def names(self):
        """Iterate over all names

        names are sorted by lexical order.
        """

        return iter(sorted(vm.name for vm in self._dict.values()))

    def vms(self):
        """Iterate over all machines

        vms are sorted by qid.
        """

        return iter(sorted(self._dict.values()))

    __iter__ = vms
    values = vms
```

## qubes/app.py:836-875
```python

    def __getitem__(self, key):
        if isinstance(key, int):
            return self._dict[key]

        if isinstance(key, str):
            for vm in self:
                if vm.name == key:
                    return vm
            raise KeyError(key)

        if isinstance(key, qubes.vm.BaseVM):
            key = key.uuid

        if isinstance(key, uuid.UUID):
            for vm in self:
                assert isinstance(vm.uuid, uuid.UUID)
                if vm.uuid == key:
                    return vm
            raise KeyError(key)

        raise KeyError(key)

    def __delitem__(self, key):
        vm = self[key]
        if isinstance(vm, qubes.vm.qubesvm.QubesVM) and not vm.is_halted():
            raise qubes.exc.QubesVMNotHaltedError(vm)
        self.app.fire_event("domain-pre-delete", pre_event=True, vm=vm)
        if isinstance(vm, qubes.vm.qubesvm.QubesVM):
            vm.libvirt_undefine()
        del self._dict[vm.qid]
        self.app.fire_event("domain-delete", vm=vm)
        if getattr(vm, "dispid", None):
            self._recent_dispids[getattr(vm, "dispid")] = int(time.monotonic())

    def __contains__(self, key):
        return any((key in (vm, vm.qid, vm.name, vm.uuid)) for vm in self)

    def __len__(self):
        return len(self._dict)
```

## qubes/vm/__init__.py:313-320
```python
    def __hash__(self):
        return self.qid

    def __lt__(self, other):
        if not isinstance(other, qubes.vm.BaseVM):
            return NotImplemented
        return self.name < other.name
```

## qubes/vm/adminvm.py:146-157
```python
    def __str__(self):
        return self.name

    def __lt__(self, other: object):
        if not isinstance(other, BaseVM):
            return NotImplemented
        # order dom0 before anything
        if not isinstance(other, AdminVM):
            return True
        assert self is other, "multiple instances of AdminVM?"
        return False
```

## qubes/vm/qubesvm.py:1326-1330
```python
    def __lt__(self, other):
        if isinstance(other, qubes.vm.adminvm.AdminVM):
            return False
        return super().__lt__(other)
```

## qubes/api/admin.py:143-165
```python

    @qubes.api.method(
        "admin.vm.List",
        wants_payload=False,
        wants_arg=False,
        dest_adminvm=None,
        scope="global",
        read=True,
    )
    async def vm_list(self):
        """List all the domains"""
        if self.dest.name == "dom0":
            domains = self.fire_event_for_filter(self.app.domains)
        else:
            domains = self.fire_event_for_filter([self.dest])

        return "".join(
            "{} class={} state={} uuid={}\n".format(
                vm.name, vm.__class__.__name__, vm.get_power_state(), vm.uuid
            )
            for vm in sorted(domains)
        )
```

## qubes/api/__init__.py:130-134
```python
def apply_filters(iterable, filters):
    """Apply filters returned by admin-permission:... event"""
    for selector in filters:
        iterable = filter(selector, iterable)
    return iterable
```

## qubes/app.py:1530-1545
```python
    def __xml__(self):
        element = lxml.etree.Element("qubes")

        element.append(self.xml_labels())

        pools_xml = lxml.etree.Element("pools")
        for pool in self.pools.values():
            xml = pool.__xml__()
            if xml is not None:
                pools_xml.append(xml)

        element.append(pools_xml)

        element.append(self.xml_properties())

        domains = lxml.etree.Element("domains")
```

## qubes/tests/app.py:196-210
```python
    def test_004_names(self):
        self.vms.add(self.testvm1)
        self.vms.add(self.testvm2)

        self.assertCountEqual(self.vms.names(), ["testvm1", "testvm2"])

    def test_005_vms(self):
        self.vms.add(self.testvm1)
        self.vms.add(self.testvm2)

        self.assertCountEqual(self.vms.vms(), [self.testvm1, self.testvm2])
        self.assertCountEqual(self.vms.values(), [self.testvm1, self.testvm2])

    def test_006_items(self):
        self.vms.add(self.testvm1)
```

## qubes/tests/api_admin.py:185-200
```python
    def test_000_vm_list(self):
        value = self.call_mgmt_func(b"admin.vm.List", b"dom0")
        self.assertEqual(
            value,
            "dom0 class=AdminVM state=Running "
            "uuid=00000000-0000-0000-0000-000000000000\n"
            "test-template class=TemplateVM state=Halted "
            f"uuid={self.template.uuid}\n"
            f"test-vm1 class=AppVM state=Halted uuid={self.vm.uuid}\n",
        )

    def test_001_vm_list_single(self):
        value = self.call_mgmt_func(b"admin.vm.List", b"test-vm1")
        self.assertEqual(
            value, f"test-vm1 class=AppVM state=Halted uuid={self.vm.uuid}\n"
        )
```
