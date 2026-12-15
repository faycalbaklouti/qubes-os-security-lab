TITLE: firewall: limit the qubes.ConnectTCP examples to the port they open [<kind>:<priority> set by the priority judge]

The "Opening a single TCP port" examples use `*` as the qrexec argument, which lets the client qube connect to every TCP port of the target qube, not only the one the section is about. That includes services that listen only on `localhost` in the target, and it happens without a prompt.

This pins the first two examples to `+444`, the way the third example already pins `+445`, and adds one sentence on what the argument does. It also makes the third example work in the order the page gives: with the `*` line first, the `+445` line never matched and port 445 went to the first qube.

Tested on Qubes OS 4.3.2 (`qubes-core-qrexec-dom0` 4.3.15, `qubes-core-agent` 4.3.48), following the page with `qvm-connect-tcp` from `untrusted`. `mytcp-service` also ran a second service on 127.0.0.1:8443.

| Policy | port 444 | port 8443 |
|---|---|---|
| page as written (`*`) | reached | reached |
| this change (`+444`) | reached | `Request refused` |
| `*` restored | reached | reached |

<details><summary>Full run (commands and output)</summary>

PROOF_TRACE_PLACEHOLDER: finding-01/poc/L1-connecttcp.txt, sections ARM 1 to "Example 3"

</details>

Proof and raw logs: PROOF_URL_PLACEHOLDER

Written with AI assistance.
