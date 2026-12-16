# Council PERF-855-BEN-pr, round 1 (prose, QubesOS/qubes-core-admin), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 44 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/PERF-855-BEN-pr/round-1/cut-body.md` (21 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Listing block devices reads the libvirt XML of every running qube once per listed device: qubesd serializes each exposed device, and `BlockDevice.attachment` walks the running qubes for each one." WITH "When listing block devices, qubesd reads each running qube's libvirt XML once per device."
- DELETE "With six devices on one backend and 13 running qubes that is 63 XMLDesc calls per `admin.vm.device.block.Available` call, 20-35 ms."
- REPLACE "Listing dom0's 23 PCI devices reads every node device XML twice, 46-49 ms." WITH "Listing dom0's 23 PCI devices reads each node's XML twice."
- REPLACE "This is the proposal ben-grande asked for in #855, as a draft for him to look at, not a replacement." WITH "This draft is the proposal ben-grande requested in #855, not a replacement."
- REPLACE "His four commits come first, rebased on main with authorship kept, since he asked that modifications reusing his commits be separate commits. My six commits follow." WITH "As requested, my six commits follow his four, rebased on main with authorship preserved."
- REPLACE "They drop the lifetime caches that #855 adds to the block and PCI extensions, with their attach and detach handlers, the blockStats probe and the virt_mode check that raised AttributeError on dom0." WITH "They drop #855's lifetime block and PCI caches, their attach and detach handlers, the blockStats probe and the virt_mode check that raised AttributeError on dom0."
- DELETE "Two smaller things stay."
- REPLACE "The `device-list:block` handler builds the attachment map once with `get_device_attachments()` and hands it to every device it yields. A listing walks the running qubes once instead of once per device, and a listing of a qube without devices reads no XML." WITH "Each block listing shares one attachment map across all devices, scanning running qubes once. Empty listings read no XML."
- REPLACE "A `PCIDevice` object keeps the node XML string it read, so a listing reads each node device once." WITH "Each `PCIDevice` keeps its node XML string, so a listing reads each node once."
- REPLACE "Nothing is kept between listings, so there is nothing to invalidate." WITH "Nothing persists between listings."
- REPLACE "A `BlockDevice` built outside a listing still reads libvirt on every access, through the same pass as before." WITH "Outside a listing, `BlockDevice` reads libvirt on every attachment lookup."
- REPLACE "The domain-load and qdb-change handlers take the frontend from the listed devices instead of a second pass." WITH "The domain-load and qdb-change handlers reuse the listed attachments."
- REPLACE "I did not cache the XMLDesc itself because ben did not want that, and libvirt's libxl driver emits no device-added or device-removed events that could invalidate such a cache." WITH "As Ben requested, domain XML isn't cached. Libvirt's libxl driver emits no device-added or device-removed events to invalidate it."
- REPLACE "One XMLDesc costs about 0.15 ms, so one pass per listing is cheap and always fresh." WITH "At about 0.15 ms per XMLDesc, a fresh pass per listing is cheap."
- DELETE "Against main the diff is +40 -30 in block.py, +15 -18 in pci.py and +126 -5 in tests."
- REPLACE "Ben, please check that the per-object XML memo in `PCIDevice` is within what you meant by not caching the XML." WITH "Ben, does keeping node XML per `PCIDevice` fit your request?"
- REPLACE "I measured in-process on the live libvirt of a bare-metal Qubes OS 4.3 host (libvirt 10.5.0, Xen 4.19.6) with 13 running qubes, main against this branch in two interleaved passes." WITH "Two interleaved in-process passes compared main and this branch on bare-metal Qubes OS 4.3 with 13 running qubes, live libvirt 10.5.0 and Xen 4.19.6."
- REPLACE "The outputs of qvm-block ls, qvm-pci ls and qvm-usb ls and the Attached and Available answers are identical between arms" WITH "Stock and patched builds returned identical qvm-block ls, qvm-pci ls, qvm-usb ls, Attached and Available output"
- REPLACE "an attachment made with virsh attach-disk outside qubesd" WITH "an external virsh attach-disk attachment"
- REPLACE "the integration test `qubes.tests.integ.devices_block` `TC_10_Attach` `test_000_attach_reattach` with the new assertions passes on the installed patched package and on stock." WITH "The attach/reattach integration test with the new assertions passes on both the installed patched package and stock."
- REPLACE "Not covered: no PCI device is attached to a qube on this host, and the shipped 4.3.53 package lacks main's libvirt state cache and #852's PCI enumeration, so the shipped-package numbers are not main's." WITH "No PCI device was attached to a qube. Package timings don't represent main: 4.3.53 lacks main's libvirt state cache and #852's PCI enumeration."

### Reader

1. This is a proposed revision of #855 to reduce repeated libvirt XML reads when listing block and PCI devices. It shares attachment information within a listing without keeping a cache that could go stale between listings.

2. Users listing devices pay for redundant libvirt calls. For block devices, qubesd reads every running qube's XML once per device. For PCI devices, it reads each node's XML twice. The effect on elapsed time isn't stated.

3. Each block listing builds one attachment map, and each `PCIDevice` retains its node XML. Empty block listings skip XML reads. Standalone attachment lookups still query libvirt directly. The proposal removes #855's persistent caches and their supporting machinery.

4. The libxl driver doesn't emit the events needed to invalidate cached domain XML. At roughly 0.15 ms per XML read, scanning running qubes once per listing is cheap enough.

5. I'd check whether a `PCIDevice` can outlive a listing, whether successive listings reflect attachment changes, and whether the domain-load and qdb-change handlers still report the right attachments. I'd also compare elapsed times on the stock and patched packages.

6. I'd have skimmed these sentences:

   > As requested, my six commits follow his four, rebased on main with authorship preserved.

   > They drop #855's lifetime block and PCI caches, their attach and detach handlers, the blockStats probe and the virt_mode check that raised AttributeError on dom0.

   > Written with AI assistance: Claude Fable 5.1 wrote the code, the tests and this text and ran the measurements, GPT 6.3 Astra reviewed the plan, the patch and the final tree, and nothing was checked by hand.

7. Yes. I'd want to see how much faster a complete listing gets and whether the tests cover attachment changes between listings. The cost of one XML read doesn't tell me either.
