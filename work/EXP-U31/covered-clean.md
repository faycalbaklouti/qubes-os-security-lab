# EXP-U31: Covered and Verified-Clean Attack Surfaces

Audited on 14 December 2026 UTC against `QubesOS/qubes-vmm-xen-stubdom-linux` `release4.3` at `45b6b8687b080947b2643910c5897ad3d95ddc50` (`xen-hvm-stubdom-linux-4.3.4-1.fc41`, `Linux 6.6.44`, `QEMU 9.0.2`, `BusyBox 1.36.1`, `PulseAudio 14.2`) and `main` at `33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8` (`Linux 6.18.62`, `QEMU 11.1.3`), plus upstream `linux-6.6.y` `v6.6.44..v6.6.164` (`6,591` network/Xen/USB-IP commits).

## 1. Stubdomain Kernel Build & 6,591-Commit Fix Table (`evidence/fix-table/fix-table.json`)

| Metric | Standard (`qemu-stubdom-linux-kernel`) | Full (`qemu-stubdom-linux-full-kernel`) |
|---|---:|---:|
| Merged `.config` lines (`05-base`..`40-mem` [+ `50-full`]) | `2,102` | `2,213` |
| Total built `.o` objects (`capture/*/objects.txt`) | `1,078` (`991` unique source `.o` targets) | `1,106` (`1,019` unique source `.o` targets) |
| Total `v6.6.44..v6.6.164` scoped commits analyzed | `6,591` | `6,591` |
| Commits whose modified `.c`/`.h` file is compiled | `857` (`799` for bugs present in `v6.6.44`) | `863` (`805` for bugs present in `v6.6.44`) |
| Compiled-file CVE commits (bugs present in `v6.6.44`) | `382` | `385` |
| Callgraph-reached commits from external/userspace entry points (`N`, `G`, `U`) | `218` (`121` with CVEs) | `222` (`123` with CVEs) |

### Why the Remaining Compiled-File CVEs Are Unreachable Across Trust Boundaries

1. **Major subsystems completely compiled out (`5,734` `std` / `5,728` `full` commits eliminated at build time)**:
   - `# CONFIG_IPV6 is not set` (eliminates all native IPv6 RX/routing/ND/reassembly/netfilter paths).
   - `# CONFIG_NETFILTER is not set`, `CONFIG_BRIDGE_NETFILTER` absent, `# CONFIG_NET_SCHED is not set`, `# CONFIG_VLAN_8021Q is not set`, `CONFIG_BRIDGE_VLAN_FILTERING` absent, `# CONFIG_BRIDGE_IGMP_SNOOPING is not set`.
   - `# CONFIG_BPF_SYSCALL is not set`, `CONFIG_XDP_SOCKETS` absent, `# CONFIG_INET_DIAG is not set`, `# CONFIG_TCP_MD5SIG is not set`, `# CONFIG_IP_MULTICAST is not set`, `# CONFIG_IP_ADVANCED_ROUTER is not set`, `CONFIG_XFRM` absent.
   - `CONFIG_XEN_NETDEV_BACKEND` absent (frontend-only PV kernel; confirms `XSA-544` non-applicability).

2. **GRO / GSO / `skbuff.c` / IPv6-offload CVEs (`reviews/05_gro_gso_ipv6.txt`, `06_core_skb_dev.txt`)**:
   - **`SKB_GSO_DODGY` prevents multi-packet GRO aggregation of untrusted GSO frames**: `xennet_set_skb_gso()` (`drivers/net/xen-netfront.c:1152`) unconditionally sets `SKB_GSO_DODGY` on every GSO packet from the net qube (and `drivers/net/tun.c` sets `SKB_GSO_DODGY` on every GSO frame from QEMU's TAP). In `dev_gro_receive()` (`net/core/gro.c`), `skb_shinfo(skb)->gso_type & SKB_GSO_DODGY` forces `NAPI_GRO_CB(skb)->flush = 1`, blocking two-packet GRO merging of dodgy GSO frames (`CVE-2026-100017`, `CVE-2026-139100`, `CVE-2026-80725`, `CVE-2026-46323`, `CVE-2026-22979`, `CVE-2026-143461`, `CVE-2026-23154`).
   - **`CVE-2026-98573` (`b2da5ed3d8c7`, `skb_checksum_setup_ipv6` pull-bound underflow)**: Called from `xennet_poll() -> skb_checksum_setup()`. Checked directly in `v6.6.44:net/core/skbuff.c:5391-5428`: `skb_maybe_pull_tail(skb, len, max)` clamps `if (max > skb->len) max = skb->len` before `__pskb_pull_tail()` and rejects `skb_headlen(skb) < len` with `-EPROTO`, while `skb_partial_csum_set()` rejects `csum_start >= U16_MAX || csum_end > skb_headlen(skb)`. No out-of-bounds pull occurs in `v6.6.44` without `MAX_IP_HDR_LEN` wrap from pre-pulled headers.
   - **`CVE-2026-98853` (`9148199b5c3d`, recursive IP-in-IP GSO segmentation)**: `inet_gso_segment` / `ipip_gso_segment` (`net/ipv4/af_inet.c:1471`) rejects packets unless `SKB_GSO_IPXIP4` is set in `gso_type`, which neither `xen-netfront` (`xen-netfront.c:1138-1149`, allow-listing only `XEN_NETIF_GSO_TYPE_TCPV4` and `TCPV6`) nor `tun` (without `TUNSETOFFLOAD`, which QEMU's non-virtio `rtl8139`/`e1000` TAP backend does not enable) can set.
   - **`CVE-2025-38572` (`ef05007b403d`, `ipv6_gso_segment`)**: Requires encapsulated tunnel GSO types (`SKB_GSO_IPXIP6` / `SKB_GSO_UDP_TUNNEL`) that `xen-netfront` and QEMU TAP cannot set.
   - **`CVE-2026-80590` (`3edf721bb4b9`, `inet: frags: strip GSO state from fragments before reassembly`)**: `xen-netfront.c:1357` passes every GSO RX packet through `skb_checksum_setup()`, which rejects IPv4 fragments (`fragment == true` returns `-EPROTO` and drops the packet in `xennet_poll()` before `netif_Snapshots`/`ip_defrag` is ever reached).

3. **Bridge (`net/bridge/`, `reviews/03_bridge.txt`)**:
   - `CVE-2025-40297` (`3b60ce334c1c`, MST port state bypass UAF): Requires Multiple Spanning Tree (`br_mst_is_enabled(br)`) + concurrent port deletion; `rootfs/init` creates a static 2-port bridge (`brctl addbr br0; brctl addif br0 eth0`) with STP/MST disabled.
   - `CVE-2026-23381` (`a12cdaa3375f`, `nd_tbl` NULL deref): Requires `BR_NEIGH_SUPPRESS` enabled on a bridge port (`neigh_suppress` off by default and never enabled in stubdomain).
   - `CVE-2026-97615` (`260f99b355a4`, CFM/MRP frame handlers) & `CVE-2026-90106` (`490c72868443`, ARP/ND proxy): `# CONFIG_BRIDGE_CFM is not set`, `# CONFIG_BRIDGE_MRP is not set`, and proxy ARP is disabled on `br0`.
   - `CVE-2026-72389` (`4c40eec06eea`, bridge deletion STP UAF) & `CVE-2025-22111` (`d767ce15045d`, `SIOCBRDELIF` RTNL race): `br0` is never deleted (`qemu-ifdown` only runs `brctl delif br0 eth0`, once, synchronously).

4. **`AF_PACKET`, `TUN`, `AF_NETLINK`, and Local Socket CVEs (`reviews/04_tun.txt`, `08_af_packet.txt`, `09_ipv4.txt`, `10_tcp.txt`, `11_netlink.txt`)**:
   - All `tpacket_snd` / `TX_RING` / `PACKET_FANOUT` / `MSG_PEEK` / `rtnetlink` / `sock_recv_errqueue` races (`CVE-2024-56606`, `CVE-2024-57901`, `CVE-2024-57902`, `CVE-2025-38617`, `CVE-2026-31504`, `CVE-2026-31700`, `CVE-2026-68338`, `CVE-2026-74582`, `CVE-2026-74666..8`, `CVE-2026-80742`, `CVE-2026-80841`, `CVE-2026-80906`, `CVE-2026-98095`, `CVE-2026-98233`, `CVE-2026-98503`, `CVE-2026-98547`, `CVE-2026-98850`, `CVE-2026-99033`, `CVE-2026-99835`) require local `CAP_NET_RAW` / `CAP_NET_ADMIN` socket syscalls inside the stubdomain. QEMU runs sandboxed (`-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny`), and `udhcpd` uses only plain `recvfrom()` on `UDP:67`, `sendto()` on `PF_PACKET/SOCK_DGRAM` (no `TX_RING`, no `FANOUT`, no `MSG_PEEK`), and `arpping`'s `SOCK_PACKET` (`ETH_P_ARP`, 28-byte ARP replies with `ll_header` intact).
   - No TCP listener runs inside the stubdomain (`udhcpd` opens only UDP port 67), so incoming TCP stack bugs (`tcp_input.c`, `inet_connection_sock.c`) drop at ` __inet_lookup_skb` before reaching `tcp_rcv_state_process`.

## 2. BusyBox `1.36.1` `udhcpd` (`work/bb/busybox-1.36.1/networking/udhcp/`)

- **Audited files**: `dhcpd.c`, `common.c`, `packet.c`, `socket.c`, `leases.c`, `arpping.c`, and `rootfs/init` lines 74–105 (`udhcpd.conf` generation).
- **Verified guards**:
  - `udhcp_recv_kernel_packet()` (`packet.c`) reads into a fixed `sizeof(struct dhcp_packet)` stack buffer via `safe_read(fd, packet, sizeof(*packet))`, validating `packet->cookie == htonl(DHCP_MAGIC)` and rejecting truncated headers before option scanning.
  - `udhcp_scan_options()` (`common.c`) decrements and checks `scan_state->rem` before reading both `OPT_CODE` and `OPT_LEN`, rejecting malformed `len > rem` options (`"bogus packet, option fields too long"`) and bounding `DHCP_OPTION_OVERLOAD` recursion strictly to `FILE_FIELD | SNAME_FIELD` once each.
  - `add_ lease()` / `send_offer()` / `send_ACK()` (`dhcpd.c`, `leases.c`) clamp `DHCP_HOST_NAME` copy length to its 1-byte `OPT_LEN` (`<= 255`) and sanitize non-printable bytes; `lease_file` is `/dev/null` (`rootfs/init:92`) and pool size is 1 (`$net_client_ip`).

## 3. Stubdomain Rootfs Scripts, Helpers & Pinned Submodules (`release4.3` & `main`)

| Component | Pinned Commit (`release4.3` / `main`) | What Stubdomain Compiles / Installs | Who Can Talk to It & Verified Guards |
|---|---|---|---|
| `rootfs/init`, `rootfs/gen`, `qemu-ifup`, `qemu-ifdown`, `helpers/qusb.sh`, `helpers/vchan-socket-proxy`, `helpers/add-fd` | `45b6b8687b08` / `33cfacfd50a1` | Initramfs `/init`, QMP watcher, `mdev.conf` USB hook, QMP vchan proxy (`domid=0`) | `dm_args` comes solely from dom0 XenStore (`device-model/<target>`). `vchan-socket-proxy` hardcodes peer `domid = 0` (dom0 only). `qusb.sh` triggers only on `mdev` `/dev/bus/usb/00[1-9]/00[2-9]` integer bus/device numbers, preventing QMP JSON injection. |
| `qrexec` | `fdd306fe4fe811c31819d7c64663cd64edcce4d0` (both branches) | `qrexec-agent`, `qrexec-client-vm`, `qrexec-fork-server`, `libqrexec-utils.so` (`full` rootfs only) | Connects vchan exclusively to dom0 `qrexec-daemon`; RPC execution gated by dom0 qrexec policy. Only two RPC services exist in `/etc/qubes-rpc/` inside `full` rootfs: `qubes.USBAttach` and `qubes.SetAudioVM` (dom0-authorized only). |
| `usbproxy` | `59eed8958e4a891cb1003b94957707ebbee62592` (both branches) | `/etc/qubes-rpc/qubes.USBAttach`, `/usr/lib/qubes/usb-import` (`full` rootfs only; `usb-export` is **not** installed in stubdom) | `qubes.USBAttach` reads `<backend_vm> <port_id>` from dom0 (`core3ext.py:725`). `usb-import` allow-lists `untrusted_speed` (`1.5`, `12`, `480`, `53.3-480`, `5000`, `10000`) and bounds-checks `untrusted_devid` (`0 <= devid < 4294967296`) in shell integer comparison before writing to `vhci_hcd/attach` (the subsequent kernel `vhci_hcd` USB/IP parser issue is `EXP-U31-02`). |
| `pulseaudio/gui-agent` | `02c85aba6f2353fb12dad70b7304ed73807c7267` (both branches) | `module-vchan-sink.so` loaded into PulseAudio `14.2` (`full` rootfs only) | Peer `domid` set by dom0 (`-qubes-audio:audiovm_xid=<id>` or `qubes.SetAudioVM`). `libvchan_server_init(u->domid, 4713, 128, 8192)` and `(u->domid, 4714, 8192, 128)`. Reads from `rec_ctrl` (`process_source_data`) are bounded strictly to `pa_memblock_get_length(memblock) - index` (`16 KiB` `VCHAN_BUF`) when running and `sizeof(buf)` (`2048` bytes) when corked; no untrusted length header is parsed. |
