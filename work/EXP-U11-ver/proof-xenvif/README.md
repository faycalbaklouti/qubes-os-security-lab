# Xen Windows PV `xenvif`: `ReceiverRingProcessLargePacket()` GSO header and length validation

`ReceiverRingProcessLargePacket()` in `src/xenvif/receiver.c` segments a received packet whenever the backend attaches `XEN_NETIF_EXTRA_TYPE_GSO` (`MaximumSegmentSize != 0`). It derives the TCP payload length `Length` by subtracting the parsed IP and TCP header sizes from the IP header length field, without checking that IP and TCP headers were parsed or that the IP header length covers those headers.

Because `ParsePacket()` only rejects IP length fields larger than the received frame data and still succeeds on non-IP, non-TCP, or fragmented packets:

1. An IP length smaller than the parsed headers wraps the unsigned `ULONG` subtraction close to 4 GiB. With Large Receive Offload enabled (the default in `xennet.inf`), `__ReceiverRingBuildSegment()` passes one extra TCP segment of up to 65,535 unwritten page bytes towards NDIS. With Large Receive Offload disabled, the `while (Length > 0)` loop keeps allocating packet and page objects from `Ring->PacketCache` until allocation fails.
2. A non-IP, non-TCP, or fragmented frame marked as GSO bypasses the `ASSERT`s in release builds (and hits `ASSERT` on untrusted backend input in checked builds), reading and modifying header offsets at byte 0 of the frame buffer.
3. A GSO-marked frame whose IP length equals the headers (`Length == 0`), or is smaller than the received frame payload (`0 < Length < Payload.Length`) when `Length` reaches zero after segmentation, discards `Packet` in the `else` branch without returning the detached `Payload.Mdl` chain to `Ring->PacketCache`, leaking one or more packet-cache objects per frame even with default Large Receive Offload settings.

## Tested versions

- Upstream `xenbits.xen.org/git-http/pvdrivers/win/xenvif.git` `master` at `c042e3b5beb149ab176bfffe785321388632540f` (26 Oct 2026).
- Qubes OS `qubes-vmm-xen-windows-pvdrivers` `v4.2.1` pin `94853a036fb318fb1eec481ac3fb9d01d0a90cdf` (shipped in `qubes-windows-tools-4.3.0-1.fc41` as `xenvif` `<public-ip>`).
- Compiler and sanitizers: `gcc 13.3.0` (`-Wall -Wextra -Werror -fsanitize=address,undefined`, both release `ASSERT` semantics and checked `DBG=1` `ASSERT` semantics) and `x86_64-w64-mingw32-gcc 13-win32` (`-Wall -Wextra -Werror`) against the verbatim `ReceiverRingProcessPacket`, `ParsePacket`, and `Checksum*` functions extracted from `xenvif`.

## Before / after summary

| Scenario | Unpatched `c042e3b` / `94853a0` | With patch |
|---|---|---|
| LRO on (default), IPv4 total length `0` or `20`, GSO `1448` / `65535` | Queues 2 packets with up to 65,535 unwritten bytes | Dropped (`PACKETS_DROPPED = 1`), 0 packets queued, 0 leaked |
| LRO off, IPv4 total length `20` or IPv6 payload length `0`, GSO `1448` | Exhausts 20,000-entry packet cache in one frame | Dropped (`PACKETS_DROPPED = 1`), peak 2 allocations, 0 leaked |
| GSO flag set on UDP frame (`Info->TcpHeader.Length == 0`) | Corrupts offset 0 in release build; hits `ASSERT` in checked build | Dropped (`PACKETS_DROPPED = 1`) in both release and checked builds |
| LRO on (default), IPv4 total length `40` (0 TCP payload) + 100 trailing bytes | Silently drops header packet and leaks `Payload.Mdl` (`live = 1`) | Dropped (`PACKETS_DROPPED = 1`), `Payload.Mdl` freed (`live = 0`) |
| Trailing frame bytes after valid GSO payload (`Length < Payload.Length`) | Leaks `Payload.Mdl` (`live = 3, expected = 2`) when `Length` reaches 0 | Segments valid payload and frees trailing `Payload.Mdl` (`0` leaked) |
| Valid IPv4/IPv6 GSO (LRO on and LRO off) + plain TCP/UDP (6 cases) | Passes all 6 cases, 0 unwritten bytes, 0 leaked | Passes all 6 cases identically, 0 unwritten bytes, 0 leaked |

## Scope and limitations

This verification runs the verbatim C functions from `src/xenvif/receiver.c`, `src/xenvif/parse.c`, and `src/xenvif/checksum.c` against the driver headers with mocked `XENBUS_CACHE`, MAC filter, and statistics callbacks. It was not run as a compiled `xenvif.sys` kernel binary inside a Windows guest attached to a modified `xen-netback`. Under normal networking, an uncompromised Linux `xen-netback` does not emit GSO extra info on non-TCP or truncated-IP frames; triggering this requires a malicious or buggy network backend (in Qubes OS, a compromised NetVM serving an opt-in Windows qube with PV network drivers installed).

## Files

- `0001-xenvif-Validate-GSO-packet-headers-and-length-before.patch`: `[RFC PATCH]` against upstream `xenvif` `master` (`c042e3b`).
- `0001-qubes-pin-94853a0-xenvif-Validate-GSO-packet-headers.patch`: same fix cherry-picked onto Qubes pin `94853a0`.
- `run_verify.log`: build and 83-run test matrix summary across `pre-upstream`, `post-upstream` (release and `DBG=1`), and `pre/post-qubes-pin`.
- `cases-before-after.log`: verbatim per-case output before and after the patch.
