Ben's 17 Dec comments on [the fork PR](https://github.com/ben-grande/qubes-core-admin/pull/1#issuecomment-7802448975) and on [#855](https://github.com/QubesOS/qubes-core-admin/pull/855#issuecomment-7802603899).

> don't include my commits that you revert.

This PR has your "Cache libvirt device nodes" and "Cache PCI devices", rebased onto main. It leaves out "EXPERIMENTAL Filter block devices to avoid XMLDesc" and "Cache block devices". The rebase was needed because main changed pci.py and the EXPERIMENTAL commit separated your PCI commits. I resolved one conflict in "Cache PCI devices", around main's `listDevices("pci")` loop and its `UnknownDevice` branch. Otherwise your diffs are unchanged. The rebased commits are unsigned. I don't sign others' commits. At "Cache PCI devices", four existing PCI unit tests fail until our next commit, which clears the caches on qubes-close and drops the PVH check.

Do you want to re-sign your two commits as they are, or fold our PCI fix into "Cache PCI devices" when you re-sign it? Until then, maintainers can edit this draft PR.

> Listing dom0's PCI attachments raises `AttributeError` because the PVH check reads `virt_mode`, which dom0 lacks.

> Add that property to AdminVM.

The first commit adds it, read-only, with the value "pv" (`xl list -l 0` shows `"type": "pv"` on R4.4). Our PCI commit drops the PVH check. `virt_mode` is the configured mode, not the running mode, and its default is "hvm" only while a PCI device is assigned. Before detaching, qubesd requires unassignment ("You need to unassign device first"). After that, the default reads "pvh" while the device is still attached. On R4.4 with only your commits, `qvm-pci ls` of the qube is then empty, and `qvm-pci detach` fails with "pci device 00_08.0 not attached". On main and with this PR, the device stays listed and the detach is accepted. With the cache, the check only saved one XML read per qube start. This PR no longer reads dom0's `virt_mode`, but keeps it at your request.

> Xen lacks reliable cache invalidation: the libxl driver in libvirt emits neither device-added nor device-removed events.

> Ok, then we can only rely on the handling of the PCI extension to invalidate the cache. [...] The libvirt/xen event was just to handle actions outside of qubesd, but we will have to consider that unsupported.

Your PCI caches are back. A running qube's cached attached list is dropped on device-attach:pci, device-detach:pci and domain-shutdown, and the next listing reads it from libvirt. That also covers Marek's case on [#819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500), where an assignment changed while the qube was halted. After qubesd restarts, the first listing fills the empty caches. On R4.4, the first two `qvm-pci ls` results after restart matched the last one before it. Only complete lists are cached. dom0's device list stays for the life of qubesd, since PCI hotplug is unsupported. Changes made with virsh or xl don't invalidate the cache.

@marmarek, Ben is fine with treating changes made outside qubesd as unsupported here, as in the other device extensions. Are you?

> Dropping the block attachment caches and the `blockStats` probe restores the original handlers and `find_unused_frontend`. It also drops the PCI lifetime caches, their attach/detach handlers and the PVH check.

> About the `virt_mode` check, see above.

 The block caches and the probe stay out. Each block listing shares one `get_device_attachments()` map across devices and discards it afterward. Caching between listings would save only that pass: about 4 ms (9 domain XML reads) out of 59 ms for the `admin.vm.device.block.Available` call of sys-usb with this PR.

Do you want the block extension to cache attachments between listings too?

> include the time difference of `qvm-pci ls` and the same for block devices [...] Include the benchmark in a table in the PR description.

The PR description has the table under Testing and verification. I used 50 block devices on 50 separate USB devices in sys-usb and 23 PCI devices. `qvm-block ls` went from 1326 ms to 383 ms, and `qvm-pci ls` went from 946 ms to 734 ms. These are medians of 40 runs per arm on nested R4.4. Hardware timings may differ. The commit messages no longer carry numbers or R4.3 runs. Method and all samples: PROOF_URL

> study why does a qubesd restart takes so long, benchmark and open a PR that can help speed up qubesd startup. [...] please check if VM classes `__lt__` is slow

As requested, that's separate from this PR.

Written with AI assistance (code by Claude Opus 5.5 and Claude Fable 5.1, reviewed by GPT 6.3 Astra; this reply drafted by Claude Opus 5.5 and cut by GPT 6.3 Astra).
