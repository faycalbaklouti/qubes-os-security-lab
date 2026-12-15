# Context for the critics (verbatim excerpts, fetched 14 Dec 2026)

## QubesOS/qubes-core-admin#1013 (open, head b4f3f4ce, base release4.3 16d5a733), body

A disposable template with the feature "sriov-pool" set to a <vendor>:<device> selector, for example 8086:7d55, gets one free SR-IOV virtual function of that type assigned as "required" when the disposable is created. A VF is free when no qube has it assigned or attached. If no VF is free, creation fails and the disposable is removed.

- qubes/vm/dispvm.py: gen_disposable() fires the event "domain-dispvm-created" after create_on_disk() and before app.save(). If a handler raises, the disposable is cleaned up and the exception is re-raised.
- qubes/ext/sriov.py: the extension. Finds VFs in sysfs (physfn link), checks their holders, assigns the first free one.
- qubes/devices.py is not changed; test_038 checks that assign() records the assignment before its first suspension, which the extension relies on to avoid two disposables taking the same VF.

Packaging: entry point in setup.py, file in core-dom0.spec.in, documented in doc/qubes-ext.rst.

Not included: template checks (maxmem, memory, virt_mode), preload handling, and any warning for VFs held by qubes that did not stop cleanly.

Tested on Qubes OS 4.3.53 (core-admin 4.3.53) on a system with an Intel Meteor Lake-P iGPU (8086:7d55): disposables get a free VF, a failure with no free VF leaves no disposable behind, and a VF is reused after its disposable stops. Unit tests pass.

AI-assisted: drafted with an AI coding assistant, reviewed and tested by the author.

Related: QubesOS/qubes-issues#11293

## Thread so far (summary): marmarek asked (11 Dec) whether it should also work for non-disposables; ben-grande (11 Dec) asked for the first implementation to consider non-disposables and, inline on dispvm.py, to use the existing domain-create-on-disk event instead of a new one. Zrubi's latest comment (12 Dec 10:23 UTC), first point, verbatim:

Thanks for the reviews. Answers to the three points:

**1. `domain-create-on-disk` instead of a new event (@ben-grande)**

I looked into it and I think you're right, this approach fits here and is better than adding an event:
- no change in core at all: `qubes/vm/dispvm.py` and `gen_disposable()` stay untouched, so the PR becomes an extension only;
- the handler can be registered for `DispVM` only, so it does not run for other qubes;
- it reuses an event that already exists, instead of adding a new one to maintain;
- fewer tests, because the core event tests go away.

One point needs care: `create_on_disk()` fires this event at its very end, and `gen_disposable()` has no cleanup around it. So if there is no free VF, the handler has to remove the disposable itself before re-raising, otherwise a half-created disposable stays behind. By reading the code that should work with `cleanup(force=True)` on 4.3, but I have not tried it yet. I will switch the PR to this approach and test it on hardware and update the PR once that is confirmed.



## qubes/ext/sriov.py at the PR head (handler)

```
  169  class SRIOVPoolExtension(qubes.ext.Extension):
  170      """Assign a free SR-IOV virtual function to new disposables."""
  171  
  172      @qubes.ext.handler("domain-dispvm-created")
  173      async def on_domain_dispvm_created(self, vm, event, **kwargs):
  174          """Assign a virtual function to a new disposable, if its template has
  175          the ``sriov-pool`` feature.
  176  
  177          :raises qubes.exc.QubesException: when there is no free virtual
  178              function, or the feature value is invalid
  179          """
  180          # pylint: disable=unused-argument
  181          selector = vm.template.features.get(FEATURE, None)
  182          if not selector:
  183              return
  184          vendor, device = parse_selector(selector)
  185  
  186          # There must be no await between choosing the device and assign()
  187          # adding the assignment. Then disposables which are created at the
  188          # same time cannot get the same device.
  189          dev = pick_free_virtual_function(vm, vendor, device)
  190          if dev is None:
  191              raise qubes.exc.QubesException(
  192                  "No free SR-IOV virtual function {}:{} for a disposable "
  193                  "based on {}".format(vendor, device, vm.template.name)
  194              )
  195          vm.log.info("Assigning SR-IOV virtual function %s", dev.port_id)
  196          await vm.devices["pci"].assign(
  197              qubes.device_protocol.DeviceAssignment(dev, mode="required")
  198          )
```

## qubes-rpc-policy/85-admin-backup-restore.policy (release4.3 d092db8b = PR base content)

```
    1  ## File format:
    2  ## service-name|*       +argument|* source                   destination                     action  [options]
    3  
    4  ## Allow selected DisposableVM perform "paranoid backup restore"
    5  admin.vm.Create.AppVM                      *   @tag:backup-restore-mgmt dom0                 allow target=dom0
    6  admin.vm.Create.StandaloneVM               *   @tag:backup-restore-mgmt dom0                 allow target=dom0
    7  admin.vm.Create.TemplateVM                 *   @tag:backup-restore-mgmt dom0                 allow target=dom0
    8  admin.vm.List                              *   @tag:backup-restore-mgmt dom0                 allow target=dom0
    9  ## Allow checking some basic info about all the VMs, to propose conflicts resolution
   10  admin.vm.List                              *   @tag:backup-restore-mgmt @anyvm               allow target=dom0
   11  admin.vm.property.Get  +provides_network       @tag:backup-restore-mgmt @anyvm               allow target=dom0
   12  admin.vm.property.Get  +template_for_dispvms   @tag:backup-restore-mgmt @anyvm               allow target=dom0
   13  
   14  ## Allow it to configure just created qubes
   15  admin.vm.feature.Set            *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   16  admin.vm.firewall.Set           *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   17  admin.vm.property.Set           *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   18  admin.vm.tag.Set                *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   19  admin.vm.volume.Import          *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   20  admin.vm.volume.ImportWithSize  *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   21  admin.vm.volume.Info            *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   22  admin.vm.volume.List            *   @tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   23  admin.vm.volume.Set.revisions_to_keep   *	@tag:backup-restore-mgmt @tag:backup-restore-in-progress allow target=dom0
   24  
   25  ## And finally, allow it to retrieve the actual backup
   26  qubes.RestoreById               *   @tag:backup-restore-mgmt @tag:backup-restore-storage     allow
   27  
```

## qubes/ext/admin.py (release4.3 HEAD d092db8b, after the PR base; on the PR base 16d5a733 the tag check is arg.startswith("created-by-")): PROHIBITED_FEATURES and the dom0-only tag check

```
   30  PROHIBITED_FEATURES = [
   31      "deferred-netvm-original",
   32      "preload-dispvm",
   33      "preload-dispvm-completed",
   34      "preload-dispvm-in-progress",
   35  ]
...
   62      @qubes.ext.handler(
   63          "admin-permission:admin.vm.feature.Set",
   64          "admin-permission:admin.vm.feature.Remove",
   65      )
   66      def on_feature_set_or_remove(self, vm, event, arg, **kwargs):
   67          """Forbid changing specific features"""
   68          # pylint: disable=unused-argument
   69          if arg in PROHIBITED_FEATURES:
   70              raise qubes.exc.PermissionDenied(
   71                  "changing this feature is prohibited by {}.{}".format(
   72                      __name__, type(self).__name__
   73                  )
   74              )
   75  
   76      @qubes.ext.handler(
   77          "admin-permission:admin.vm.tag.Set",
   78          "admin-permission:admin.vm.tag.Remove",
   79      )
   80      def on_tag_set_or_remove(self, vm, event, arg, **kwargs):
   81          """Forbid changing specific tags"""
   82          # pylint: disable=unused-argument
   83          if arg.startswith(PROTECTED_TAG_PREFIXES) and not isinstance(
   84              vm, qubes.vm.adminvm.AdminVM
   85          ):
   86              raise qubes.exc.PermissionDenied(
   87                  "changing this tag is prohibited by {}.{}".format(
   88                      __name__, type(self).__name__
   89                  )
   90              )
```

## qubes/api/__init__.py (PR head): permission events fire on the caller

```
  228      def fire_event_for_permission(self, **kwargs):
  229          """Fire an event on the source qube to check for permission"""
  230          return self.src.fire_event(
  231              "admin-permission:" + self.method,
  232              pre_event=True,
  233              dest=self.dest,
  234              arg=self.arg,
  235              **kwargs,
  236          )
```

## qubes-core-admin-client main 38dc70db: doc/manpages/qvm-backup-restore.rst

```
  135  .. option:: --paranoid-mode, --plan-b
  136  
  137    Isolate restore process in a DisposableVM, defend against potentially
  138    compromised backup. In this mode some parts of the backup are skipped,
  139    specifically:
  140  
  141      - dom0 home directory (desktop environment settings)
  142      - PCI devices assignments
  143  
  144    This operation requires `qubes-core-admin-client` package in the DisposableVM
```

## qubes-core-admin-client main: qubesadmin/backup/restore.py (runs inside the restore disposable in paranoid mode)

```
 2179              for feature, value in vm.features.items():
 2180                  try:
 2181                      new_vm.features[feature] = value
 2182                  except Exception as err:  # pylint: disable=broad-except
 2183                      self.log.error('Error setting %s.features[%s] to %s: %s',
 2184                          vm.name, feature, value, err)
 2185  
 2186              for tag in vm.tags:
 2187                  if tag.startswith("created-by-"):
 2188                      continue
 2189                  if tag.startswith("guivm-"):
 2190                      continue
 2191                  if tag.startswith("audiovm-"):
 2192                      continue
 2193                  if tag.startswith("relayvm-"):
 2194                      continue
 2195                  try:
 2196                      new_vm.tags.add(tag)
 2197                  except Exception as err:  # pylint: disable=broad-except
 2198                      if tag not in new_vm.tags:
 2199                          self.log.error('Error adding tag %s to %s: %s',
 2200                              tag, vm.name, err)
 2201  
 2202              for bus in vm.devices:
 2203                  for backend_domain, port_id in vm.devices[bus]:
 2204                      options = vm.devices[bus][(backend_domain, port_id)]
 2205                      if 'required' in options:
 2206                          required = options['required']
 2207                          del options['required']
 2208                      else:
 2209                          required = False
 2210                      assignment = DeviceAssignment.new(
 2211                          backend_domain=self.app.domains[backend_domain],
 2212                          port_id=port_id,
 2213                          devclass=bus,
 2214                          device_id=None,
 2215                          options=options,
 2216                          mode='required' if required else 'auto-attach',
 2217                      )
 2218                      try:
 2219                          if not self.options.verify_only:
 2220                              new_vm.devices[bus].assign(assignment)
 2221                      except Exception as err:  # pylint: disable=broad-except
 2222                          self.log.error('Error assigning device %s:%s to %s: %s',
 2223                              bus, port_id, vm.name, err)
 2224  
```

## Evidence from the earlier verification (to be re-run in this lane)

Live, nested Qubes OS 4.3.2 dom0 (qubes-core-dom0 4.3.53, qubes-core-qrexec-dom0 4.3.15, policy sha256 6b899b5f...), calls made from a throwaway qube tagged backup-restore-mgmt to one tagged backup-restore-in-progress, qrexec decisions from the journal:
    qrexec: admin.vm.feature.Set+sriov-pool: test-mgmt -> test-restored: allowed to dom0
    qrexec: admin.vm.property.Set+template_for_dispvms: test-mgmt -> test-restored: allowed to dom0
    qrexec: admin.vm.device.pci.Assign+dom0+00_02.0: test-mgmt -> test-restored: denied: no matching rule found
    qrexec: admin.vm.device.pci.Attach+dom0+00_02.0: test-mgmt -> test-restored: denied: no matching rule found
    (control, tag removed) qrexec: admin.vm.feature.Set+sriov-pool: test-mgmt -> test-restored: denied: no matching rule found
Harness, real qubesd handlers (QubesAdminAPI.vm_feature_set / vm_property_set with the restore qube as caller, then DispVM.from_appvm()), one fake VF 0000:00:03.1 8086:10ca in a fake sysfs:
    PR head b4f3f4ce:      feature.Set allowed;  disposable PCI assignments: ['dom0:00_03.1 mode=required']
    PR base 16d5a733:      feature.Set allowed;  disposable PCI assignments: none
    PR + dom0-only check:  feature.Set PermissionDenied (only dom0 may change the sriov-pool feature); assignments: none
    dom0 could set the feature on all three trees.
