# Plan for the igb [RFC PATCH net] mail (for a Fable implementation lane and the judge)

Status: the code is NOT ready to send. The finder's patch (`EXP-U41/finding-02/patch/igb-fix-vf-mac-filter-hijack-and-reset-leak.patch`) and its RFC text were written by Gemini 4 Neon, so they may not go out (user rule, 14 Dec). The verifier ran that patch as a reference arm only. A Fable 5.2 implementation lane writes the patch from scratch on current net (or net-next if the maintainers prefer), then the shape review and the council run on the exact tree that ships.

## What the patch has to do (behaviour verified in the reference arm)

1. A VF may not add a MAC filter, or set its own MAC, for an address the PF or another pool already owns (PF `hw->mac.addr`, any in-use `mac_table` entry whose `queue` is not this VF; VF primary MACs are in `mac_table` through `igb_set_vf_mac()`). Today `igb_add_mac_filter()` reuses any entry with the same address and rewrites its pool, which moves RAR[0] from the PF to the VF.
2. `E1000_VF_MAC_FILTER_CLR` must work again. Since 584af82154f5 the `is_valid_ether_addr()` check sits before the `switch`, and igbvf sends CLR with a zero address, so every clear request is rejected. The address check belongs in the ADD case only.
3. `igb_vf_reset()` must drop the VF's entries in `adapter->vf_macs` and their RAR entries, so filters don't survive an FLR or a driver rebind.

Keep it small and in the driver's style. Reuse the existing CLR loop instead of adding a second copy, avoid a forward declaration if a reorder is simpler, and don't add log messages beyond what the driver already prints.

## Draft commit message (Fable 5.2; align with the final code before sending)

    igb: keep VF MAC filters off addresses the VF doesn't own

    A VF whose MAC was not set by the administrator can ask the PF to add
    unicast MAC filters. igb_add_mac_filter() reuses any table entry with
    the same address, whatever pool it belongs to, so a VF that asks for
    the PF's own address moves RAR[0] to its pool. The PF stops receiving
    its unicast traffic and the VF gets it. A request for another VF's
    address adds a second entry for that address in the VF's pool.

    Two more problems keep such filters alive. Since commit 584af82154f5
    the address check runs before the switch, so E1000_VF_MAC_FILTER_CLR,
    which igbvf sends with a zero address, is always rejected. And
    igb_vf_reset() doesn't clear the VF's filters, so they survive an FLR
    and a rebind, and the next user of the VF still receives traffic for
    them.

    Refuse addresses owned by the PF or another pool, check the address
    only for the add request, and clear the VF's filters on VF reset.

    Fixes: 584af82154f5 ("igb: Fix removal of unicast MAC filters of VFs")
    Fixes: 4827cc37796a ("igb/igbvf: Add VF MAC filter request capabilities")

Fixes tags checked against torvalds/linux on 14 Dec: 584af82154f5 and 4827cc37796a have the subjects above. The pool-agnostic reuse in `igb_mac_entry_can_be_used()` was added by a later commit (not by 83c21335c876 "igb: improve MAC filter handling", which doesn't contain that function); the implementation lane finds it with a full clone (`git log -S igb_mac_entry_can_be_used`) and adds it as a third Fixes tag.

No Signed-off-by (anonymous contributor rule); the note below `---` says why and asks a maintainer to take it over.

## Draft note below `---`

    This is an RFC without a Signed-off-by: I contribute under a pseudonym
    and can't certify the DCO under a real name. If the fix looks right,
    please take it over under your own name.

    Why it matters: a guest given an igb VF (82576/I350, trust off, no MAC
    set with "ip link set <pf> vf N mac ...") can take the host PF's
    unicast traffic, and receive unicast frames sent to other VFs'
    addresses. Setting an administrative MAC for each VF blocks both
    today.

    Tested on QEMU 8.2.2's emulated 82576 (-device igb) with the PF and
    two igbvf VFs in one KVM guest and a virtio-net peer on the same wire,
    3 frames per probe:

      probe                                     stock   patched
      PF MAC after VF0 adds a filter for it     PF 0/3, VF0 3/3   PF 3/3, VF0 0/3
      VF1 MAC after VF0 adds a filter for it    VF0 3/3           VF0 0/3
      VF0 filter after "ip link del"            still 3/3         0/3
      old VF0 filters after unbind+FLR+rebind   3/3               0/3
      own MAC and live macvlan filter           3/3               3/3

    Same results on v6.18.66 and on <mainline commit used by the final
    patch>; the reverted build behaves like stock. Not tested on real
    82576 or I350 hardware: the RAR[0] case is a single entry whose pool
    select the driver rewrites, but how real hardware delivers a frame
    that matches two RAR entries in different pools was not checked.
    Logs: TRACKER_PROOF_URL

## Recipients (from get_maintainer.pl on the final patch; re-run it)

intel-wired-lan@lists.osuosl.org, netdev@vger.kernel.org, Tony Nguyen, Przemek Kitszel, plus whatever get_maintainer.pl prints for the final tree. Linux rule (13 Dec): security fixes only, calmly, once; the judge may also offer it to security@kernel.org as security-bugs.rst describes, saying it is already public.
