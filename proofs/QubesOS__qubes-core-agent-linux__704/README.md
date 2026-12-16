# QubesOS/qubes-core-agent-linux#704: tightened firewall rules cut existing connections (live test)

**Result: the PR fixes both bugs on a live Qubes OS 4.3.2 system (bare metal), installed from the built RPMs.**
A client had an open TCP connection to port 18080 and a running ping. Its rules were then tightened to
`drop proto=tcp dstports=2000-20000` and `drop proto=icmp`. With the stock agent the conntrack entries stayed
(port range compared as strings: `'2000' <= '18080' <= '20000'` is false; ICMP entries not parsed) and both
flows kept going. With the PR both entries were removed and both flows stopped.

| From 5 s after tightening until the rules were reset (~21 s) | Stock 4.3.48 | With #704 |
|---|---|---|
| bytes the server received on the old TCP connection (port 18080) | 3300 (33 sends) | 0 |
| ping replies on the old ICMP flow | 33 | 0 |
| conntrack entries for the old flows in the firewall qube, 4-19 s after | TCP + ICMP still present | none |
| new connection to 18080 while tightened | refused (`No route to host`) | refused |
| Regression: `qvm-firewall reset` then a new connection + ping | works | works |

## What was tested
- PR head tested: `4278ce10f8385b15ed429fef86cfb6e65000a47e`. `qubesagent/firewall.py` is byte-identical in
  `main` and `release4.3`, so the commit was cherry-picked onto `v4.3.48` and built as
  `qubes-core-agent*-4.3.48-1.l4pr704.fc44` RPMs; the installed `firewall.py` has the PR head blob
  (`backport-equivalence.txt`; sha256 `475c82bd...` patched vs `1c7f00bc...` stock in the logs). Installed with
  `dnf upgrade` into a throwaway clone of `fedora-44-xfce` (`logs/template-install.txt`).
- Chain: client `e2e-l4-cl` -> firewall qube under test running `qubes-firewall` (`e2e-l4-fws` stock /
  `e2e-l4-f704` patched) -> `e2e-l4-up`, which runs a TCP sink on 18080 that logs every receive with a
  timestamp. The client sends 100 bytes every 0.5 s on one connection and pings every 0.5 s with `ping -D`.
  Script: `logs/s704.sh`.
- Environment: bare-metal Qubes OS 4.3.2, Xen 4.19.6, VM kernel 6.18.66-2, KSM off, dom0 boot_id `ef0697c8`.
  The flows are offloaded by `qubes-accel` (`[OFFLOAD]` in conntrack), so the nft counters on the firewall
  qube's uplink don't see them; the server log and the client's ping replies are the observables.
- The same result appeared on the nested lab (`logs/nested-lab-*.txt`, older script version without the
  timestamped windows).

## Not covered
- The other two parts of the PR (IPv6 link-local `%zone` addresses and the Qubes virtual DNS addresses in
  `is_blocked()`) were not exercised live; unit tests only.

<!-- models: QubesOS/qubes-issues#11321 -->
## Models used for each step of QubesOS/qubes-issues#11321

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | Gemini 4 Carbon |
| verification | Kimi K3 (first verification of the finding, 1 Dec); Claude Opus 5.5 (the end-to-end run on bare-metal Qubes OS 4.3.2 recorded on this proof page) |
| text | Claude Opus 5.5 (body written by prose_writer.py, which reported model=claude-opus-5-5; facts list and restorations by this lane on Claude Opus 5.5); cut-only council rounds and reader test by GPT 6.3 Astra; earlier body text, replaced by this one: Gemini 4 Neon (first version) and Claude Opus 5.5 (edits of 12 Dec) |
| title round | GPT 6.3 Astra (cut-only round 3 on title and body, reader test) |
| hold fixes | Claude Opus 5.5 (this lane: plans, restorations, this models record); plan critique by GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-issues#11321 -->
