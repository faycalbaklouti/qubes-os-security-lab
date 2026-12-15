Adds an explicit default-deny policy rule for `qubes.ConnectUDP` (matching `qubes.ConnectTCP`), as the policy companion to QubesOS/qubes-core-agent-linux#703.

- Denies VM-to-VM and VM-to-`dom0` `qubes.ConnectUDP` by default without adding any allow rule or `dom0` service.
- Prevents a later wildcard `allow` rule from matching `qubes.ConnectUDP`, while keeping earlier administrator `allow` rules working.

### Tested

Bare-metal Qubes OS 4.3.2 (Xen 4.19.6, qrexec 4.3.15), with the real `qubes.ConnectUDP` service and `qvm-connect-udp` from QubesOS/qubes-core-agent-linux#703 in both qubes. A qube without a NetVM forwarded DNS queries to a test resolver in another qube. The PR commit was cherry-picked onto `v4.3.53` (the policy lines are identical, see [backport-equivalence.txt](@@LOG QubesOS__qubes-core-admin__997 backport-equivalence.txt@@)) and installed as a `qubes-core-dom0` RPM.

| Policy | Stock `qubes-core-dom0` 4.3.53 | With this PR |
|---|---|---|
| No rule for `qubes.ConnectUDP` | refused | refused |
| Late `qubes.ConnectUDP * @anyvm @anyvm allow` in `95-*.policy` | **allowed**, DNS answered | refused |
| Earlier `qubes.ConnectUDP +53 client server allow` | allowed, 200/200 answered | allowed, 200/200 answered |
| Port not in that rule (`+5353`) | refused | refused |
| `qvm-connect-tcp` (`qubes.ConnectTCP +2222`) | works | works |

The late wildcard rule, before and after:

```
# stock 4.3.53
DNS example.org -> id ok answers 1 A 192.0.2.80
forwarder processes still running: 1
# with this PR
Request refused
qvm-connect-udp: qubes.ConnectUDP+53 was refused
```

An earlier policy-evaluator test of the same cases is in [this gist](https://gist.github.com/faycalbaklouti/3385e8723aa8c5c6ce40d908318c2c96). GitLab CI for this head [passed](https://gitlab.com/QubesOS/qubes-core-admin/-/pipelines/3155692390). Full logs and the package swap record: [proof](@@PROOF QubesOS__qubes-core-admin__997@@). Qube names in the traces are shortened to `test-*`.

@@FOLD QubesOS__qubes-core-admin__997 | Before: | Before: stock qubes-core-dom0 4.3.53 policy@@

@@FOLD QubesOS__qubes-core-admin__997 | After: | After: 90-default.policy from this PR (same steps)@@

Related to QubesOS/qubes-issues#11335

Written with AI assistance.
