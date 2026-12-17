# finding-01: xenvif trusts the IP length field of a packet the backend marks as GSO

Status: confirmed in a source-bound harness only. Not run in Windows. Needs the adversarial verifier lane before anything is posted.

## What breaks

The Windows PV network driver (`xenvif.sys`) splits a large TCP packet into segments when the backend attaches GSO extra info to it. It works out how many payload bytes to split from the length field in the packet's IP header and never compares that with the data it really received. A backend that sends a small frame whose IP header claims a length smaller than its own headers makes the subtraction wrap to almost 4 GiB.

What happens next depends on one setting of the Xen network adapter:

| "Large Receive Offload" in the adapter properties | Result of one such frame (harness) |
|---|---|
| Enabled (the default in `xennet.inf`) | One extra TCP segment of up to 65535 bytes that the driver never wrote is passed up to Windows. No loop. |
| Disabled (by the user, or `ReceiverAllowGsoPackets=0`) | The driver keeps building segments until its packet cache is empty: one page and one packet structure per segment, all inside a DPC. |

The same path is also taken for a GSO-marked packet in which no TCP header was parsed (the checks are `ASSERT`s, which free builds compile out).

## Who can trigger it

Only the network backend of the Windows qube, so a compromised NetVM (`sys-firewall`, `sys-net`, a VPN qube). A normal Linux netback does not produce such packets: the Linux IP stack drops packets whose total length is smaller than the header and trims them to that length before forwarding, and netback only adds GSO info to TCP. I did not find a way for a remote network peer or another AppVM to get such a frame through an honest NetVM.

Affected setup: a Windows qube with Qubes Windows Tools and the optional "Xen PV network drivers" feature, attached to a NetVM. QWT is opt-in. On the test qube (QWT 4.3.0-1, no NetVM) `xenvif.inf` and `xennet.inf` <public-ip> are staged in the driver store (`live/t3-drivers.log`), so they bind when a NetVM is attached.

## Impact, stated carefully

- Default settings: no memory-safety violation and no loop was observed. The extra segment contains whatever was in recycled receive pages, which is data the same backend delivered earlier, so I see no disclosure to the attacker. The backend can already inject arbitrary packets. Practical impact: none demonstrated.
- Large Receive Offload disabled: one frame consumes the receive packet cache (the harness stops it at 20000 packets; the driver has no such stop short of allocation failure) and passes thousands of bogus segments to NDIS from a DPC. I expect a hang or a bug check of the Windows qube, but that was not observed on Windows.
- Same attacker and boundary as the known `ReceiverRingPoll` items (`PV-F1`, advisory 40). This is a different function that those patches do not touch (`grep` of `08-xenproject-xenvif-ring-response-bounds.diff` and `pvdrivers-xenvif.patch`: no change in `ReceiverRingProcessLargePacket`).

Suggested rating: low (hardening against a compromised backend; DoS only in a non-default configuration; opt-in component). Suggested title suffix if it goes upstream: `[bug:low]`.

## Where

`src/xenvif/receiver.c`, upstream master `c042e3b` (same code in the revision Qubes pins, `94853a0`):

- `ReceiverRingProcessLargePacket`, lines 979-1004: `Length = PacketLength - TcpOptions - TcpHeader - IpOptions - IpHeader` (IPv4) or `PayloadLength - ...` (IPv6), unsigned, no lower bound.
- lines 1006-1030: `while (Length > 0)`; the loop ends after one segment only when `Offload` is set.
- `__ReceiverRingBuildSegment`, line 874: `(VOID) ReceiverRingPullup(...)`; the pull-up fails when the payload has run out, the result is ignored and `Mdl->ByteCount += Length` still happens.
- `ParsePacket` (`parse.c` 210-212, 327-329) only rejects a length field larger than the data.

## Proof

`poc/run.sh` extracts `ReceiverRingProcessPacket` and everything it calls from `receiver.c`, `parse.c` and `checksum.c` at the tested revision, builds them with `gcc -fsanitize=address,undefined -Werror` against the driver's own packet headers, and feeds one frame per case. The object cache, MAC filter and statistics are mocked; free-build `ASSERT` semantics. Run on the build host, Ubuntu 24.04, gcc 13.3.0.

```
pre:  case lro-on-ipv4-total-length-0-gso-65535: LRO on (default); frame 154 bytes (54 headers + 100 payload), IPv4 header says total length 0, backend GSO size 65535
pre:    passed towards NDIS: 2 packets carrying 65635 payload bytes (65535 of them never written by the driver)
pre:    result: FAIL
pre:  case lro-off-ipv4-total-length-20: LRO off; frame 154 bytes (54 headers + 100 payload), IPv4 header says total length 20, backend GSO size 1448
pre:    passed towards NDIS: 9999 packets carrying 14478552 payload bytes (14478552 of them never written by the driver)
pre:    packet allocator: peak 20000 of 20000, refused 1; dropped 1, frontend errors 0
pre:    result: FAIL
post: case lro-off-ipv4-total-length-20: LRO off; frame 154 bytes (54 headers + 100 payload), IPv4 header says total length 20, backend GSO size 1448
post:   passed towards NDIS: 0 packets carrying 0 payload bytes (0 of them never written by the driver)
post:   packet allocator: peak 2 of 20000, refused 0; dropped 1, frontend errors 0
post:   result: PASS
```

Full output: `poc/run.log` (7 malformed cases fail before and pass after, 6 regression cases pass on both, for upstream master and for the Qubes pin; 52 results, all as expected).

Not covered: a run of `xenvif.sys` in Windows with a modified netback; the 32-bit build; the real NDIS behaviour when it gets the bogus segments. `-fno-sanitize=shift` is set because the C `AccumulateChecksum` (unused on x64) trips UBSan on `1 << 31` in every case, including valid traffic.

## Fix

`patch/0001-receiver-Validate-the-length-of-GSO-packets-before-s.patch` (10 lines, against upstream master; applies to the Qubes pin as well): drop a GSO packet unless IP and TCP headers were parsed, and unless the payload length derived from the IP header is covered by the data received. It reuses the function's existing `fail1` path, which frees the payload and counts the packet as dropped.

This is Xen Project code, so it would go to `win-pv-devel` as an `[RFC PATCH]` without `Signed-off-by`, not to a QubesOS repository.

## Duplicate check

- Tracker (`advisories/`, `patches/`, `proofs/`, `docs/`): `ReceiverRingProcessLargePacket`, `__ReceiverRingBuildSegment` and `PacketLength` appear in no advisory or patch; advisory 40 covers `ReceiverRingPoll` and `TransmitterRingPoll` only.
- Upstream xenvif log from the Qubes pin to master: no commit touches this logic.
- Web search for the function names and a 2026 win-pv-devel patch: nothing found. GitHub issue search `repo:QubesOS/qubes-issues xenvif GSO`: only issue 11041 (slow inter-VM networking), unrelated.
