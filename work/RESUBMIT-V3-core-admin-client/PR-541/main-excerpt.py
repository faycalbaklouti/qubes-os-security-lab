# qubesadmin/app.py on main 5045a7b: VMCollection (lines 65-197)
class VMCollection:
    """A lazily-loaded, cached view of the VMs known to qubesd.

    Membership (``__contains__``, ``__iter__``, ``keys()``, ``values()``)
    reflects exclusively the VMs returned by the most recent
    ``admin.vm.List`` call.  That list is fetched on the first membership
    query and cached. Call ``refresh_cache(force=True)`` to reload.

    :py:meth:`get_blind` is **not** a membership operation.
    It returns (or creates) a :py:class:`~qubesadmin.vm.QubesVM` handle for
    the given name without querying the API and without registering the name
    in the membership view.  Its purpose is to provide a unique
    :py:class:`~qubesadmin.vm.QubesVM` object for the same name on repeated
    calls.
    Blind objects desynced with ``vm.List`` are pruned from the internal cache
    when the list is reloaded.

    ``del domains[name]`` removes the VM by calling ``admin.vm.Remove``.
    There is no ``__setitem__``; use
    :py:meth:`~qubesadmin.app.QubesBase.add_new_vm` to create VMs.
    """

    def __init__(self, app: "QubesBase"):
        self.app = app
        # object cache — may contain blind objects not confirmed by vm.List
        self._vms: dict[str, QubesVM] = {}
        # names returned by the last admin.vm.List call
        self._known_names: dict[str, None] = {}
        self._initialized: bool = False

    def clear_cache(self, invalidate_name: str | None=None) -> None:
        """Clear cached list of VMs
        If *invalidate_name* is given, remove that object from the collection.
        """
        self._initialized = False
        self._known_names = {}
        if invalidate_name:
            self._vms.pop(invalidate_name, None)

    def refresh_cache(self, force: bool = False) -> None:
        """Load the VM list if missing or if force is true."""
        if self._initialized and not force:
            return
        vm_list_data = self.app.qubesd_call("dom0", "admin.vm.List")
        # Handle renamed VMs
        vms_by_current_name = {vm.name: vm for vm in self._vms.values()}
        new_known_names: dict[str, None] = {}
        for vm_data in vm_list_data.splitlines():
            vm_name, props = vm_data.decode("ascii").split(" ", 1)
            props_dict = dict(vm_prop.split("=", 1)
                              for vm_prop in props.split(" "))
            klass = props_dict["class"]
            power_state = typing.cast(PowerState, props_dict.get("state"))
            new_known_names[vm_name] = None
            existing_vm = self._vms.get(vm_name) or\
                          vms_by_current_name.get(vm_name)
            # TODO: some generation ID (e.g. uuid), to detect VM re-creation
            if existing_vm is None or existing_vm.klass != klass:
                self._vms[vm_name] = QubesVM(
                    self.app, vm_name, klass=klass, power_state=power_state
                )
            elif existing_vm is not self._vms.get(vm_name):
                # renamed: existing_vm was found via vms_by_current_name
                self._vms[vm_name] = existing_vm
        # Drop objects for VMs that no longer exist
        self._vms = {name: vm for name, vm in self._vms.items()
                     if name in new_known_names}
        self._known_names = new_known_names
        self._initialized = True

    def __getitem__(self, item: str | QubesVM) -> QubesVM:
        if isinstance(item, QubesVM):
            item = item.name
        if not self.app.blind_mode and item not in self:
            raise KeyError(item)
        return self.get_blind(item)

    def get_blind(self, item: str) -> QubesVM:
        """
        Get a vm from the collection. If the vm is not in the collection
        already, a new basic entry will be created from the provided name.
        """
        if item not in self._vms:
            self._vms[item] = QubesVM(self.app, item)
        return self._vms[item]

    T = TypeVar("T")

    @typing.overload
    def get(self, item: str | QubesVM) -> QubesVM:
        ...
    @typing.overload
    def get(self, item: str | QubesVM, default: T) -> QubesVM | T:
        ...
    # Overloaded to handle default None return type
    def get(self, item: str | QubesVM, default: object=None)\
            -> object:
        """
        Get a VM object, or return *default* if it can't be found.
        """
        try:
            return self[item]
        except KeyError:
            return default

    def __contains__(self, item: QubesVM | str) -> bool:
        if isinstance(item, qubesadmin.vm.QubesVM):
            item = item.name
        self.refresh_cache()
        return item in self._known_names

    def __delitem__(self, key: str) -> None:
        self.app.qubesd_call(key, "admin.vm.Remove")
        self._known_names.pop(key, None)
        self._vms.pop(key, None)

    def __iter__(self) -> Generator[QubesVM, None, None]:
        self.refresh_cache()
        for vm in sorted(self._known_names):
            yield self.get_blind(vm)

    def keys(self) -> Iterable[str]:
        """Get list of VM names."""
        self.refresh_cache()
        return self._known_names.keys()

    def values(self) -> list[QubesVM]:
        """Get list of VM objects."""
        self.refresh_cache()
        return [self.get_blind(name) for name in self._known_names]


class QubesBase(qubesadmin.base.PropertyHolder):

# qubesadmin/app.py on main 5045a7b: QubesBase._update_power_state_cache() and _invalidate_cache_all() (lines 840-915)
    def _update_power_state_cache(self, subject: QubesVM,
                                  event: str, **kwargs) -> None:
        """Update cached VM power state.

        This method is designed to be hooked as an event handler for
        :py:data:`qubesadmin.events.POWER_EVENTS`.

        This is done in :py:class:`qubesadmin.events.EventsDispatcher` class
        directly, before calling other handlers.

        :param subject: a VM object
        :param event: name of the event
        :param kwargs: other arguments
        :return:
        """  # pylint: disable=unused-argument

        if not self.app.cache_enabled:
            return

        if event == "domain-pre-start":
            power_state = "Transient"
        elif event == "domain-start-failed":
            power_state = "Halted"
        elif event == "domain-start":
            power_state = "Running"

        elif event == "domain-paused":
            power_state = "Paused"
        elif event == "domain-unpaused":
            power_state = "Running"
        elif event == "domain-suspended":
            power_state = "Suspended"
        elif event == "domain-resumed":
            power_state = "Running"

        elif event == "domain-pre-shutdown":
            power_state = "Halting"
        elif event == "domain-shutdown-failed":
            power_state = "Running"
        elif event == "domain-shutdown":
            power_state = "Halted"

        else:
            # unknown power state change, drop cached power state
            power_state = None

        # pylint: disable=protected-access
        subject._power_state_cache = power_state

    def _invalidate_cache_all(self) -> None:
        """Invalidate all cached data


        This method is designed to be hooked as an event handler
        for 'connection-established' handler. This is done in
        :py:class:`qubesadmin.events.EventsDispatcher` class
        directly, before calling other handlers. It also runs when
        :py:attr:`cache_enabled` is switched off.

        There is no guarantee about events delivery before this point,
        so anything cached before needs to be discarded.

        :return: none
        """
        # pylint: disable=protected-access
        self.domains.clear_cache()
        for vm in self.domains._vms.values():
            assert isinstance(vm, qubesadmin.vm.QubesVM)
            vm._power_state_cache = None
            vm._properties_cache = {}
            vm.features.clear_cache()
            vm.tags.clear_cache()
            vm.devices.clear_cache()
        self._properties_cache = {}
        self._deviceclass_properties_cache = None


# qubesadmin/vm/__init__.py on main 5045a7b: QubesVM.__init__() and get_power_state() (lines 69-80, 200-240)

    def __init__(self, app, name, klass=None, power_state=None):
        super().__init__(app, "admin.vm.property.", name)
        self._volumes = None
        self._klass = klass
        # the cache is maintained by EventsDispatcher(),
        # through helper functions in QubesBase()
        self._power_state_cache = power_state
        self.log = logging.getLogger(name)
        self.tags = qubesadmin.tags.Tags(self)
        self.features = qubesadmin.features.Features(self)
        self.devices = qubesadmin.devices.DeviceManager(self)
    def get_power_state(self):
        """Return power state description string.

        Return value may be one of those:

        =============== ========================================================
        return value    meaning
        =============== ========================================================
        ``'Halted'``    Machine is not active.
        ``'Transient'`` Machine is in progress of starting. This state will be
                        deprecated in favor of ``'Starting'``.
        ``'Running'``   Machine is ready and running.
        ``'Paused'``    Machine is paused.
        ``'Suspended'`` Machine is S3-suspended.
        ``'Halting'``   Machine is in process of shutting down (OS shutdown).
        ``'Crashed'``   Machine crashed and is unusable.
        ``'NA'``        Machine is in unknown state.
        =============== ========================================================

        .. seealso::

            http://wiki.libvirt.org/page/VM_lifecycle
                Description of VM life cycle from the point of view of libvirt.

            https://libvirt.org/html/libvirt-libvirt-domain.html#virDomainState
                Libvirt's enum describing precise state of a domain.

        """

        if self._power_state_cache is not None and self.app.cache_enabled:
            return self._power_state_cache
        try:
            power_state = self._get_current_state()["power_state"]
            if self.app.cache_enabled:
                self._power_state_cache = power_state
            return power_state
        except (
            qubesadmin.exc.QubesDaemonNoResponseError,
            qubesadmin.exc.QubesVMNotFoundError,
        ):
            return "NA"

# qubesadmin/events/__init__.py on main 5045a7b: EventsDispatcher.handle() (lines 259-289)
    def handle(self, subject_name: str | None, event: str, **kwargs) -> None:
        """Call handlers for given event"""
        # pylint: disable=protected-access
        if subject_name:
            if event in ['property-set:name']:
                self.app.domains.clear_cache()
            try:
                subject = self.app.domains.get_blind(subject_name)
            except KeyError:
                return
        else:
            # handle cache refreshing on best-effort basis
            if event in ['domain-add', 'domain-delete']:
                vm = kwargs['vm']
                self.app.domains.clear_cache(invalidate_name=str(vm))
            subject = None
        # invalidate cache if needed; call it before other handlers
        # as those may want to use cached value
        self._update_feature_tag_cache(subject, event, **kwargs)
        if event.startswith('property-set:') or \
                event.startswith('property-reset:'):
            self.app._invalidate_cache(subject, event, **kwargs)
        elif event in POWER_EVENTS:
            assert subject is not None
            self.app._update_power_state_cache(subject, event, **kwargs)
            subject.devices.clear_cache()
        elif event == 'connection-established':
            # on (re)connection, clear cache completely - we don't have
            # guarantee about not missing any events before this point
            self.app._invalidate_cache_all()
        elif event.split(":")[0] in (
