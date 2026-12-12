# QubesOS/qubes-core-admin#997: default deny for qubes.ConnectUDP (live test)

**Result: the PR does what it says on a live Qubes OS 4.3.2 dom0 (bare metal).** With a late wildcard rule
`qubes.ConnectUDP * @anyvm @anyvm allow` in `95-*.policy`, the stock `90-default.policy` let a real
`qvm-connect-udp` call through and DNS answers came back. With the PR's `90-default.policy` the same call was
refused. An earlier explicit `qubes.ConnectUDP +53 <client> <server> allow` rule still worked with the PR
(200/200 queries answered), and other ports stayed refused.

| Policy situation (client `e2e-l4-uc` -> server `e2e-l4-us`, real `qubes.ConnectUDP` from #703) | Stock 4.3.53 | With #997 |
|---|---|---|
| No rule for `qubes.ConnectUDP` | refused | refused |
| Late wildcard `95-...policy`: `qubes.ConnectUDP * @anyvm @anyvm allow` | **allowed**, 2/2 DNS answers | refused (`qubes.ConnectUDP+53 was refused`) |
| Explicit `30-...policy`: `qubes.ConnectUDP +53 e2e-l4-uc e2e-l4-us allow` | allowed, 200/200 answers | allowed, 200/200 answers |
| Same explicit rule, other port (+5353) | refused | refused |
| Regression: `qvm-connect-tcp` with its own `+2222` rule | `tcp-ok` | `tcp-ok` |

## What was tested
- PR head tested: `6a5c0d0a9a247e40810b5b4cd419fe9123070edd`. The PR only changes
  `qubes-rpc-policy/90-default.policy`; the commit cherry-picked cleanly onto `v4.3.53` with that file identical
  to the PR head (`backport-equivalence.txt`), built as `qubes-core-dom0-4.3.53-1.l4pr997.fc41.noarch.rpm` and
  installed with `rpm -Uvh`; signed stock `qubes-core-dom0-4.3.53-1.fc41` before and after
  (`logs/package-swaps.txt`, the policy file hash changes from `1fd6ff5b...` to `f66dae99...`).
- The service side is the real `qubes.ConnectUDP` and `qvm-connect-udp` from QubesOS/qubes-core-agent-linux#703
  (built into `qubes-core-agent` 4.3.48 RPMs, installed in a template clone used by both qubes). The server qube
  runs a minimal DNS responder on 127.0.0.1:53 (the host has no uplink for qubes); the client has no NetVM.
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66, KSM off, dom0 boot_id
  `ef0697c8`, `qubes-core-qrexec-dom0` 4.3.15. Package swap under `/root/e2e/LOCK`, logged in the host's swap log.
- Script: `logs/s703.sh` (steps 1-5), `logs/admin-swap.sh`.

## Not covered
- `qrexec-policy-lint` was not run on the patched file in this run.
- `main` itself (needs a 4.4 dom0).
