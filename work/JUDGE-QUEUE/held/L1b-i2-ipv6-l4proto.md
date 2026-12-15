# Held: L1b-i2-ipv6-l4proto (judge lane JQ6-L1b, 12 Dec 2026)

Verdict: **held, do not open**. Already submitted.

- The same one-line fix (`ip6 nexthdr` -> `meta l4proto`, plus the test_003 expectation) is open as
  https://github.com/QubesOS/qubes-core-agent-linux/pull/714
  "firewall: match IPv6 protocol with meta l4proto [bug:low]", opened by lane JQ5-B2B at 2026-12-12T15:26:39Z,
  head `0392af3d18f251f41b12b4a0ad4bf0bc27465ed8` (signed). State checked live: open.
- Opening L1b's kit (unsigned `e76a512`) would be a duplicate PR.
- L1b's independent evidence stays useful for #714 if a reviewer asks: live bare-metal before/after plus an `nft`
  syntax check on Debian 12/13 and Fedora 41/42 nft versions, in the tracker proof at `9a2d096a`:
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9a2d096a0c060caea4774f7903480d92276a06fe/proofs/QubesOS__qubes-core-agent-linux__ipv6-meta-l4proto/README.md
- Advisory 24 correction (needs CAP_NET_RAW, i.e. root in the qube) was already applied by JQ5-B2B (tracker `65862d6`).

Unblock: nothing to unblock. If #714 gets review questions, answer there (after the 1-day wait of rule 7e), citing the proof above.
