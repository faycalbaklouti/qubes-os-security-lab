A question before I send anything for item 2 (a `dsthost=` rule whose name can't be resolved is skipped). Which behaviour do you want?

(a) An unresolved drop rule matches (the packet is dropped), and an unresolved accept rule is still skipped.
(b) Like the Linux firewall: any unresolved `dsthost=` drops the packet, whatever the rule's action. Linux goes further and replaces the whole ruleset of that qube with `drop` until the name resolves (`handle_addr` in `qubesagent/firewall.py`).
(c) Fail closed only when the lookup times out, and keep NXDOMAIN and NODATA as "no match".

One detail matters for (a) and (b): `Dns_client.getaddrinfo` returns the same `` `Msg `` error for NXDOMAIN, NODATA and timeouts. So with (a) or (b), a typo in a drop rule, or a name with only AAAA records, makes that rule drop everything its `proto=`/`dstports=` can match, for as long as the rule exists, not only while DNS is down. (c) avoids that, but it needs dns-client to return distinct errors (the `TODO: fix type of dns_client` in `rules.ml`), so it's a larger change.

With an OpenBSD-like NetVM (item 1), every lookup currently fails, so (a) or (b) would turn each `drop dsthost=` rule into a broad drop there.

I took this change out of #242, which now only fixes #238.

Written with AI assistance.
