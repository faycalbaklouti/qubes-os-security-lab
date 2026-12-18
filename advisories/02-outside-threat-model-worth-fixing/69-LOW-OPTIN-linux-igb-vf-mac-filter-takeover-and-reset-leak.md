# igb SR-IOV: a guest with a VF can take the host's unicast traffic and leave MAC filters for the next guest

An untrusted guest that holds an igb virtual function (VF) can take the host's unicast traffic, in tests on an emulated Intel 82576 card. The guest controls only that VF. The tests used the default VF settings: no MAC address set by the host, and trust off. A filter request from the VF made the host's igb driver move the receive entry of the physical function (PF) to the VF. The guest then got traffic meant for the host: the PF received 0 of 3 frames sent to its own MAC address, and the VF received all 3. Filters that the VF had added survived a function-level reset, so the next guest that got the VF received traffic for them. On the emulated card the VF also got copies of unicast frames sent to another VF, which a real card may handle differently. The I350 shares this driver code, but neither card was tested on real hardware.

| | |
|---|---|
| Severity | LOW (`sec:low`) |
| Qubes threat model | Not reachable on a default system. Qubes OS 4.3 doesn't support SR-IOV, and dom0 doesn't drive network cards. |
| Shown | Four kernel runs on an emulated card: stock v6.18.66 and v7.4-rc7, a reference patch and a reverted build. One kernel drove the PF and the VFs, so a VF stood in for the guest. On a nested Qubes OS 4.3.2 system, a separate HVM qube took the PF traffic of dom0 (PF 0 of 3, qube 3 of 3). Another run there showed two filters of one qube reaching the next qube after the pciback reset. |
| Not shown | Real 82576 or I350 hardware. A repeat of the kernel runs with a separate guest. |
| Fix | None upstream. An RFC patch series went to the igb maintainers and the intel-wired-lan and netdev lists on 17 December 2026. No reply yet. |
| Proof | [igb runs][igb-proof], [Qubes OS reset path][qubes-proof] |

## Who is affected

Linux hosts are probably affected when they pass igb VFs to untrusted guests and leave the MAC address of a VF unset. Only the emulated 82576 was tested, but real cards run the same driver code. On such a host a guest could cut the host off from its own unicast traffic on that port and receive it instead. It could also leave filters behind, so that the next user of the VF receives traffic for the guest's old addresses. A guest might also read traffic meant for another VF. That depends on how a real card handles a frame that matches two filters, and it was not tested.

A default Qubes OS system is not affected: its network cards belong to `sys-net`, and dom0 leaves them to pciback instead of their drivers. On the test system pciback held the card until the test rebound it to igb. A Qubes OS user could be affected only after binding an igb card to the igb driver in dom0, enabling VFs and assigning them to qubes. The open pull request [QubesOS/qubes-core-admin#1013](https://github.com/QubesOS/qubes-core-admin/pull/1013) would automate only the last of these steps, for disposables.

## Am I affected?

Open a terminal in dom0, or on any Linux host, and run this loop. It needs no root rights. It lists the igb devices that expose a VF count, in all PCI domains:

```bash
for pf in /sys/bus/pci/drivers/igb/*:*:*.*; do
  [ -e "$pf/sriov_numvfs" ] || continue
  echo "$(basename "$pf") sriov_numvfs=$(cat "$pf/sriov_numvfs")"
done
```

No output means that the loop found no igb device with SR-IOV, so the system is not affected. Lines that all end in `sriov_numvfs=0` mean that no VFs are enabled, and the system is not affected either. A line with a higher number names a PF with VFs. On the emulated card such VFs were affected unless a MAC address had been set for each of them on the host before a guest used it, as the workaround describes. A real card probably behaves the same, but that was not tested. `ip link show` can't tell you whether the host set the address, because it also lists MAC addresses that guests chose for themselves.

On a Qubes OS 4.3.2 test dom0 without an igb card the loop printed nothing: [log][self-check].

## Workaround

Set a MAC address for each VF on the host before any guest uses the VF, and keep trust off. igb then refuses filter requests from that VF. In the test with such a VF the PF kept its traffic, 3 of 3 frames, and the kernel log had `VF 0 requested MAC filter but is administratively denied`. Follow these steps in this order, as root on the host. Replace each name in angle brackets, without the brackets:

- `<PF_INTERFACE>`: the network interface of the PF
- `<VF_PCI_ADDRESS>`: the PCI address of one VF, such as `0000:01:10.0`
- `<VF_NUMBER>`: the number of one VF, counted from 0
- `<MAC_ADDRESS>`: an address that is unique on that network
- `<NUM_VFS>`: the number of VFs to create

1. Stop the guests that hold VFs.
2. If a guest already used a VF without a host-set MAC address, recreate the VFs, because such a VF may still hold filters. In Qubes OS dom0, pciback keeps idle VFs bound, and writing 0 to `sriov_numvfs` fails while pciback holds a VF, as it did on the test system. So first run these two lines for each VF for which `readlink /sys/bus/pci/devices/<VF_PCI_ADDRESS>/driver` ends in `pciback`:

   ```bash
   echo <VF_PCI_ADDRESS> > /sys/bus/pci/devices/<VF_PCI_ADDRESS>/driver/unbind
   echo <VF_PCI_ADDRESS> > /sys/bus/pci/drivers/pciback/remove_slot
   ```

   Then recreate the VFs:

   ```bash
   echo 0 > /sys/class/net/<PF_INTERFACE>/device/sriov_numvfs
   echo 0 > /sys/class/net/<PF_INTERFACE>/device/sriov_drivers_autoprobe
   echo <NUM_VFS> > /sys/class/net/<PF_INTERFACE>/device/sriov_numvfs
   ```

   The second line keeps the host from binding its own VF driver to the new VFs. The Qubes OS test run recreated its VFs with these commands ([script](../../proofs/QubesOS__qubes-linux-kernel__sriov-vf-reuse-and-pciback-checks/scripts/02b-run-remaining.sh#L11-L27)). This audit didn't test other passthrough drivers, such as vfio-pci. In the igb tests, freshly created VFs had no old filters, and the PF had its receive entry back.
3. Set a MAC address for each VF:

   ```bash
   ip link set <PF_INTERFACE> vf <VF_NUMBER> mac <MAC_ADDRESS>
   ```

   A complete example is `ip link set eth1 vf 0 mac 02:00:00:00:00:10`.
4. Hand the VFs to the guests.

igb keeps this setting only while the VFs exist. Set it again after you recreate them, and after every boot. The reboot case follows from the driver source, which keeps the setting in memory, and was not tested.

## Check the workaround

`ip link show <PF_INTERFACE>` on the host lists each VF with the MAC address you set and `trust off`. To see that igb refuses filter requests from a VF, count its refusals in the kernel log of the host before and after a test filter in the guest. If igb accepts the test filter instead, the filter stays on the VF until you recreate the VFs, because clear requests fail on unpatched kernels. So test only a VF that you can recreate.

1. On the host, as root, count the refusals for the VF so far. `<PF_PCI_ADDRESS>` is the PCI address of the PF, as the loop under "Am I affected?" prints it:

   ```bash
   dmesg | grep -cF \
     '<PF_PCI_ADDRESS>: VF <VF_NUMBER> requested MAC filter but is administratively denied'
   ```

2. In the guest that holds the VF, as root, bring the interface of the VF up and add a test filter. `<VF_INTERFACE>` is the interface of the VF in the guest, and `<TEST_INTERFACE>` is a name that no interface in the guest has. The commands remove only the interface that they created:

   ```bash
   ip link set <VF_INTERFACE> up
   if ip link add link <VF_INTERFACE> name <TEST_INTERFACE> \
        address 02:00:00:00:00:99 type macvlan; then
     ip link set <TEST_INTERFACE> up
     ip link del <TEST_INTERFACE>
   fi
   ```

3. Count the refusals on the host again. A higher count means that igb refuses filter requests from this VF. If a command failed or the count didn't increase, the check is inconclusive, and the VF may hold the test filter. In that case, go through the workaround again from step 1, and recreate the VFs in step 2 even if the host had already set their MAC addresses.

This check wasn't run as written. The igb tests logged the refusal line when the host had set the MAC address of VF0 (probe T5 in the [igb proof][igb-proof]).

## Cause

In Linux v7.4-rc7 the igb driver does three things that combine ([source][igb-src]):

- A filter request takes over a receive entry that another pool uses when the address matches (`igb_mac_entry_can_be_used()`). This is how the entry of the PF moves to the guest.
- A clear request fails. `igb_set_vf_mac_filter()` checks the address before it looks at the request type, and every clear request failed that check in the tests. Each stock log has `VF 0 attempted to set invalid MAC filter`.
- `igb_vf_reset()` clears the VLANs and the multicast list of a VF, but keeps its MAC filters.

The reference patch in the proof folder leaves `igb_mac_entry_can_be_used()` as it is and changes the request handling instead. The patch refuses a filter or a MAC address that the PF or another pool already uses. It checks the address only for add requests, and it clears the filters of a VF when the VF is reset. With the patch the effects went away in the tests, and they came back when it was reverted. The reference patch only served the tests and is not meant for upstream.

[igb-proof]: ../../proofs/linux__igb__vf-mac-filter-takeover-and-reset-leak/README.md
[qubes-proof]: ../../proofs/QubesOS__qubes-linux-kernel__sriov-vf-reuse-and-pciback-checks/README.md
[self-check]: ../../proofs/linux__igb__vf-mac-filter-takeover-and-reset-leak/igb-self-check-on-test-dom0.log
[igb-src]: https://github.com/torvalds/linux/blob/0c2bc7e77f8a46125d6da37a048612fe7dd4be24/drivers/net/ethernet/intel/igb/igb_main.c

Models used: finding by Gemini 4 Neon and Claude Fable 5.2, reference patch by Gemini 4 Neon, verification by Claude Opus 5.5, GPT 6.3 Astra and Claude Fable 5.2, self-check by Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 and Claude Opus 5.5, text by Claude Opus 5.5, Claude Fable 5.2 and Claude Fable 5.1.

Written with AI assistance.
