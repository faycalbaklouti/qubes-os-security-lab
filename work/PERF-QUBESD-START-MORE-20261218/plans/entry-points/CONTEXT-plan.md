# Context: current QubesOS/qubes-core-admin main fb2b66d8 excerpts for entry-points

## qubes/utils.py:160-177
```python


@functools.cache
def get_entry_point_one(group, name):
    epoints = tuple(importlib.metadata.entry_points(group=group, name=name))
    if not epoints:
        raise KeyError(name)
    if len(epoints) > 1:
        raise TypeError(
            "more than 1 implementation of {!r} found: {}".format(
                name,
                ", ".join(ep.value for ep in epoints),
            )
        )
    return epoints[0].load()


def random_string(length=5):
```

## qubes/ext/__init__.py:65-72
```python


def get_extensions():
    return set(
        ext.load()()
        for ext in importlib.metadata.entry_points(group="qubes.ext")
    )
```

## qubes/ext/admin.py:236-244
```python
    @qubes.ext.handler(
        *(
            f"admin-permission:admin.vm.device.{ep.name}.Attach"
            for ep in importlib.metadata.entry_points(group="qubes.devices")
        )
    )
    def on_device_attach(self, vm, event, dest, arg, device, mode, **kwargs):
        # pylint: disable=unused-argument,too-many-positional-arguments
        # ignore auto-attachment
```

## qubes/api/admin.py:128-141
```python
    @qubes.api.method(
        "admin.vmclass.List",
        wants_payload=False,
        wants_arg=False,
        dest_adminvm=True,
        scope="global",
        read=True,
    )
    async def vmclass_list(self):
        """List all VM classes"""
        entrypoints = self.fire_event_for_filter(
            importlib.metadata.entry_points(group=qubes.vm.VM_ENTRY_POINT)
        )
```

## qubes/api/admin.py:1562-1595
```python

    @qubes.api.method(
        "admin.vm.Create.{endpoint}",
        endpoints=(
            ep.name
            for ep in importlib.metadata.entry_points(
                group=qubes.vm.VM_ENTRY_POINT
            )
        ),
        wants_arg=None,
        wants_payload=None,
        dest_adminvm=True,
        scope="global",
        write=True,
    )
    def vm_create(self, endpoint, untrusted_payload=None):
        return self._vm_create(
            endpoint, allow_pool=False, untrusted_payload=untrusted_payload
        )

    @qubes.api.method(
        "admin.vm.CreateInPool.{endpoint}",
        endpoints=(
            ep.name
            for ep in importlib.metadata.entry_points(
                group=qubes.vm.VM_ENTRY_POINT
            )
        ),
        wants_arg=None,
        wants_payload=None,
        dest_adminvm=True,
        scope="global",
        write=True,
    )
```

## qubes/api/admin.py:1878-1890
```python
        return "".join(lines)

    @qubes.api.method(
        "admin.vm.device.{endpoint}.Available",
        endpoints=(
            ep.name
            for ep in importlib.metadata.entry_points(group="qubes.devices")
        ),
        wants_arg=None,
        wants_payload=False,
        dest_adminvm=None,
        scope="local",
        read=True,
```

## qubes/api/admin.py:1840-1852
```python
        The ``key=value`` format allows further properties to be added.
        """
        self.enforce_arg(
            wants=["", "details"],
            short_reason="'', 'details'",
        )
        details: bool = self.arg == "details"

        entrypoints = self.fire_event_for_filter(
            importlib.metadata.entry_points(group="qubes.devices")
        )

        if not details:
```

## qubes/storage/__init__.py:1133-1152
```python
def pool_drivers():
    """Return a list of EntryPoints names"""
    return [
        ep.name
        for ep in importlib.metadata.entry_points(group=STORAGE_ENTRY_POINT)
    ]


def driver_parameters(name):
    """Get __init__ parameters from a driver with out `self` & `name`."""
    init_function = qubes.utils.get_entry_point_one(
        qubes.storage.STORAGE_ENTRY_POINT, name
    ).__init__
    signature = inspect.signature(init_function)
    params = signature.parameters
    ignored_params = ["self", "name", "kwargs"]
    return {
        p.name: p.default is inspect.Parameter.empty
        for p in params.values()
        if p.name not in ignored_params
```

## qubes/app.py:1742-1760
```python
    def get_vm_class(clsname):
        """Find the class for a domain.

        Classes are registered as setuptools' entry points in ``qubes.vm``
        group. Any package may supply their own classes.

        :param str clsname: name of the class
        :return type: class
        """

        try:
            return qubes.utils.get_entry_point_one(
                qubes.vm.VM_ENTRY_POINT, clsname
            )
        except KeyError:
            raise qubes.exc.QubesException(
                "no such VM class: {!r}".format(clsname)
            )
        # don't catch TypeError
```

## qubes/tests/__init__.py:392-424
```python
class substitute_entry_points(object):
    """Monkey-patch importlib.metadata to substitute one group in entry_points

    This is for testing plugins, like device classes.

    :param str group: The group that is to be overloaded.
    :param str tempgroup: The substitute group.

    Inside this context, if one iterates over entry points in overloaded group,
    the iteration actually happens over the other group.

    This context manager is stackable. To substitute more than one entry point
    group, just nest two contexts.
    """  # pylint: disable=invalid-name

    def __init__(self, group, tempgroup):
        self.group = group
        self.tempgroup = tempgroup
        self._orig_iter_entry_points = None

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
```

## qubes/tests/init.py:680-705
```python
class TC_41_Utils_EntryPoint(qubes.tests.QubesTestCase):
    def test_000_duplicate_entry_points(self):
        epoints = (
            importlib.metadata.EntryPoint(
                name="Dup", value="first.module:Dup", group="qubes.vm"
            ),
            importlib.metadata.EntryPoint(
                name="Dup", value="second.module:Dup", group="qubes.vm"
            ),
        )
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
