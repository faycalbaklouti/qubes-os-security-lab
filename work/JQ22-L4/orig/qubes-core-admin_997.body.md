Adds an explicit default-deny policy rule for `qubes.ConnectUDP` (matching `qubes.ConnectTCP`), as the policy companion to QubesOS/qubes-core-agent-linux#703.

- Denies VM-to-VM and VM-to-`dom0` `qubes.ConnectUDP` by default without adding any allow rule or `dom0` service.
- Prevents a later wildcard `allow` rule from matching `qubes.ConnectUDP`, while keeping earlier administrator `allow` rules working.

### Verification

- Policy evaluator: the unchanged policy allowed a late wildcard rule for `qubes.ConnectUDP`, while the patched policy denied it and permitted only an explicit earlier `+53` rule ([test script and logs](https://gist.github.com/faycalbaklouti/3385e8723aa8c5c6ce40d908318c2c96)).
- Live Qubes OS 4.3.2 `dom0` (`qrexec-policy-exec` against `qubesd`): a late `@anyvm @anyvm allow` rule and a late `@anyvm dom0 allow` rule both allowed `qubes.ConnectUDP +9999` before this change and were denied by `90-default.policy` after it, while an earlier `+53` allow rule continued to pass (policy evaluation only; `qubes.ConnectUDP` from #703 was not installed).

Related to QubesOS/qubes-issues#11335

Written with AI assistance.