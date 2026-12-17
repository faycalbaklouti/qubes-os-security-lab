# Facts for the PR body: QubesOS/qubes-core-admin, branch of faycalbaklouti, base main (fb2b66d8)

## Reader and placement
- Readers: Ben Grande (author of #855, who asked for this PR on 17 Dec) and Marek, the package maintainers. No Qubes
  basics. Visible text: what is slow, what the commits do and why, and the two facts that change the merge decision
  (his commits need his signature; outside changes don't invalidate the cache). Everything about testing goes in the
  bold Testing and verification spoiler, the decisive lines in plain folds below it, then the trailer lines.
- Title: in the repository's style, with the [perf:low] tag (the priority judge may change it). Proposal: "Speed up
  PCI and block device listings [perf:low]".

## What is slow on main (V)
- A block listing (admin.vm.device.block.Available, which qvm-block ls calls for every qube) looks up the frontend of
  every listed device separately: BlockDevice.attachment reads the libvirt XML of the running qubes one after another
  until it finds the device. With 50 block devices in sys-usb and 8 running qubes that is 447 XMLDesc calls per listing
  of sys-usb.
- A PCI listing reads each PCI device's node XML twice per listing (two node lookups and two XMLDesc per device: 93
  libvirt calls for 23 devices), and each running qube's domain XML for its attached PCI devices on every Attached call.

## What the commits do (V, short; the diff and messages carry the detail)
- Ben's "Cache libvirt device nodes" and "Cache PCI devices" (from #855, rebased onto main) keep dom0's PCI device list
  with its node data for the life of qubesd and each running qube's attached PCI devices.
- Our commits on top: a qube's attached list is dropped on device-attach, device-detach and domain-shutdown, and the
  next listing reads libvirt again (also covers an assignment changed while the qube was halted, Marek's review on
  #819); only complete lists are cached; both caches are cleared on qubes-close; the PVH check is dropped (configured
  mode, not the mode the qube runs in); a cached device keeps its node XML string, not the libvirt node object;
  PCIDevice.frontend_domain reads xenstore again on every access, as on main.
- Block: one get_device_attachments() pass per listing, shared by the listed devices; nothing is kept between
  listings. Ben's two block commits are left out, as he asked.
- AdminVM gets a read-only virt_mode "pv", as Ben asked (dom0 runs PV).
- Domain XML is not cached.

## Facts that change the merge decision (V, one clause each)
- Ben's two commits got new ids in the rebase and carry no signature; they need his. At "Cache PCI devices" four
  existing PCI unit tests fail until our next commit.
- Changes made outside qubesd (virsh, xl) don't invalidate the PCI caches, as in the other device extensions; Ben is
  fine with that, Marek is asked in the comment.

## Testing and verification spoiler (T)
- Table first (nested R4.4 lab, medians with min-max, 40 timed runs per arm: two interleaved sessions of 20):
  | | main | this PR |
  | qvm-block ls, 50 block devices on 50 USB devices | BLOCK_MAIN | BLOCK_PR |
  | qvm-pci ls, 23 PCI devices | PCI_MAIN | PCI_PR |
  | qubesd restart until the Admin API answers | RESTART_MAIN | RESTART_PR |
  (and libvirt calls per listing: block Available of sys-usb 447 XMLDesc -> 9; pci Available of dom0 93 libvirt calls
  on every listing -> 47 on the first, 0 after; qubesd load 144 XMLDesc -> 9)
- Where: Qubes OS 4.4.1 (Rdevel) from the signed weekly ISO, updated from rdevel current-testing: qubes-core-dom0
  4.4.1-1.99 (main fb2b66d8), Xen 4.22.0, libvirt 12.8.0. Nested in QEMU/KVM, host KSM off, guest memory not mergeable;
  times on hardware can differ, the call counts don't. 8 of 16 qubes running; 50 emulated USB storage devices in
  sys-usb, each its own USB device with one disk, 3 attached; 23 PCI devices, 2 attached.
- How: qubes-core-dom0 built from the branch with the repository's spec, installed with rpm; sessions interleaved
  (stock, this PR, our build of main, stock, this PR, and two more pairs for the final tree); per command 3 untimed and
  20 timed runs. Outputs of qvm-block ls, qvm-pci ls and qvm-usb ls identical in every session; our build of main times
  like stock.
- Behaviour: attach, refused second attach, detach and reattach of a block device give the same output; qvm-pci ls
  identical before a qubesd restart and in the first and second listing after it.
- Integration tests on the same R4.4 system (qubesd stopped, tree on PYTHONPATH): TC_00_Devices_PCI with a spare NIC
  as QUBES_TEST_PCIDEV and the block test TC_10_Attach test_000_attach_reattach: INTEG_SUMMARY.
- Unit tests (CI container): the device and adminvm modules pass at every commit of ours; the whole suite fails on the
  same tests on main and here (container environment). The new unit tests fail on main.
- Not tested: real hardware with R4.4; devices changed outside qubesd; PCI hotplug.
- Proof page: PROOF_URL.

## Decisive lines for the plain folds (F), each fold starts with its command
- Timing fold: `python3 bench44.py --label <arm> ...` per arm, the tools lines (stock vs PR).
- In-process fold: the libvirt call counts lines.
- Integration fold: `PYTHONPATH=<tree> QUBES_TEST_PCIDEV=00_08.0 python3 -m qubes.tests.run -v ...`, per arm the test
  lines and the result line.
- Unit fold: per-commit module results at Ben's commit and at ours; suite totals.

## Trailer
- "Builds on QubesOS/qubes-core-admin#855."
- Disclosure sentence (one): who wrote the code (Ben Grande wrote his two commits; Claude Fable 5.1 wrote the block
  commits and their tests on 16 Dec; Claude Opus 5.5 wrote the other commits of ours, rebased Ben's commits, ran the
  tests and the benchmarks), who wrote the text (WRITER), who reviewed (GPT 6.3 Astra: plan, patches, the tree's shape,
  and the text), what was checked by hand (nothing).
