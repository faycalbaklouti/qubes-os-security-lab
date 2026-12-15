# mirage/qubes-mirage-firewall#243 and #244: end-to-end tests on bare-metal Qubes OS 4.3.2

palainp opened #243 (point 1 of #238) and #244 (points 1 and 2 of #239) on 13 Dec 2026 and asked us to test them. Both fix what they claim in these tests, and the normal-use checks gave the same results as current main.

| PR | Result | Details |
|---|---|---|
| #243 | `specialtarget=dns` with `proto=udp` or `proto=tcp` now only lets DNS to the Qubes DNS addresses on port 53 through; main and the PR's base forward UDP or TCP to any address and port | [243.md](243.md) |
| #244 | `dsthost=` rules resolve behind an OpenBSD-like netvm (`--ipv4-gw`); an unresolved `drop dsthost=` rule drops instead of being skipped | [244.md](244.md) |
| question on #244 (point 3 of #239) | a reply to the firewall's own lookup, not another client's reply, can reach a client when ports collide; very low probability | [question-239-point3.md](question-239-point3.md) |

Evidence tier: live, bare metal, KSM off in dom0. The question on point 3 is answered from the code plus a harness run against the real mirage-nat (not live).
