# Council RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545, round 2 (prose, mirage/mirage-tcpip), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 1 | not stated: 3 | 38 s |

RESULT: blocking (1 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. The reader could not restate what goes wrong or what the change does: rewrite the lead and run the next round.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545/round-2/cut-body.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "`Ndpv6.handle` fails with `Invalid_argument` from a Cstruct bounds check on six kinds of truncated or malformed IPv6/ICMPv6 packets." WITH "A Cstruct bounds check in `Ndpv6.handle` raises `Invalid_argument` on six kinds of truncated or malformed IPv6/ICMPv6 packets."
- REPLACE "so the exception goes to whatever runs the network driver's receive callback." WITH "so the exception reaches the caller of the network driver's receive callback."
- REPLACE "A unikernel with the IPv6 stack enabled hits this whenever such a packet arrives on its interface." WITH "Any such packet reaching an IPv6-enabled unikernel's interface triggers this."
- REPLACE "The packets that raise:" WITH "Failing cases:"
- REPLACE "I observed this with a small dune harness. It compiles the IPv6 and checksum code from main unchanged, builds each packet with a correct ICMPv6 checksum where it has one, and calls `Ndpv6.handle` on a fresh context." WITH "A dune harness compiles the unchanged IPv6 and checksum code from main, builds each packet with a valid ICMPv6 checksum where applicable, and calls `Ndpv6.handle` on a fresh context."
- REPLACE "A valid echo request to the link-local address is still handled and its reply queued." WITH "The stack queued a reply to a valid echo request to the link-local address."
- REPLACE "I did not run anything in a unikernel or on Xen." WITH "I didn't test in a unikernel or on Xen."
- REPLACE "From reading the source only," WITH "From source alone,"
- REPLACE "so there it probably costs one error log line per such packet." WITH "so each such packet probably produces one error log line."
- REPLACE "I would expect these packets to be dropped like other bad input rather than raised out of `Ipv6.input`." WITH "I expect `Ipv6.input` to drop these packets like other bad input."
- REPLACE "This is main at 6147c0c. I did not check older releases." WITH "I checked main at 6147c0c, not older releases."

### Reader

1. The IPv6 stack raises `Invalid_argument` instead of dropping certain malformed packets. A harness reproduces the exception in `Ndpv6.handle`, and the report traces how it reaches the network driver.

2. IPv6-enabled unikernels can receive packets that cause their receive callback to raise. On mirage-net-xen 2.1.9, the driver probably logs an error for each packet. The report doesn't establish what happens on other drivers or demonstrate a unikernel crash.

3. Not stated. This is a bug report. The expected behavior is to drop malformed packets.

4. Not stated.

5. I'd check whether all six cases reach `Ndpv6.handle` through `Ipv6.input` and whether the driver behaves as predicted. For a fix, I'd want regression tests covering each case and valid packets of the same kinds.

6. I would have skimmed these sentences:
   - “I know of no workaround in mirage-tcpip itself.”
   - “Written with AI assistance: AI models found the bug, wrote and ran the harness and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section. I'd open “Harness output on main” to see which exception each case raises and confirm the valid echo request succeeds.
