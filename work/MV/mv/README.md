# Lane MV: maintainer-view pre-review of open Mirage PRs (2026-12-12)

Analysis only. Nothing was pushed, commented or edited. Clones (shallow, at each PR's base) are next to this
folder in `/srv/qubes-lab/runs/completion-20261212/MV/`. Host check: `<lab-host>`,
boot_id `4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725`.

| PR | Verdict | One-line reason |
|---|---|---|
| mirage/qubes-mirage-firewall#241 | keep as is | Same `Randomconv` call as mirage-tcpip, as palainp asked; also removes the duplicated port formula. |
| mirage/qubes-mirage-firewall#242 | rework | #238 fix is right but spreads the DNS condition over four match arms (one AND-ed check is smaller); the unresolved-drop change is a policy choice (it also catches NXDOMAIN) and should go to #239 as a question first. |
| palainp/qubes-mirage-dnshole#13 | simplify (after palainp answers) | Fix is right, but the diff re-indents 128 lines and changes TCP handling; skipping the NAT lookup for resolver packets gives a ~15-line diff with no TCP change. |
| robur-coop/qubes-miragevpn#25 | keep as is | Two-line fix that makes the public path match `ingest_private` (lines 132-133). |
| mirage/shared-memory-ring#46 | keep as is | Fix sits in the shared ring layer used by all drivers, and both parts are needed; an `idx_diff` helper is optional style. |
| mirage/mirage-qubes#84 | rework (split) | Seven fixes in one commit. Send the three 1-3 line functional fixes first; check negative lengths once in `Msg_chan.recv`; drop dom0-only checks and invented caps unless asked. |
| reynir/qubes-mirage-ssh-agent#20 | simplify | The 4.1+ prefix bug is a one-line `String.starts_with`, which also removes the short-command crash; the ~40-line header re-parser belongs in ocaml-ssh-agent's parser (2 lines) or should be a byte count. |
