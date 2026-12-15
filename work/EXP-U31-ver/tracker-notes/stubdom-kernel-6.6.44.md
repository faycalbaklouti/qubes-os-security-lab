# Stubdomain kernel 6.6.44 (R4.3): unfixed upstream fixes, no security impact demonstrated

The R4.3 stubdomain kernel (xen-hvm-stubdom-linux{,-full}-4.3.4-1.fc41, Linux 6.6.44) lacks three later stable fixes. main (Linux 6.18.62) has two of them.

| upstream fix | what it fixes | 6.6.44 (R4.3) | 6.18.62 (main) | who can reach it |
|---|---|---|---|---|
| d3ff07f5acc5 net: limit priority VLAN untag depth (CVE-2026-99805) | repeated VID-0 untagging with no depth limit | missing | missing | the net qube serving an HVM |
| 2ab833a16a82 usbip: validate number_of_packets in usbip_pack_ret_submit() (CVE-2026-31607) | out-of-bounds write on a bad RET_SUBMIT | missing (full flavour) | fixed | sys-usb, after a device is attached to an HVM |
| 93ccaf1c26e2 xen/netfront: don't leak the skb when xennet_fill_frags() fails (CVE-2026-99057) | memory leak in the stubdomain | missing | fixed | the net qube serving an HVM |

None of these was shown to cross a Qubes boundary: frames were accepted, but nothing was corrupted, and a compromised sys-usb can already act as a keyboard to a qube it attaches devices to. This is tracker-only, `[bug:low]`.

A future R4.3 kernel bump to 6.6.64 or later must also add `xen_privcmd.unrestricted` to `CONFIG_CMDLINE` in `linux/config/05-base`, as main already does. Without it, QEMU fails with "failed to create ioreq server" and HVMs don't start.

Proof: EXP-U31 and EXP-U31-ver lane dirs (perf3bm logs, source at tags v6.6.44, v6.6.164 and v6.18.62).
