# Council RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545, round 3 (prose, mirage/mirage-tcpip), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 29 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Don't run another round: this was round 3, so hold the item for the orchestrator with the reader's gaps.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545/round-3/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "These packets should be dropped like other malformed input, not raised out of `Ipv6.input`." WITH "The stack should drop them like other malformed input."
- REPLACE "a hop-by-hop header whose length field runs past the end of the packet" WITH "a hop-by-hop header whose declared length exceeds the remaining packet size"
- REPLACE "a router advertisement with an NDP option whose length byte is 0" WITH "a router advertisement with a zero-length NDP option"
- REPLACE "a neighbor solicitation with an NDP option length past the end of the packet" WITH "a neighbor solicitation with an NDP option extending past the packet"
- REPLACE "A dune harness compiles the unchanged IPv6 and checksum code from main, builds each packet with a valid ICMPv6 checksum where applicable, and calls `Ndpv6.handle` on a fresh context." WITH "A dune harness compiles main's unchanged IPv6 and checksum code and calls `Ndpv6.handle` with a fresh context per packet. ICMPv6 checksums are valid where applicable."
- REPLACE "`Ndpv6.handle` still queues a reply to a valid echo request to the link-local address." WITH "A valid echo request to the link-local address queues a reply."
- REPLACE "so each such packet probably produces one error log line." WITH "so each packet likely logs one error."
- REPLACE "I did not look at other drivers." WITH "I didn't check other drivers."

### Reader

1. The IPv6 stack raises an exception instead of dropping certain malformed packets. A harness reproduces the problem in `Ndpv6.handle`, but the effect on a running unikernel hasn't been tested.

2. IPv6-enabled unikernels receiving these packets pass an `Invalid_argument` exception back to the network driver. The Xen driver likely logs an error for each packet. The effect on other drivers is unknown.

3. Not stated. This is a bug report, with no proposed patch.

4. Not stated. The expected behavior is to drop malformed packets consistently with the rest of the stack.

5. I'd check whether all six cases are covered by regression tests, whether valid packets still work, and whether the receive loop continues processing traffic after a malformed packet.

6. I skimmed these sentences:
   - “Any such packet reaching an IPv6-enabled unikernel's interface triggers this.”
   - “I checked main at 6147c0c, not older releases.”
   - “Written with AI assistance: AI models found the bug, wrote and ran the harness and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Harness output on main” to check the exceptions and the valid echo request result.
