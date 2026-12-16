# Council PERF-855-BEN-comment, round 1 (reply, QubesOS/qubes-core-admin), author claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.md: openai/gpt-6.3-astra | 21 cuts applied, 0 not found | - | - | 46 s |
| reader reply.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.md

Cut text: `/srv/lanes/council/PERF-855-BEN-comment/round-1/cut-reply.md` (21 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The time is in the number of XMLDesc calls, not in any one of them." WITH "The cost is the number of XMLDesc calls."
- REPLACE "One call takes 0.15 ms here and parsing it 0.02 ms, but admin.vm.device.block.Available of a backend with six devices makes 63 of them (BlockDevice.attachment walks the running qubes again for every device it serializes) and takes 20-35 ms, and pci.Available of dom0 reads each node XML twice." WITH "One call takes 0.15 ms here, parsing 0.02 ms. BlockDevice.attachment scans the running qubes for each device serialized, so block.Available makes 63 calls for six devices. On dom0, pci.Available reads each node XML twice."
- REPLACE "The per-qube Attached handlers that #855 caches read one XML each, 0.2-1 ms, so the caches save under 1 ms per running qube per listing and leave block.Available at 63 reads." WITH "#855 caches the Attached handlers, which read one XML each (0.2-1 ms). That saves under 1 ms per running qube per listing and leaves block.Available at 63 reads."
- REPLACE "The invalidation source named in the TODO also does not exist on Xen: the libxl driver emits no VIR_DOMAIN_EVENT_ID_DEVICE_ADDED/REMOVED, only the qemu driver does." WITH "Only the qemu driver emits the TODO's VIR_DOMAIN_EVENT_ID_DEVICE_ADDED/REMOVED events, so Xen's libxl driver can't use them for invalidation."
- REPLACE "I tried xenstore instead and it is slower, 0.75-1 ms per qube, because every key is one xenstored round trip." WITH "Xenstore is slower (0.75-1 ms per qube) because each key costs a xenstored round trip."
- REPLACE "So I propose no cache at all." WITH "I propose no cache between listings."
- REPLACE "The device-list:block handler builds the attachment map once per listing with get_device_attachments() and gives it to every device it lists." WITH "The device-list:block handler calls get_device_attachments() once per listing and shares the map among devices."
- REPLACE "Each listing takes one snapshot of the attachments, nothing is kept between listings, so there is nothing to invalidate, and a listing of a qube without devices reads no XML." WITH "There's nothing to invalidate. Empty listings read no XML."
- REPLACE "For PCI I drop the lifetime caches and keep your node-XML memo per PCIDevice object, holding only the XML string, so a listing reads each node once instead of twice." WITH "For PCI I drop the lifetime caches but keep your per-PCIDevice memo of just the XML string. Each listing reads each node once."
- REPLACE "Your four commits stay as they are, rebased on main with authorship kept, and my six come after them." WITH "My six commits follow your four, rebased on main with your authorship intact."
- REPLACE "They remove the block attachment caches and the blockStats probe, the pci _all_devices, _attached and _all_attached caches with their attach/detach handlers, and the pvh check." WITH "I also remove the blockStats probe, the PCI cache attach/detach handlers and the pvh check."
- REPLACE "That check raised AttributeError on dom0 in the rebased draft, because AdminVM has no virt_mode, so qvm-pci ls would fail." WITH "In the rebased draft that check raised AttributeError on dom0: AdminVM lacks virt_mode. This would break qvm-pci ls."
- REPLACE "Your get_device_attachments cache cut the qubesd load reads from 312 to 13. The prototype gets 26 without keeping state." WITH "On qubesd load, your cache cut XML reads from 312 to 13, versus 26 without persistent state."
- REPLACE "Net diff against main is block.py +40 -30, pci.py +15 -18, tests +126 -5." WITH "Against main: block.py +40 -30, pci.py +15 -18, tests +126 -5."
- REPLACE "bench.py in the proof folder runs each Admin API call or command 3 times untimed, then 10 timed, and reports median and min-max." WITH "bench.py in the proof folder reports median and min-max for each Admin API call or command over 10 timed runs after 3 warm-ups."
- REPLACE "The in-process part runs the qubesd device handlers in a Python process on a read-only copy of qubes.xml against the live libvirt, with the libvirt bindings wrapped to count every call, and puts three trees on PYTHONPATH (main, #855 rebased on main, the prototype), interleaved twice." WITH "The Python benchmark runs qubesd's device handlers on a read-only copy of qubes.xml against live libvirt, wrapping the bindings to count calls. It interleaves three trees on PYTHONPATH twice: main, #855 rebased on main and the prototype."
- REPLACE "The shipped-package rows install the commits backported onto qubes-core-dom0 4.3.53 with rpm, restart qubesd, run the same script, and restore the stock package; that package lacks main's libvirt state cache and #852's PCI enumeration, so only the in-process rows are main's numbers." WITH "For the package runs I installed the backport to qubes-core-dom0 4.3.53 with rpm, restarted qubesd, ran the same script and restored stock. Only the in-process rows measure main: 4.3.53 lacks main's libvirt state cache and #852's PCI enumeration."
- REPLACE "Host is a bare-metal Qubes OS 4.3 machine with libvirt 10.5.0 and Xen 4.19.6, 13 of 23 qubes running, 9 exposed block devices and 23 PCI devices." WITH "Host: bare-metal Qubes OS 4.3, libvirt 10.5.0, Xen 4.19.6, 13 of 23 qubes running, 9 exposed block devices and 23 PCI devices."
- REPLACE "Unit tests: 82 pass in the test container, main's 80 plus the new ones, with the same pre-existing failures as main." WITH "Unit tests in the container: 82 pass (80 on main), with the same failures as main."
- REPLACE "The branch with your commits and mine, the full numbers and the scripts are at PROOF_URL." WITH "Branch, full results and scripts: PROOF_URL."
- REPLACE "Please check the device-list:block handler in block.py, since the domain-load and qdb-change callers now take the frontend from the listed devices instead of a second pass." WITH "Please check device-list:block in block.py. The domain-load and qdb-change callers now get the frontend from the listed devices instead of making a second pass."

### Reader

1. The reply explains why #855’s cache misses most of the cost of listing devices. It proposes sharing XML reads within each listing instead and shows how that compares with both `main` and the original cache.

2. Users listing block or PCI devices pay for repeated libvirt calls. With 13 running qubes, listing six block devices takes 63 XML reads. The rebased draft also breaks `qvm-pci ls` because dom0 lacks `virt_mode`.

3. The block handler builds one attachment map per listing. Each PCI device keeps its XML string so the listing reads each node once. Neither cache persists between listings. The proposal also removes the `blockStats` probe, PCI cache event handlers and the `pvh` check.

4. Repeated XML retrieval costs more than parsing. Xen’s libxl driver lacks the events needed to invalidate a persistent cache, and reading Xenstore is slower. The proposed approach gives up some savings at qubesd startup in exchange for avoiding invalidation.

5. I’d check whether the domain-load and qdb-change callers still get the correct frontend after attach and detach, and whether a retained device can return stale attachment data. Why is it safe to remove the `blockStats` probe and the `pvh` check altogether? I’d also need the actual branch and results link in place of `PROOF_URL`.

6. I would have skimmed these sentences:

   > My six commits follow your four, rebased on main with your authorship intact.

   > Against main: block.py +40 -30, pci.py +15 -18, tests +126 -5.

   > Written with AI assistance (measurements, code and this text by Claude Fable 5.1, critiques of the plan, the patch and the final tree by GPT 6.3 Astra, checked by running the tests and the benchmark on a Qubes OS 4.3 host).

7. There’s no “Testing and verification” section. I’d open “Method” to see what the median ranges represent and whether the `qvm-block ls` comparison used the shipped package or `main` as its baseline.
