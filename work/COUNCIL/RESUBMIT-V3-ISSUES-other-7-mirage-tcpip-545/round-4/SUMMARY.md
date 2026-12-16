# Council RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545, round 4 (issue, mirage/mirage-tcpip), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: ai-gateway/gemini/gemini-4-neon | 4 cuts applied, 0 not found | - | - | 245 s |
| reader body.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 158 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-7-mirage-tcpip-545/round-4/cut-body.md` (4 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Cstruct "
- DELETE "The stack should drop them like other malformed input."
- DELETE "unchanged "
- DELETE "A valid echo request to the link-local address queues a reply."

### Reader

1. This is a bug report against `mirage-tcpip`'s IPv6 parser (`Ndpv6.handle`), which raises `Invalid_argument` on several malformed or truncated IPv6 extension headers, ICMPv6 messages, and NDP options instead of dropping them. Because `Ipv6.input` does not catch exceptions from `Ndpv6.handle`, those uncaught bounds errors escape to the network driver's receive callback. The report lists six failing packet shapes reproduced with an out-of-tree dune harness against `main` (`6147c0c`), without proposing a fix or testing in a live unikernel.

2. Today, `Ndpv6.handle` raises `Invalid_argument` instead of dropping the packet on six kinds of malformed or truncated IPv6/ICMPv6 input (an IPv6 packet with next header 0 and an empty payload, a hop-by-hop header whose declared length exceeds the remaining packet, a destination options header ending in a PadN option truncated after its type byte, a router advertisement with a zero-length NDP option, a neighbor solicitation with an NDP option extending past the packet, and a 4-byte ICMPv6 echo request or 8-byte router advertisement, with valid ICMPv6 checksums where applicable). Because `Ipv6.input` calls `Ndpv6.handle` without an exception handler, the exception reaches the caller of the network driver's receive callback. This affects any IPv6-enabled Mirage unikernel whose interface receives one of those packets, though the text only inspects `mirage-net-xen` 2.1.9 source (where `Lwt.catch` around the callback likely turns each packet into a logged error) and explicitly neither tests in a unikernel/Xen nor checks what other network drivers do.

3. Not stated (this is an issue report with no proposed change or patch).

4. Not stated.

5. There is nothing to merge yet since no fix is included. Before accepting a patch for this issue, I would check or ask about:
- Whether the reporter intends to submit a fix or only file the bug, and ensure any fix adds proper bounds checks inside `Ndpv6.Parser` (returning `Drop`, matching how `Ipv4_packet.Unmarshal` handles malformed input) rather than wrapping `Ndpv6.handle` in a catch-all exception handler in `Ipv6.input`.
- Adjacent unchecked reads in `src/ipv6/ndpv6.ml` beyond the six listed cases: `parse_options` on empty or 1-byte destination options headers, truncated unknown options, and option lengths overshooting `oend`; `parse_options1` rejecting zero-length NDP options by discarding the whole packet per RFC 4861 without introducing infinite recursion, and checking whether `Ipaddr.Prefix.make` can raise on out-of-range prefix lengths from `Opt_prefix`; and `parse_icmp` on 0-byte or 1-byte ICMPv6 payloads (including error types calling `get_code`) as well as truncated NS, NA, and Redirect packets.
- Real-world impact across network drivers and startup paths: `Ipv6.input` raises synchronously before returning an Lwt promise, so drivers that do not catch callback exceptions the way `mirage-net-xen` does—or `Ipv6.connect`'s `Lwt.pick` listener during DAD—may abort the listening loop or unikernel rather than just logging.
- Reachability preconditions in `Parser.packet` when triaging severity: packets are already dropped unless the destination is a local or multicast address (and source is non-multicast), and NDP types require hop limit 255, whereas extension headers and echo requests can arrive from off-link.
- Regression tests added directly to `mirage-tcpip`'s own test suite, since the disclosure notes nothing was checked by hand and the reproducer currently lives only in an external repository.

6. Sentences I skimmed or would have skipped:
- "Any such packet reaching an IPv6-enabled unikernel's interface triggers this." (Redundant after the preceding sentence and slightly imprecise given `Parser.packet`'s destination and hop-limit checks.)
- "A dune harness compiles main's IPv6 and checksum code and calls `Ndpv6.handle` with a fresh context per packet." (Setup detail for an external harness; for a pure parser function, only the failing inputs or an in-repo test matter.)
- "I checked main at 6147c0c, not older releases." (Commit `6147c0c` was already linked in the first paragraph, and checking older releases isn't expected for a report against `main`.)
- "The harness (`ndpv6-harness/`) and the full log are in the `ndpv6-*` files at https://github.com/faycalbaklouti/qubes-os-security-lab/blob/714d2dbd0b3e6f7779bdd43cdb80812e223c4570/proofs/mirage__mirage-net-xen__ring-and-ndpv6/README.md." (External tracker filenames and a `mirage-net-xen`-named path I would skip on a first pass since `ndpv6.ml` makes all six bugs obvious by inspection.)

7. There is no "Testing and verification" section in this text; the testing notes are in the visible body and the only collapsed section is "Harness output on main". I would probably not open "Harness output on main" on a first read, because opening `src/ipv6/ndpv6.ml` directly confirms all six missing bounds checks in under a minute and an external harness log does not test a live unikernel or `mirage-tcpip`'s own test suite. I would only expand it if I wanted the exact exception messages or raw packet inputs to turn into local unit tests.
