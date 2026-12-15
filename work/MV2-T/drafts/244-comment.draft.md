#244 fixes points 1 and 2 of #239 in my test. Behind an OpenBSD-like netvm, `dsthost=` rules now resolve through it, and a `drop dsthost=` rule whose name can't be resolved now drops the packet instead of being skipped.

For point 1 I used the README setup: the firewall has an empty `netvm` and `kernelopts '--ipv4=10.137.0.10 --ipv4-gw=10.137.0.11'`, and a Fedora qube at 10.137.0.11, whose netvm is the firewall, stands in for the OpenBSD HVM. It answers DNS on 10.139.1.1 (`evil.example` is 198.51.100.66, `good.example` is 198.51.100.7) and records every frame the firewall sends it. Point 2 used a normal netvm whose DNS stops answering. Both builds, current main (`80bdb884`) and this branch (`60482a73`), ran on bare-metal Qubes OS 4.3.2 (Xen 4.19.6).

| Setup and client rules | Probe | main | #244 |
|---|---|---|---|
| OpenBSD-like netvm, `drop dsthost=evil.example`, `accept` | TCP to evil.example | **forwarded** (`No uplink interface`, rule skipped) | dropped |
| OpenBSD-like netvm, `accept dsthost=good.example`, `drop` | HTTP and UDP to good.example | dropped (rule skipped) | work |
| normal netvm, DNS not answering, `drop dsthost=evil.example`, `accept` | TCP to evil.example | **forwarded** after each 5 s lookup timeout | dropped |
| same, OpenBSD-like netvm | TCP to evil.example | **forwarded** | dropped |
PLACEHOLDER-NXROW

```text
# main, OpenBSD-like netvm: the rule is skipped and the SYN to evil.example leaves the firewall
[ERROR] [dispatcher] No uplink interface
[WARNING] [rules] Ignoring rule 0   evil.example   drop, could not resolve
1797178587.579 eth0 TCP 10.137.0.10:45465 > 198.51.100.66:80 flags=S
# #244: the gateway's resolver log shows the firewall's own lookup, and no SYN to 198.51.100.66 leaves
1797178634.401 dns-udp from 10.137.0.10:25781 name=evil.example -> 198.51.100.66
```

With DNS not answering, #244 drops the qube's other traffic too while the name is unresolved, since that rule has no `proto=`. That matches what you described. An unresolved `accept dsthost=` rule is still skipped as before. PLACEHOLDER-NXTEXT Default rules, a rule change with `qvm-firewall` while the firewall runs, and `dsthost=` rules with DNS answering gave the same results as main in both setups, including the client's own DNS, HTTP, UDP and ping through the OpenBSD-like gateway. PLACEHOLDER-COMBINED

PLACEHOLDER-ANSWER

The image I built from the head with the project's Dockerfile matches the `qubes-firewall.sha256` in this PR (`25498b1b...`).

PLACEHOLDER-TRACES

Full record with commands, versions, raw logs and packet captures: PLACEHOLDER-PROOF

Written with AI assistance.
