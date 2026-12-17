# Lead: MiniOS legacy stubdomain DHCP/lwIP out-of-bounds stack read and leak

Plausible severity: MEDIUM (opt-in legacy MiniOS stubdomain; guest-to-stubdomain memory disclosure and OOB read).

## Code reference

- Repository: `QubesOS/qubes-vmm-xen-stubdom-legacy` (commit `63ae2dadc418`)
- `stubdom-dhcp/dhcpserver.c`: `recv_from_lwip()` (lines 69-144), `process_dhcp_msg()` (lines 175-294), `dhcp_get_option_ptr()` (lines 297-361)
- `stubdom-dhcp/net_lwip.c`: `lwip_receive()` (lines 76-156), `low_level_output()` (line 200)

## Data path from the other qube

An HVM qube configured with the legacy MiniOS stubdomain sends Ethernet frames through its emulated NIC into `lwip_receive()` in the stubdomain (`net_lwip.c:76`). UDP packets addressed to port 67 reach `recv_from_lwip()` (`dhcpserver.c:69`), which copies up to `sizeof(struct dhcp_msg)` bytes into an uninitialized stack struct `struct dhcp_msg msg` (line 72, 89) and calls `process_dhcp_msg(&msg, &nSize)` (line 118). `process_dhcp_msg()` calls `dhcp_get_option_ptr()` to locate DHCP options (`DHCP_OPTION_MESSAGE_TYPE`, `DHCP_OPTION_REQUESTED_IP`, `DHCP_OPTION_SERVER_ID`) and then copies the reply `msg` back to the guest over UDP (`udp_sendto`, line 136).

Two defects sit directly on this guest-input path:

1. `dhcp_get_option_ptr()` checks only `offset < DHCP_OPTIONS_LEN` (96 bytes) at loop entry (line 305) and returns `&options[offset]` without verifying that the option length byte and payload bytes stay inside `msg->options[96]` (or `field_len` for overloaded `file`/`sname` at lines 347-358). Callers immediately dereference past `p`:
   - `process_dhcp_msg()` line 190 reads `*(p + 2)` (`DHCP_OPTION_MESSAGE_TYPE`).
   - Line 212 executes `msg->ciaddr = *(struct ip_addr *)(p + 2)` (`DHCP_OPTION_REQUESTED_IP`), reading 4 bytes past `msg` on the stubdomain stack when the option byte is placed at `options[94]` or `options[95]`, and placing those 4 bytes into `msg->ciaddr`, which is sent back to the guest in the `DHCP_OFFER` reply (line 134).
   - Lines 237 and 245 read `*(uint32_t *)(p + 2)` (`DHCP_OPTION_SERVER_ID`, `DHCP_OPTION_REQUESTED_IP`) out of bounds.
   - Inside `dhcp_get_option_ptr()`, line 311-312 (`DHCP_OPTION_OVERLOAD` at `options[94..95]`) reads `options[offset++]` past index 95, and lines 322-324 (`offset++; offset += 1 + options[offset];`) read `options[96]` when an unknown option code sits at `options[95]`.
   - `DHCP_OPTION_PAD` (`0x00`) is not handled as a 1-byte option, so a pad byte consumes the next byte as its length field.
2. In `net_lwip.c:76-133`, `lwip_receive()` allocates a `pbuf` of `size` bytes and reads `ethhdr->type` (line 115) without verifying `size >= sizeof(struct eth_hdr)` (14 bytes), then calls `pbuf_header(p, -(int16_t)sizeof(struct eth_hdr))` (line 128) without checking its return value before passing `p` to `ip_input()`.

## Threat-model placement

- Attacker and control: a compromised HVM qube controlling raw Ethernet/UDP frames sent on its emulated NIC.
- Boundary crossed: HVM guest -> MiniOS device-model stubdomain (`stubdom-legacy`).
- Precondition: the HVM qube must use the legacy MiniOS stubdomain (`qubes-vmm-xen-stubdom-legacy`) with `-net lwip` DHCP enabled. Default Qubes OS 4.3 HVM qubes use the Linux stubdomain (`qubes-vmm-xen-stubdom-linux`), so default installs are unaffected.

## Minimal reproduction idea

Build `dhcpserver.c` in a standalone ASan/UBSan test harness stubbing lwIP `pbuf`/`udp_sendto` (or capture the `DHCP_OFFER` reply from a legacy MiniOS stubdomain). Feed `recv_from_lwip()` a minimal `sizeof(struct dhcp_msg)` BOOTREQUEST packet with `DHCP_MAGIC_COOKIE`, `DHCP_OPTION_MESSAGE_TYPE = DHCP_DISCOVER`, and `DHCP_OPTION_REQUESTED_IP` (`0x32`) placed at `options[95]`. Under ASan, `process_dhcp_msg()` line 212 reports a 4-byte stack-buffer-overflow read; without ASan, the returned `DHCP_OFFER` packet's `ciaddr` field contains 4 stack bytes from beyond `msg`. For `net_lwip.c`, pass a 4-byte frame (`size = 4`) to `lwip_receive()` under ASan to observe the OOB read of `ethhdr->type`.
