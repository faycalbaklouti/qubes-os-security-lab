# maqp/tfc: VERDICT

Recommendation: DO_NOT_SEND (reason: no real impact under TFC's own threat model). `[low priority]`: n/a.

- Upstream https://github.com/maqp/tfc `master` HEAD `ab76f2d8a829bdcfe3f3e98373093d60f7cd43e9`
  (2026-07-21), unchanged since the audit. Maintained (maintainer answered #136 in June 2026 and filed #139
  himself in July 2026).
- Still present at HEAD (`src/receiver/process_gateway_dispatcher_rx.py`): before MAC checks, a packet with
  a huge packet number makes the dispatcher build `range(expected, packet_number)` (MemoryError when resend
  tracking is on), and a packet numbered near 2^64 makes every later packet look old, so they are dropped
  until restart.
- Who can send such a packet: only whoever controls the Networked Computer / Networker VM (Relay Program),
  or the Networker side of the qrexec link in the Qubes configuration. That attacker can already stop
  forwarding traffic. TFC's threat-model wiki lists "Denial of Service attacks" under "Does not protect
  from" for every configuration. So this is a DoS that the project explicitly accepts.
- The `qubes/writer.py` size/queue caps are the same class (Networker filling the Destination VM's disk).
- The tracker patch also refreshed `install/pinned_hashes.txt`; that was only needed because the patch
  changed files. At HEAD all 254 pinned BLAKE2b hashes match (checked 2026-12-12) and the digest in
  `install.sh` matches, so the installer is not broken.
- Tracker note: "Not sent upstream: attacker-side DoS that TFC's threat model already lists as out of
  scope."
