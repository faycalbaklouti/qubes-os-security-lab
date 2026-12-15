# qubes-issues#11375 and #11376: IPv6 filtering and DNS changes in network namespaces, with and without the fixes

With IPv6 turned off, the main branch answered unsolicited ping6 from the uplink and from a tunnel peer. With the fix for [QubesOS/qubes-issues#11375](https://github.com/QubesOS/qubes-issues/issues/11375) neither got a reply. After a DNS change, `main` kept sending the queries of an open socket to the old resolver. With the fix for [QubesOS/qubes-issues#11376](https://github.com/QubesOS/qubes-issues/issues/11376) both queries after the change got their answers from the new resolver, and after a change to `drop` none got through.

Both tests ran the `qubes-iptables` and `qubes-setup-dnat-to-ns` scripts and the nft rule sets of qubes-core-agent-linux with real nft and conntrack, in Linux network namespaces instead of a qube. The run of both pull requests on Qubes OS 4.3.2 on physical hardware is in [trace 66](../../traces/66-baremetal-open-prs-live-verify-2026-12-12.txt), sections 2 and 3 of its run report.

Pull requests: [QubesOS/qubes-core-agent-linux#710](https://github.com/QubesOS/qubes-core-agent-linux/pull/710) fixes #11375, and [QubesOS/qubes-core-agent-linux#711](https://github.com/QubesOS/qubes-core-agent-linux/pull/711) fixes #11376.

## Result

The results are from [`netns-packet-test.log`](netns-packet-test.log). Each check ran on `main` 573c5c05 and on the fix, and the log ends each part with `PRE-FIX FAIL -> POST-FIX PASS CONFIRMED`.

### IPv6 turned off (#710)

| Check | `main` | With the fix |
|---|---|---|
| Unsolicited ping6 from the uplink | answered | dropped, 0 received |
| Unsolicited ping6 from a tunnel peer | answered | not answered |
| `ip6 qbs-filter` table | absent | loaded |

On both, a custom rule in `ip6 qubes custom-forward` can still be added. After IPv6 is turned on, both have the same two tables.

### DNS change (#711)

This test ran with a flowtable, so the flows show as `[OFFLOAD]`.

| Check | `main` | With the fix |
|---|---|---|
| conntrack entries right after the switch | the old flows stay | none |
| Replies on an open UDP socket | 2 from the old resolver | 2 from the new resolver |
| UDP answers after a switch to `drop` | 2 | 0 |

The old TCP flow stays alive on `main` and is gone with the fix.

### CI

The project's CI pytest run passes on each fix: 38 tests on the IPv6 fix and 40 on the DNS fix.

## Environment

The checks count packets and conntrack entries, and none of them measures time or memory. The kernel samepage merging (KSM) state of the host that ran the namespaces was not recorded.

## Files

- [`netns-packet-test.log`](netns-packet-test.log), 2829 bytes: the network-namespace runs.
- [`ci-pr-01-ipv6-disabled.log`](ci-pr-01-ipv6-disabled.log), 5754 bytes: CI on the IPv6 fix.
- [`ci-pr-02-dnat-conntrack.log`](ci-pr-02-dnat-conntrack.log), 6017 bytes: CI on the DNS fix.
- [`verify_adv49_netns.py`](verify_adv49_netns.py), 19648 bytes: the network-namespace test.

The files are copied unchanged from the working directory of the test run. Paths in the test script point to scratch directories of the test machine.

Models used: tests by Claude Opus 5.5, text by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon.

Written with AI assistance.
