### Qubes-Whonix

I ran the same cases on Qubes-Whonix too: a Whonix-Gateway 18 qube serving two Whonix-Workstation 18 qubes on Qubes OS 4.3.2 (bare metal, templates `4.3.0-202611100908` / `4.3.0-202611111934`). The results match the KVM run. With `9a658c5`, workstation A saw B's onion upload (16 `UPLOAD` + 16 `UPLOADED`) and B's lookups (`RECEIVED` + 6 `FAILED`). With the fix A saw none of them, and B still got all its own events. The `NEWNYM` limit reproduced the same way, and `--complain` was unchanged. One lab difference: that host has no `sys-net`, so the gateway's Tor reached its relays through a SOCKS5 relay over qrexec. The workstation-to-onion-grater path was the normal Qubes one. Record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d6b9a4618e18182c8dc6d745dcd107cac27d72a1/proofs/Whonix__onion-grater__16/qubes-whonix/README.md

<details><summary>Qubes-Whonix, <code>40_bisq</code>: what workstation A received (run 2)</summary>

| Case | `9a658c5` (before) | with the fix (after) |
|---|---|---|
| A: events about B's new onion | 16 `UPLOAD` + 16 `UPLOADED` | none |
| A: events about B's two `HSFETCH` lookups | `RECEIVED` + 6 `FAILED` | none |
| B: own events | all | all |
| `40_onionshare`, A: events about B's onion | 2 `CREATED`, 16 `UPLOAD`, 16 `UPLOADED` | none |
| B visits an onion A never looked up | A got `RECEIVED` | A got nothing |
| A: `HSFETCH X` + `SIGNAL NEWNYM`, then B visits X | A got `RECEIVED X` | A got `RECEIVED X` (known limit) |
| Browsing from A and B | `IsTor: true`, HTTP 200 | `IsTor: true`, HTTP 200 |

Full traces: `qubes-whonix/run2/traces/` in the record above.

</details>
