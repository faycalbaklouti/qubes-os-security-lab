# Context for the plan: code on main fb2b66d8 and measurements

## qubes/app.py VMCollection (main)
```python
    def vms(self):
        """Iterate over all machines

        vms are sorted by qid.
        """

        return iter(sorted(self._dict.values()))

    __iter__ = vms
    values = vms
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

## __lt__ (main)
```python
    def __lt__(self, other):
        if not isinstance(other, qubes.vm.BaseVM):
            return NotImplemented
        return self.name < other.name

    def __lt__(self, other):
        if isinstance(other, qubes.vm.adminvm.AdminVM):
            return False
        return super().__lt__(other)

    def __lt__(self, other: object):
        if not isinstance(other, BaseVM):
            return NotImplemented
        # order dom0 before anything
        if not isinstance(other, AdminVM):
            return True
        assert self is other, "multiple instances of AdminVM?"
        return False
```

## default_guivm / default_audiovm defaults (qubes/app.py)
```python

    default_guivm = qubes.VMProperty(
        "default_guivm",
        load_stage=3,
        default=lambda app: app.domains["dom0"],
        allow_none=True,
        doc="Default GuiVM for VMs.",
    )

    default_audiovm = qubes.VMProperty(
        "default_audiovm",
        load_stage=3,
        default=lambda app: app.domains["dom0"],
        allow_none=True,
        doc="Default AudioVM for VMs.",
    )
```

## Test helpers that patch entry points (qubes/tests/__init__.py, qubes/tests/init.py)
```python
    def _iter_entry_points(self, group, *args, **kwargs):
        if group == self.group:
            group = self.tempgroup
        return self._orig_iter_entry_points(group=group, *args, **kwargs)

    def __enter__(self):
        self._orig_iter_entry_points = importlib.metadata.entry_points
        importlib.metadata.entry_points = self._iter_entry_points
        return self

    def __exit__(self, exc_type, exc_value, tb):
        importlib.metadata.entry_points = self._orig_iter_entry_points
        self._orig_iter_entry_points = None
        with unittest.mock.patch(
            "importlib.metadata.entry_points", return_value=epoints
        ):
            with self.assertRaises(TypeError) as ctx:
                qubes.utils.get_entry_point_one("qubes.vm", "Dup")
        self.assertIn("first.module:Dup", str(ctx.exception))
        self.assertIn("second.module:Dup", str(ctx.exception))

    def test_001_missing_entry_point(self):
        with unittest.mock.patch(
            "importlib.metadata.entry_points", return_value=()
        ):
            with self.assertRaises(KeyError):
                qubes.utils.get_entry_point_one("qubes.vm", "Missing")
```

## Tests writing app.domains._dict directly
qubes/tests/api_admin.py:5714:        self.app.domains._dict[self.vm.qid] = vm_mock
qubes/tests/api_admin.py:5758:        self.app.domains._dict[self.vm.qid] = vm_mock
qubes/tests/api_admin.py:5801:        self.app.domains._dict[self.vm.qid] = vm_mock
qubes/tests/api_admin.py:5835:        self.app.domains._dict[self.vm.qid] = vm_mock
qubes/tests/api_admin.py:5884:        self.app.domains._dict[self.vm.qid] = vm_mock
qubes/tests/api_admin.py:5968:        self.app.domains._dict[self.vm.qid] = vm_mock
qubes/tests/vm/mix/net.py:66:            self.app.domains._dict[domain.qid] = domain
## Measurements (R4.4 nested lab, 8 vCPU, KSM off; qubes-core-dom0-4.4.1-1.99 installed; restart = systemctl restart qubesd until qvm-ls --raw-list answers, 3 warm-ups + 20 runs)
| Scene | restart total median (min-max) ms | stop | start (exec to READY) | answer |
|---|---|---|---|---|
| 16 qubes | 701.0 (661.3-778.4) | 91.5 | 469.9 | 132.5 |
| 116 qubes, 100 never started | 4105.4 (3966.5-4957.7) | 126.0 | 3809.1 | 162.4 |
| 116 qubes, all defined in libvirt | 1251.3 (1189.4-1287.5) | 114.5 | 986.2 | 136.0 |

In-process qubes.Qubes() load on a copy of qubes.xml (10 runs): 16 qubes 72.8 ms; 116 never started 3063.7 ms; 116 defined 516.7 ms.
Calls during one load (116 qubes): VMCollection.vms 1489, __getitem__ 2778, __contains__ 234, QubesVM.__lt__ 157665, BaseVM.__lt__ 156180.
Callers of sorting __getitem__ (116 defined): default_guivm lambda 461, default_audiovm lambda 230, VMProperty.__set__ 121, get_vms_connected_to 106.
Callers of vms(): __getitem__ 924, __contains__ 234, net.py connected_vms 211, block get_device_attachments 116, others 9.

Prototype (methods swapped in-process, 116 defined, 10 loads each): stock 503.6 ms (492.5-531.9), lookups without sort 444.0 (432.6-467.5), sort key only 485.2 (467.5-501.3), both 437.9 (427.1-460.6); second stock run 512.5. list(app.domains) 54.5 us stock, 31-32 us with a key; app.domains[name] 70.2 us stock, 16.7 us without sort. Iteration order identical in every variant.
entry_points(group=...) costs 5.9 ms per call in dom0 (135 distributions); qubesd start makes 20 calls (10 in the QubesAdminAPI class body at import, 8 get_entry_point_one misses, 2 for extensions).
