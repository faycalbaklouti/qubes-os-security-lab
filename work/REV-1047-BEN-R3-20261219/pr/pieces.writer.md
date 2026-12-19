PIECE A

The PCI caching is one commit, "ext/pci: cache PCI devices and their attachments", based on Ben's "Cache libvirt device nodes" and "Cache PCI devices" from #855, with Ben as co-author. qubesd caches dom0's PCI device list and each device's node XML string for its lifetime, plus each running qube's attached PCI devices. This assumes PCI hotplug is unsupported.

- device-attach, device-detach and domain-shutdown drop the qube's attachment cache. The next listing reads any assignments changed while the qube was halted from libvirt ([Marek's review on #819](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500)).
- qubesd caches only complete lists and clears both caches on qubes-close.
- No PVH skip: `virt_mode` reports the configured mode, not the running mode.
- Block devices share one `get_device_attachments()` pass per listing. Ben asked to omit his two block commits.
- AdminVM gets a read-only `virt_mode`, as Ben asked. It returns the mode dom0's kernel reports in `/sys/hypervisor/guest_type` ("pv" or "pvh"). Like `start_time`, it caches the first successful read so qubesd reads the file once per process. A failed read returns an empty string and the next read retries.

Domain XML is not cached.

As in other device extensions, changes outside qubesd (virsh, xl) don't invalidate the PCI caches. Ben accepts this.

PIECE B

The numbers above are later listings: that benchmark ran one untimed listing and three warm-ups after each restart before the timed runs. The table below comes from a new run on 19 Dec on the same setup with more qubes and a busier host, so compare within one table, not across them.

TABLE1

"Creating cache" is the first listing after a qubesd restart, 5 s after the Admin API answered, 20 restarts per build and qube count. "With cache" is 20 later listings after each of two restarts, 40 in all. Medians, min-max in brackets. Each block listing builds its own attachment map, and main has no PCI cache, so in those cases the two columns just compare the first listing with later ones.

On this branch, creating the PCI cache costs 60-130 ms on the first listing; on main, first and later listings take the same time. `qvm-block ls` on main grows from 1.96 s with 8 running qubes to 7.6 s with 30; on this branch from 0.37 s to 0.89 s. `qvm-pci ls` grows less: main 1.0 to 1.4 s, this branch 0.77 to 0.88 s with cache.

The extra running qubes are standalone HVM qubes without an OS (128 MiB, no net qube) that wait at the firmware screen. 38 qubes are defined at every count. Counts include dom0 and not the device-model stubdomains. Host KSM off, as before. All 16 runs per build gave the same `qvm-block ls` and `qvm-pci ls` output on both builds.

qubesd restart until the Admin API answers, 42 restarts per build and qube count:

TABLE2

With 30 running qubes, I ran `qvm-block attach` and `qvm-block detach` of a USB storage device of sys-usb to a qube, 6 cycles per build (3 per start, two starts per build). Attach: main 2558 ms (2398-2832), this branch 745 ms (606-934). Detach: main 4200 ms (3148-5326), this branch 2647 ms (1701-3540). I compared the longest concurrent `qvm-ls` call during attach and detach with idle calls on the same build: idle at most 165 ms on both; during attach and detach at most 3335 ms on main and 3209 ms on this branch. So this check doesn't show a shorter stall for other clients. I didn't test `qvm-usb attach` or GUI responsiveness: the USB proxy listed no devices in this boot. Longer attach series crashed the qube's kernel (a `xen-blkfront` BUG) on main, so each build got only short series.

PIECE C

Builds on QubesOS/qubes-core-admin#855.
Fixes QubesOS/qubes-issues#10569
Fixes QubesOS/qubes-issues#9902

Written with AI assistance: Ben Grande wrote the first version of the PCI caching in #855; Claude Opus 5.5 rebased and extended it and squashed it into one commit with him as co-author; Claude Fable 5.1 wrote the block commit and its tests (16 Dec); Claude Opus 5.5 wrote the other commits and the commit messages of this revision, and ran the tests and benchmarks; WRITER_MODEL drafted the changed parts of this text and Claude Opus 5.5 wrote the rest; GPT 6.3 Astra reviewed the plan, the patches and the commit series' shape, and edited this text; nothing was checked by hand.
