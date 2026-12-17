# Firewall: a net qube applies old rules for seconds when an address it served connects again

Security grounds: software in a qube with restrictive firewall rules can send packets to destinations that those
rules block. This works for a few seconds after the qube connects to a net qube that still holds older, less strict
rules for its address. The software needs to control only its own traffic, and it doesn't have to be malicious.
Packets from software that isn't malicious are an unintentional leak, which the [Qubes documentation][leaks] says the
firewall "can fully protect against" (type 3 there). The boundary is the firewall rules of the qube, which
`qubes-firewall` enforces in the net qube, `sys-firewall` in a default installation. The precondition is a running
net qube that holds older rules for the address. That happens after the user tightens the rules of a halted qube or
of a qube behind another net qube, and when a new qube gets the address of a removed one. The old rules apply until
`qubes-firewall` has loaded the new ones. That takes seconds when a `dsthost=` rule needs a slow DNS lookup, or when
the service is busy with another qube. A test on a bare-metal Qubes OS 4.3.2 system with stock packages showed this
in four such cases. In each, 235 to 435 blocked packets got through, over 2.2 to 4.0 seconds.

If you restrict qubes with firewall rules, run the check under "Am I affected?" after you tighten rules or remove a
qube. Until a release has the fix, use the workaround. The fix doesn't close every case, and going by the code the
workaround covers the rest too ([Fix state](#fix-state)). The finding breaks a documented protection, but only for
seconds, and only after the net qube held less strict rules for the same address.

| | |
|---|---|
| **Classification** | Folder `02`, LOW (`sec:low`): a window of seconds, after a net qube held older rules for the same address. |
| **Affected version** | Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53-1, tested. Upstream `main` of qubes-core-admin had the same code on 15 December 2026. [QubesOS/qubes-issues#6733][i6733] reported the left-behind rules on Qubes OS 4.0 in 2021. Other releases were not tested. |
| **How it was proven** | Live on one bare-metal Qubes OS 4.3.2 system: the stock package, the same version rebuilt with the fix, then stock again. |
| **Verified fix** | One commit in qubes-core-admin. See [Fix state](#fix-state) for the remaining gaps. |
| **Upstream** | Pull request [QubesOS/qubes-core-admin#1042][pr1042], open since 15 December 2026, with no review yet. A bot closed the earlier report [QubesOS/qubes-issues#6733][i6733] as not planned in 2023, after Qubes OS 4.0 reached end of life. After our comment, Andrew David Wong reopened it on 16 December 2026. |

See the [proof folder][proof] for runs, scripts and logs, and the [audit notes][notes] for how the finding came up.

## Impact

When a qube starts or connects to a net qube, qubesd writes the firewall rules of the qube into the QubesDB of that
net qube, under the address of the qube. `qubes-firewall` in the net qube turns them into an nftables chain for that
address. When the qube stops, moves to another net qube or is removed, qubesd leaves the entries in place, and the
chain stays. The next qube that connects to that net qube with the same address meets that chain first. It can be
the same qube, after the user tightened its rules while it was halted or while it used another net qube. It can
also be a new qube that got the address of a removed qube, because new qubes take the lowest free number and the
address follows from it.

The old chain stays until `qubes-firewall` replaces it. The service resolves `dsthost=` names
before it replaces an existing chain, and it handles one qube at a time. So when a lookup takes seconds, or while
the service works on another qube, the old rules apply for that long. A net qube that never served the address has
no chain for it, and its default drop applies until the rules load.

| Case | Stock 4.3.53-1 | With the fix | Stock again |
|---|---|---|---|
| Rules tightened behind another net qube, then moved back (hostname rule, 2.5 s lookup) | 262 in 2.42 s | 0 | 262 in 2.42 s |
| Same switch with IP rules while `qubes-firewall` resolves another qube's hostname rule (3 s) | 286 in 2.65 s | 0 | 297 in 2.75 s |
| Rules tightened while the qube was halted, then `qvm-start` (hostname rule, about 10 s lookup) | 428 in 3.99 s | 0 | 435 in 4.04 s |
| Qube removed, a new qube gets its address (hostname rule, 2.5 s lookup) | 242 in 2.24 s | 0 | 235 in 2.18 s |
| The qube leaves and comes back while `qubes-firewall` stays busy the whole time | 246 in 2.28 s | 242 in 2.24 s | 244 in 2.26 s |

Each count is the number of packets that the rules of the qube block and that reached the qube upstream of the net
qube: UDP to two addresses, and TCP SYNs to one of them. The time spans the first to the last of these packets. A net
qube that never served the address let none through, in all three arms. With IPv6 on both net qubes, 848 blocked
packets passed in 5.78 s on the stock package and none with the fix. With a lookup of about 0.1 s, none passed in
five runs on either package.

## Am I affected?

In dom0, for a qube `work` that is halted and last used `sys-firewall`:

```sh
qubesdb-multiread -d sys-firewall /qubes-firewall/$(qvm-prefs work ip)/
```

If this prints rules, the net qube still holds them. They apply when `work` connects again, until the firewall
service has loaded its current rules. Compare them with `qvm-firewall work list`. In the test the qube had
the default rules, was shut down, and got stricter rules while halted. The command still printed the old ones
([workaround-check.txt][wa]):

```text
0000 = action=accept
policy = drop
```

For a new qube, run the command with its address before it first connects. In the test with a removed qube, the
net qube still held the open rules of that qube. The new qube got the same address (case F2-5 in the
[events of the stock run][f2events]).

Going by the code, qubesd in Qubes OS 4.3.2 never removes these entries. Whether packets get through depends on
how long `qubes-firewall` takes to load the new rules.

## Workaround

Restart the old net qube before a qube connects to it with that address again. Do it after you tighten the rules
of a halted qube or of a qube behind another net qube, and after you remove a qube. A restarted net qube holds no
rules for addresses whose qubes aren't running. The restart briefly disconnects the qubes behind it.

After the restart in the test, the command printed nothing, and the net qube had no chain for the address.
When the qube started, it got its new rules ([workaround-check.txt][wa]).

## Verify the fix

Run the command under "Am I affected?" again. After a restart of the net qube it prints nothing. With the fix
installed, once the qube has stopped, the command prints only `policy = drop`, unless another running qube behind
that net qube has the same manually set IP.

## Fix state

[QubesOS/qubes-core-admin#1042][pr1042] changes qubesd, the only program that writes these entries. When a qube
shuts down or changes its net qube, qubesd replaces its rules in the old net qube with rules that drop everything. It keeps the rules if another running qube
behind that net qube has the same address, which a manually set IP allows. In the test the fix stopped the four
cases above. Two gaps remain:

- A qube that leaves and comes back while `qubes-firewall` stays busy the whole time still meets its old chain. The
  service reads the drop-all rules only after its current work ends. Closing this needs a change in
  `qubes-firewall` too. Going by the code, the workaround covers this case, but it wasn't tested there.
- Rules published before the fix was installed stay until the qube stops again or the net qube restarts.

## Technical details

The links point at qubes-core-admin v4.3.53 and qubes-core-agent-linux v4.3.48, the versions in Qubes OS 4.3.2.

| What happens | Code |
|---|---|
| qubesd writes the rules of a qube under its address in the QubesDB of the net qube | `reload_firewall_for_vm()`, [net.py, lines 506-525][reload] |
| The shutdown handler only detaches the qubes connected to the qube that stopped. Nothing removes the rules of that qube from its net qube. | `on_domain_shutdown_net()`, [net.py, lines 313-330][shutdown] |
| A change of net qube attaches the interface first and loads the rules after it. The old net qube gets only the new list of connected addresses. | `on_property_set_netvm()`, [net.py, lines 634-655][setnetvm] |
| New qubes take the lowest free number, and the address follows from it | `get_new_unused_qid()`, [app.py, lines 607-612][qid]; `get_ip_for_vm()`, [net.py, lines 216-225][ip] |
| `qubes-firewall` builds the new rules, with the DNS lookups of `dsthost=` rules, before it replaces an existing chain | `apply_rules_family()`, [firewall.py, lines 619-636][apply] |

## What was not tested

- qubes-mirage-firewall.
- Four cases where the code can leave rules behind even with the fix:
  - a start that fails after the rules were published
  - an address changed by hand on a running qube
  - `ipv6` switched off on a running qube before it stops
  - a qube that stops while qubesd isn't running

[leaks]: https://doc.qubes-os.org/en/latest/user/security-in-qubes/data-leaks.html#types-of-data-leaks
[proof]: ../../proofs/QubesOS__qubes-core-admin__stale-firewall-rules/README.md
[wa]: ../../proofs/QubesOS__qubes-core-admin__stale-firewall-rules/workaround-check.txt
[f2events]: ../../proofs/QubesOS__qubes-core-admin__stale-firewall-rules/traces/stock-before/f2/events.log
[notes]: ../../docs/audits/exp-11352-order-2026-12-14.md
[pr1042]: https://github.com/QubesOS/qubes-core-admin/pull/1042
[i6733]: https://github.com/QubesOS/qubes-issues/issues/6733
[reload]: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L506-L525
[shutdown]: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L313-L330
[setnetvm]: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L634-L655
[qid]: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/app.py#L607-L612
[ip]: https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/mix/net.py#L216-L225
[apply]: https://github.com/QubesOS/qubes-core-agent-linux/blob/e1cf5585c03149ec9e331983515b0431779f2da0/qubesagent/firewall.py#L619-L636

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, Claude Fable 5.2 and Claude Opus 5.5, patch by Claude Fable 5.2 and Claude Opus 5.5, review of the patch by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, review of this text by GPT 6.3 Astra, text by Claude Opus 5.5.

Written with AI assistance.
