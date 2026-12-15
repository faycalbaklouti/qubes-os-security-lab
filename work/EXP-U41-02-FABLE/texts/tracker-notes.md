# igb: VF MAC filter bugs kept in the tracker

These igb bugs turned up next to the fixes for the MAC filters that a VF requests from the PF. None of them has a security impact of its own once those fixes are in, so they stay here and are not sent to the Linux lists. The fixes go out as `[RFC PATCH iwl-net 0/2] igb: fix MAC filters requested by a VF`. Each is from `drivers/net/ethernet/intel/igb/igb_main.c` at net-queue dev-queue `41ffdc2844dc`.

## 1. A VF can't clear its MAC filters

The PF rejects every request from igbvf to clear its extra unicast MAC filters, and logs `VF <n> attempted to set invalid MAC filter`. So a VF keeps every filter it has added. The address of a removed macvlan stays in the receive address registers of the PF, and after enough add and remove cycles the VF gets no new filter.

The cause is in `igb_set_vf_mac_filter()`. igbvf sends its clear request with a zero address, and since commit 584af82154f5 ("igb: Fix removal of unicast MAC filters of VFs", v5.16) the PF checks the address with `is_valid_ether_addr()` before it looks at the type of the request. The fix moves that check into the case that adds a filter.

How to see it: on an igb port with SR-IOV, add a macvlan on a VF that igbvf drives and delete it again. The PF logs the message above, and `ethtool -d` on the PF still shows the macvlan address in a receive address register. The same message shows up in an I350 log posted to intel-wired-lan in March 2023: https://lists.osuosl.org/pipermail/intel-wired-lan/Week-of-Mon-20230306/032572.html

With the reset patch of the series, a VF loses these filters at its next reset, so they no longer outlive the VF or reach the next guest. That is why this fix is not in the series.

The patch, `0001-igb-let-a-VF-clear-its-MAC-filters-again.patch`, applies on top of the series. The tree with the series and this patch is `98b668852664061090841570457d85315d3df091`. On the 82576 that QEMU 8.2.2 emulates, that tree passed all 47 checks of the test in one kernel and all 12 of the guest test. The results are in `results/p123.txt` and `results/guest-p123.txt`. Their kernel is commit a8f01e87d1b5, which has that tree. The 5 checks of the clear request failed on every kernel without this patch and passed with it. The igb directory built without warnings with W=1 under allmodconfig and allyesconfig, as `builds/w1-igb-dir.txt` shows. checkpatch.pl in strict mode reports only the missing Signed-off-by, as `builds/checkpatch.txt` shows.

| Kernel, test in one kernel | keep | reset | clear | owner |
|---|---|---|---|---|
| base `41ffdc2844dc` | 25/25 | 0/6 | 0/5 | 0/11 |
| the series | 25/25 | 6/6 | 0/5 | 11/11 |
| the series and this patch | 25/25 | 6/6 | 5/5 | 11/11 |

## 2. A refused filter request keeps its list slot

`igb_set_vf_mac_filter()` marks a slot of the shared VF filter list as used before it asks for a receive address entry. When no entry is free, the request fails with -ENOSPC, and the slot stays taken until the next clear request or reset of that VF. This is on main since 4827cc37796a. No failure was shown with an unmodified kernel. A fix would take the slot only after the entry was added.

## 3. On i210 a unicast address can overwrite a steering entry

`igb_mac_entry_can_be_used()` lets a plain add reuse a steering entry with the same address. The add then writes queue 0 into it and leaves the steering flag set, and the later delete of the steering filter finds no entry. QEMU has no i210 model, so this was not tested. The series leaves i210 paths as they are.

## 4. Log noise for a VF with a host-set MAC

igbvf sends a clear request on every receive-mode update. The PF answers each one from an untrusted VF with a host-set MAC with `requested MAC filter but is administratively denied`. The part of the test with a host-set MAC logged that line 31 times, at the base and with the series (`results/base.txt` and `results/series.txt` on the proof page of the series). This is the behaviour since 584af82154f5, and the series keeps it.

## 5. A VF's old MAC stays in its reserved entry after an FLR

`igb_vf_reset_event()` zeroes the stored address of a VF without a host-set MAC, but doesn't write the reserved receive address entry until the next reset message of that VF. No effect was seen: another VF could take that MAC in the test.

## 6. The VF filter list has no limit per VF

One VF can take all slots of the list that all VFs share (18 with two VFs on an 82576), and then no other VF gets an extra filter. This is by design of 4827cc37796a, which sizes one shared list. igbvf itself asks for at most three.

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, verification by Claude Opus 5.5 and GPT 6.3 Astra, patch and test scripts by Claude Fable 5.2, test runs by Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 and Claude Fable 5.2.
Written with AI assistance.
