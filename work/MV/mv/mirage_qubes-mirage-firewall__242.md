# mirage/qubes-mirage-firewall#242 (specialtarget=dns + proto=, unresolved drop rules) — maintainer-view pre-review

Base read: `main@1c582c82`, `rules.ml` (122 lines), `unikernel.ml`, `dispatcher.ml`; pf-qubes `Parse_qubes`
(`specialtarget : [ `dns ] option`, `action = Accept | Drop`); dns-client `main` (`getaddrinfo` flattens
NXDOMAIN/NODATA/timeouts into `` `Msg ``); Linux reference `qubes-core-agent-linux/qubesagent/firewall.py`.
PR head `e76dc9a2` (3 commits). No review or comment from the maintainer yet. palainp has not reacted to
issues #238 or #239 either.

## Verdict: rework (simplify commit 1, split commit 2 out until the maintainer picks the semantics)

## Reasoning

### Commit 1 (#238, `specialtarget=dns` ignored when `proto=` is set)

The bug is real and the fix is in the right function. The shape is what a maintainer would trip on:
it adds a local `matches_dst_port` helper plus two extra match arms (`Some `icmp, Some `dns` and a guarded
`Some _, Some `dns`), so the DNS-target condition is now spread over four arms
(`None, Some dns when ...`, `None, Some dns`, `Some icmp, Some dns`, `Some _, Some dns when not ...`) and
the helper. The underlying rule is simpler: "`specialtarget=dns` is an extra condition (DNS server IP,
TCP/UDP port 53) that is ANDed with whatever `proto=`/`dstports=` say". That is also exactly how the
Linux reference reads (`firewall.py` ~line 366: one `if rule.get('specialtarget') == 'dns'` block that
checks port 53 and `dns_ips`, independent of `proto`).

Expressing it once removes the special arms instead of adding more. Same behaviour as the PR in every case
(icmp+dns -> no match; udp+dns -> DNS IP and port 53 and dstports; no proto + dns -> TCP/UDP 53 to DNS IP):

```diff
   let matches_proto rule dns_servers packet =
-    match (rule.Q.proto, rule.Q.specialtarget) with
-    | None, None -> true
-    | None, Some `dns
-      when List.mem packet.ipv4_header.Ipv4_packet.dst dns_servers -> (
-        (* specialtarget=dns applies only to the specialtarget destination IPs, and
-         specialtarget=dns is also implicitly tcp/udp port 53 *)
-        match packet.transport_header with
-        | `TCP header -> header.Tcp.Tcp_packet.dst_port = dns_port
-        | `UDP header -> header.Udp_packet.dst_port = dns_port
-        | _ -> false)
-    (* DNS rules can only match traffic headed to the specialtarget hosts, so any other destination
-   isn't a match for DNS rules *)
-    | None, Some `dns -> false
-    | Some rule_proto, _ -> (
+    (* specialtarget=dns applies only to the specialtarget destination IPs, and
+       is also implicitly tcp/udp port 53, whatever proto= says *)
+    let matches_dns_target () =
+      List.mem packet.ipv4_header.Ipv4_packet.dst dns_servers
+      &&
+      match packet.transport_header with
+      | `TCP header -> header.Tcp.Tcp_packet.dst_port = dns_port
+      | `UDP header -> header.Udp_packet.dst_port = dns_port
+      | _ -> false
+    in
+    (rule.Q.specialtarget = None || matches_dns_target ())
+    &&
+    match rule.Q.proto with
+    | None -> true
+    | Some rule_proto -> (
         match (rule_proto, packet.transport_header) with
```

(Remaining arms unchanged. Run `ocamlformat` 0.27.0 on it; the layout above is approximate.)
Roughly the same line count as the PR, but it deletes the two `None, Some dns` arms instead of adding two
more, and a reader sees the rule in one place.

### Commit 2 (#239 item 2, unresolved `dsthost=` drop rule is skipped)

The code change is small and local, but it is a policy decision, not a mechanical fix, and the maintainer
has not said which policy he wants. Points a maintainer will raise:

- `Dns_client.getaddrinfo` returns `` `Msg `` for NXDOMAIN and NODATA as well as for timeouts
  (`lift_cache_error` in dns-client). So with this commit a `drop dsthost=typo.example` or a drop rule for a
  name with only AAAA records turns into "drop everything this rule's proto/ports could match", permanently,
  not only during a DNS outage. For a drop rule without `proto=`, that blocks all of the qube's traffic that
  reaches the rule. This is fail-closed and matches what Linux `sys-firewall` does (Linux is stricter: any
  resolution failure, for accept rules too, replaces the qube's whole ruleset with `drop`, see
  `firewall.py` `update_handled` / `RuleParseError`), but it is a user-visible change the maintainer should choose.
- It interacts with #239 item 1 (OpenBSD-style `--ipv4-gw` NetVM): there every lookup fails, so every
  `drop dsthost=` rule becomes a broad drop.
- There are three reasonable semantics: (a) the PR's (unresolved drop rule matches, unresolved accept rule
  skipped); (b) Linux parity (any unresolved `dsthost=` drops the packet, one arm, no branch on action:
  `| Error (`Msg _) -> `Match { rule with Q.action = Q.Drop }`); (c) keep NXDOMAIN/NODATA as "no match" and
  fail closed only on timeouts, which needs dns-client to stop flattening those errors (the existing
  `TODO: fix type of dns_client` in `rules.ml` points the same way), so it is not a small patch.

palainp asked (forum post 44428/101, and our rule 7e) for issue first on his projects. This commit should be
taken out of #242 and proposed in #239 as a short question with the three options, then implemented as he chooses.

### What the maintainer would rather have

- #242 reduced to commit 1 (simplified as above) + hash update. Title suffix probably stays `[sec:mid]`
  (the #238 leak was shown end to end), to be re-judged by the priority judge after the split.
- The fail-closed change moved to #239 as a question; a separate PR only after he answers.
- Do not push before palainp has had time (he asked for distance); one considered revision, not several.

## Questions for the maintainer

1. For `specialtarget=dns` combined with `proto=`: OK to apply the DNS-target limits regardless of `proto=`
   (as Linux `firewall.py` does), with `proto=icmp specialtarget=dns` matching nothing?
2. For a `dsthost=` name that can't be resolved, which behaviour do you want: (a) drop rules match, accept
   rules are skipped; (b) like Linux, the packet is dropped whatever the rule's action; (c) only fail closed on
   timeouts and keep NXDOMAIN/NODATA as "no match" (needs dns-client error types)?
3. Should the two fixes be two PRs (so #238 can land on its own)?
