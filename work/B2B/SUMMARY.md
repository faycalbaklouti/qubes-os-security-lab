# Lane B2B summary (batch 2-B live runs, 12 Dec 2026)

All runs: bare-metal Qubes OS 4.3.2 (perf3bm), Xen 4.19.6, qubes-core-dom0 4.3.53, dom0 boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9, KSM off. RPMs built on aws3 in fedora:41/44 containers from the repos' own specs. All throwaway qubes, templates and dom0 files removed; qubes-usb-proxy-dom0 restored to 4.3.6 (rpm -V clean, SWAP.log START/END lines, no suspended dm targets).

| Item | Result | Proof |
|---|---|---|
| qubes-issues#11379 / usb-proxy#65 | CONFIRMED. main 4591e95c: `qvm-usb detach` fails ("Device 1-1 not found or not attached to any VM!"), stick stays attached, attached list reports frontend as backend. PR a6c13960: detach works (also after a qubesd restart). Shipped 4.3.6: works (regression only on main). | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/380457208fb02256dd8d89a4223831e7483ef0f9/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md |
| qubes-issues#11380 / video-companion#48 | SKIPPED (orchestrator: lane L2 already proved it, tracker 1c4ca704). RPMs were built but not run. | - |
| Advisory 24 (opt-in IPv6 nexthdr/PadN) | CONFIRMED live, not upstream (main 573c5c05 still `ip6 nexthdr`). Stock: 4 PadN packets pass `drop proto=udp`/`drop proto=tcp dstports=80`; patched (`meta l4proto`): 0. Allow-rule regression improves (PadN UDP accepted). CONTRADICTS the advisory's "unprivileged process" claim: IPV6_DSTOPTS needs CAP_NET_RAW (EPERM as uid 1000), so root in the qube is needed. | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/eca0ef865f8d8390b21a586117e534e39307b408/proofs/QubesOS__qubes-core-agent-linux__ipv6-nexthdr-padn/README.md |
| Advisory 05 / qubes-issues#11352 | CONFIRMED. Stock 4.3.48: 6 packets after `systemctl stop`, 8 during 5 restarts; patched: 0 / 0; accept/drop regression OK; patched also avoids duplicated rules after crash-restart. Patch reduced to firewall.py + test_firewall.py (dropped the extra test file, which would need a spec change). | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/b9d14f2fe64898bf1a9b111bdbe41c1c6d9f6d58/proofs/QubesOS__qubes-issues__11352/README.md |
| Wyng dom0 run | HELD per instructions. | - |

## Planned texts (for the judge; nothing posted)
- `texts/usb-proxy-65-spec.json`: add_traces spec for usb-proxy#65 (Tested paragraph, removes "Not tested live on `dom0`.", 3 trace blocks). Dry run OK (521 -> 7410 chars). Optional: #11379 body still says "Verified with unit tests"; could get a one-line live note.
- `texts/11352-comment.md`: comment for qubes-issues#11352 offering the patch (with traces).
- `texts/adv24-pr-body.md`: PR body for a new qubes-core-agent-linux PR (commit `proof/.../0002-*.patch`, applies alone to main). Needs the priority judge (proposed `[bug:low]`) and the maintainer-view review; note we already commented once on #11352 about the same firewall code.
- `texts/tracker-corrections.md`: advisory 24 "unprivileged" correction, advisory 05 "patch not tested live" update, inventory tier update for 11379.

## Maintainer-view notes
- usb-proxy#65: smallest fix; keep.
- 05: two-method change; trade-off (stopped service blocks new connections) stated; overlaps the cleanup() test of open core-agent-linux#680.
- 24: one-line change matching IPv4's `ip protocol` semantics; low impact (opt-in IPv6, blacklist rules, root in qube).
