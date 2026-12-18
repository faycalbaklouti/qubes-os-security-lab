# QubesOS/qubes-core-admin#997: a late wildcard rule no longer allows qubes.ConnectUDP (bare-metal test)

With the stock policy, a wildcard allow rule for UDP forwarding in a policy file numbered above 90 let one qube reach the UDP port of another. A real `qvm-connect-udp` call went through, and DNS answers came back. With the default deny rule of the PR, the same call was refused. An explicit rule in an earlier file still worked, and other ports stayed refused. The test ran on 12 Dec 2026 on bare-metal Qubes OS 4.3.2. The logs are [before-stock-dom0.txt](logs/before-stock-dom0.txt) and [after-pr997-dom0.txt](logs/after-pr997-dom0.txt).

The pull request is still open on 18 Dec 2026. Its description now links [the live test of the revised commit](../QubesOS__qubes-core-admin__997-revision/README.md), run on 14 Dec, and [the check of that commit with the CI commands of the repository](../QubesOS__qubes-core-admin__997-commits/README.md). This page tested an earlier head of the PR.

## Result

A client qube called the real service `qubes.ConnectUDP` of a server qube, which comes from QubesOS/qubes-core-agent-linux#703. The two policy rules of the test:

- the late wildcard, in a `95-...policy` file: `qubes.ConnectUDP * @anyvm @anyvm allow`
- the explicit rule, in a `30-...policy` file: `qubes.ConnectUDP +53 <client> <server> allow`

| Policy | Stock 4.3.53 | With #997 |
|---|---|---|
| No rule for the service | refused | refused |
| Late wildcard | **allowed**, 2/2 DNS answers | refused |
| Explicit rule | allowed, 200/200 answers | allowed, 200/200 answers |
| The same explicit rule, another port (+5353) | refused | refused |
| Regression: `qvm-connect-tcp` with its own `+2222` rule | `tcp-ok` | `tcp-ok` |

With the PR, the client printed `qubes.ConnectUDP+53 was refused` for the late wildcard.

## What was tested

- PR head `6a5c0d0a9a247e40810b5b4cd419fe9123070edd`. The PR changes only `qubes-rpc-policy/90-default.policy`.
- The commit cherry-picked cleanly onto `v4.3.53`, and that file is identical to the one of the PR head ([backport-equivalence.txt](backport-equivalence.txt)).
- The build was `qubes-core-dom0-4.3.53-1.l4pr997.fc41.noarch.rpm`, installed with `rpm -Uvh`. The signed stock `qubes-core-dom0-4.3.53-1.fc41` ran before and after it ([package-swaps.txt](logs/package-swaps.txt)). The hash of the policy file changes from `1fd6ff5b...` to `f66dae99...`.
- The test used `qubes.ConnectUDP` and `qvm-connect-udp` from QubesOS/qubes-core-agent-linux#703. They were built into `qubes-core-agent` 4.3.48 RPMs and installed in a clone of a template, which both qubes used.
- The host gives qubes no uplink, so the server qube runs a minimal DNS responder on 127.0.0.1:53. The client has no net qube.
- In the logs, the suffix after `e2e-l4-` identifies each qube: uc is the client, us the server and t703 their template.
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.66, dom0 boot_id `ef0697c8`, `qubes-core-qrexec-dom0` 4.3.15. KSM was off, and nothing in this test depends on timing or memory.
- The package swap held `/root/e2e/LOCK` and appears in the host's swap log.
- The scripts are [s703.sh](logs/s703.sh), steps 1 to 5, and [admin-swap.sh](logs/admin-swap.sh).

## Not covered

- `qrexec-policy-lint` was not run on the patched file in this run.
- `main` itself, which needs a Qubes OS 4.4 dom0.

## Files

- [logs/before-stock-dom0.txt](logs/before-stock-dom0.txt) and [logs/after-pr997-dom0.txt](logs/after-pr997-dom0.txt): the stock and PR runs.
- [logs/package-swaps.txt](logs/package-swaps.txt): the package swaps and the checks after each one.
- [logs/s703.sh](logs/s703.sh): the test steps.
- [logs/admin-swap.sh](logs/admin-swap.sh) and [logs/lib.sh](logs/lib.sh): the package swap and the helpers it uses.
- [backport-equivalence.txt](backport-equivalence.txt): the policy file of the PR head and of the backport, compared.
- [logs/rpm-SHA256SUMS](logs/rpm-SHA256SUMS) and [logs/SOURCE_COMMIT](logs/SOURCE_COMMIT): the package hash and source commit.
- [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md): the traces and test summary for the PR.

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, earlier steps by models this record does not name.

Written with AI assistance.
