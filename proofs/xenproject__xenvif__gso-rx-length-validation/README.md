# Windows PV `xenvif`: GSO frames from a malicious backend make the driver queue packets with unwritten bytes

A malicious or buggy network backend can send frames marked as GSO that the Windows PV network driver segments without checking their headers. In Qubes OS that backend is a compromised net qube serving an opt-in Windows qube with the PV network drivers installed. With Large Receive Offload on (the default), one such frame queues a TCP segment with up to 65,535 unwritten bytes towards NDIS. With it off, one frame exhausts the driver's packet cache, and some frames leak packet-cache objects even with the defaults. The patch drops these frames.

The tests ran the driver's own receive, parse and checksum functions, extracted verbatim, under ASan/UBSan, without loading `xenvif.sys` in a Windows guest. The NDIS handoff is inferred from the code.

The patch went to win-pv-devel as an `[RFC PATCH]` on 12 Dec 2026, with Cc to Owen Smith, Tu Dinh and Cesaire Mounah. On 16 Dec Tu Dinh (Vates) answered there: "This is being fixed via a separate series." [His xenvif series of 11 December](https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00046.html) includes "receiver: Validate GSO packets before segmenting them". It is not applied to `xenvif` yet ([upstream status, 18 Dec](../../advisories/UPSTREAM-STATUS.md)).

## Before and after

| Scenario | Unpatched | Patched |
|---|---|---|
| 1. LRO on, IP length too short | unwritten bytes queued | dropped |
| 2. LRO off, IP length too short | packet cache exhausted | dropped |
| 3. GSO flag on a UDP frame | offset 0 corrupted, or `ASSERT` | dropped |
| 4. LRO on, no TCP payload, trailing bytes | MDL leaked | dropped, MDL freed |
| 5. trailing bytes after a valid GSO payload | MDL leaked | segmented, MDL freed |
| 6. valid GSO and plain TCP/UDP, 6 cases | all pass | all pass |

Unpatched means upstream `c042e3b` and the Qubes pin `94853a0`.

1. LRO on, IPv4 total length `0` or `20`, GSO `1448` / `65535`. Unpatched: queues 2 packets with up to 65,535 unwritten bytes. Patched: dropped (`PACKETS_DROPPED = 1`), 0 packets queued, 0 leaked.
2. LRO off, IPv4 total length `20` or IPv6 payload length `0`, GSO `1448`. Unpatched: exhausts the 20,000-entry packet cache in one frame. Patched: dropped (`PACKETS_DROPPED = 1`), peak 2 allocations, 0 leaked.
3. GSO flag set on a UDP frame (`Info->TcpHeader.Length == 0`). Unpatched: corrupts offset 0 in the release build, and hits `ASSERT` in the checked build. Patched: dropped (`PACKETS_DROPPED = 1`) in both release and checked builds.
4. LRO on, IPv4 total length `40` (0 TCP payload) + 100 trailing bytes. Unpatched: silently drops the header packet and leaks `Payload.Mdl` (`live = 1`). Patched: dropped (`PACKETS_DROPPED = 1`), `Payload.Mdl` freed (`live = 0`).
5. Trailing frame bytes after a valid GSO payload (`Length < Payload.Length`). Unpatched: leaks `Payload.Mdl` (`live = 3, expected = 2`) when `Length` reaches 0. Patched: segments the valid payload and frees the trailing `Payload.Mdl` (`0` leaked).
6. Valid IPv4/IPv6 GSO (LRO on and LRO off) + plain TCP/UDP (6 cases). Both builds pass all 6: 0 unwritten bytes, 0 leaked.

[`run_verify.log`](run_verify.log) has the build and the 83-run test matrix summary across `pre-upstream`, `post-upstream` (release and `DBG=1`) and `pre/post-qubes-pin`. [`cases-before-after.log`](cases-before-after.log) gives each case's verbatim before-and-after output.

## The bug

`ReceiverRingProcessLargePacket()` in `src/xenvif/receiver.c` segments a received packet whenever the backend attaches `XEN_NETIF_EXTRA_TYPE_GSO` (`MaximumSegmentSize != 0`). It derives the TCP payload length `Length` by subtracting the parsed IP and TCP header sizes from the IP header length field. It doesn't check that the IP and TCP headers were parsed, or that the IP header length covers those headers.

`ParsePacket()` only rejects IP length fields larger than the received frame data, and it still succeeds on non-IP, non-TCP or fragmented packets. So:

1. An IP length smaller than the parsed headers wraps the unsigned `ULONG` subtraction close to 4 GiB. With Large Receive Offload enabled (the default in `xennet.inf`), `__ReceiverRingBuildSegment()` passes one extra TCP segment of up to 65,535 unwritten page bytes towards NDIS. With Large Receive Offload disabled, the `while (Length > 0)` loop keeps allocating packet and page objects from `Ring->PacketCache` until allocation fails.
2. A non-IP, non-TCP or fragmented frame marked as GSO bypasses the `ASSERT`s in release builds, and hits an `ASSERT` on untrusted backend input in checked builds. It reads and modifies header offsets at byte 0 of the frame buffer.
3. A GSO-marked frame whose IP length equals the headers (`Length == 0`), or is smaller than the received frame payload (`0 < Length < Payload.Length`) when `Length` reaches zero after segmentation, discards `Packet` in the `else` branch without returning the detached `Payload.Mdl` chain to `Ring->PacketCache`. That leaks one or more packet-cache objects per frame, even with default Large Receive Offload settings.

## Tested versions

- Upstream `xenbits.xen.org/git-http/pvdrivers/win/xenvif.git` `master` at `c042e3b5beb149ab176bfffe785321388632540f` (26 Oct 2026).
- Qubes OS `qubes-vmm-xen-windows-pvdrivers` `v4.2.1` pin `94853a036fb318fb1eec481ac3fb9d01d0a90cdf`, shipped in `qubes-windows-tools-4.3.0-1.fc41` as `xenvif` version `9.1.0.0`.
- Compilers and sanitizers: `gcc 13.3.0` (`-Wall -Wextra -Werror -fsanitize=address,undefined`, with both the release `ASSERT` semantics and the checked `DBG=1` `ASSERT` semantics) and `x86_64-w64-mingw32-gcc 13-win32` (`-Wall -Wextra -Werror`), against the verbatim `ReceiverRingProcessPacket`, `ParsePacket` and `Checksum*` functions extracted from `xenvif`.

## Scope and limitations

This verification runs the verbatim C functions from `src/xenvif/receiver.c`, `src/xenvif/parse.c` and `src/xenvif/checksum.c` against the driver headers, with mocked `XENBUS_CACHE`, MAC filter and statistics callbacks. It was not run as a compiled `xenvif.sys` kernel binary inside a Windows guest attached to a modified `xen-netback`.

An uncompromised Linux `xen-netback` normally sends no GSO extra info on non-TCP or truncated-IP frames. Triggering this requires a malicious or buggy backend.

## Files

- `0001-xenvif-Validate-GSO-packet-headers-and-length-before.patch`: the `[RFC PATCH]` against upstream `xenvif` `master` (`c042e3b`).
- `0001-qubes-pin-94853a0-xenvif-Validate-GSO-packet-headers.patch`: the same fix cherry-picked onto the Qubes pin `94853a0`.
- `run_verify.log`: the build and the 83-run test matrix summary.
- `cases-before-after.log`: the verbatim per-case output before and after the patch.

Models used: finding and patch by Claude Fable 5.2, verification by Gemini 4 Carbon, page text rewritten on 18 Dec by Claude Opus 5.5 with text review by GPT 6.3 Astra.

Written with AI assistance.
