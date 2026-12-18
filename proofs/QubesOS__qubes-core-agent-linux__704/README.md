# QubesOS/qubes-core-agent-linux#704: tightened firewall rules cut existing connections (live test)

With the stock agent, an open TCP connection to a port in a newly blocked range, and a running ping, both kept going. With the PR, both stopped once the rules changed. The test ran on 12 Dec 2026 on bare-metal Qubes OS 4.3.2, installed from the built RPMs. The logs are [logs/before-stock.txt](logs/before-stock.txt) and [logs/after-pr704.txt](logs/after-pr704.txt).

The pull request is still open on 18 Dec 2026, for QubesOS/qubes-issues#11321. Its description now links [the record of the revised PR](../QubesOS__qubes-core-agent-linux__704-conntrack/README.md) instead of this page. This page tested an earlier head of the PR.

## Result

A client had an open TCP connection to port 18080 and a running ping. Its rules were then tightened to `drop proto=tcp dstports=2000-20000` and `drop proto=icmp`. The stock agent kept both conntrack entries because:

- It compares the bounds of a port range as strings, and `'2000' <= '18080' <= '20000'` is false.
- It doesn't parse ICMP entries.

The PR removed both conntrack entries and stopped both flows.

| From 5 s after tightening until the rules were reset (~21 s) | Stock 4.3.48 | With #704 |
|---|---|---|
| bytes the server received on the old TCP connection (port 18080) | 3300 (33 sends) | 0 |
| ping replies on the old ICMP flow | 33 | 0 |
| conntrack entries for the old flows in the firewall qube, 4-19 s after | TCP + ICMP still present | none |
| new connection to 18080 while tightened | refused (`No route to host`) | refused |
| Regression: `qvm-firewall reset` then a new connection + ping | works | works |

## What was tested

- PR head `4278ce10f8385b15ed429fef86cfb6e65000a47e`. `qubesagent/firewall.py` is byte-identical in main and release4.3, so the commit was cherry-picked onto `v4.3.48`.
- The backport was built as `qubes-core-agent*-4.3.48-1.l4pr704.fc44` RPMs. The installed `firewall.py` has the blob of the PR head ([backport-equivalence.txt](backport-equivalence.txt)). In the logs its sha256 is `475c82bd...`, against `1c7f00bc...` for the stock file.
- The RPMs were installed with `dnf upgrade` into a throwaway clone of `fedora-44-xfce` ([logs/template-install.txt](logs/template-install.txt)).
- The chain is a client, then the firewall qube under test, which runs `qubes-firewall`, then an upstream qube. The upstream qube runs a TCP sink on 18080 that logs every receive with a timestamp.
- The client sends 100 bytes every 0.5 s on one connection, and pings every 0.5 s with `ping -D`. The script is [logs/s704.sh](logs/s704.sh).
- In the logs, the suffix after `e2e-l4-` identifies each qube: cl is the client and up the upstream qube. The firewall qube is fws with the stock agent and f704 with the PR.
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6, VM kernel 6.18.66-2, dom0 boot_id `ef0697c8`. KSM was off, and the timing windows above don't depend on it.
- `qubes-accel` offloads the flows, which shows as `[OFFLOAD]` in conntrack. So the nft counters on the uplink of the firewall qube don't see them. The test uses the server log and the client's ping replies.
- The same result appeared on a nested test system, with an older version of the script without the timestamped windows ([logs/nested-lab-stock-run.txt](logs/nested-lab-stock-run.txt), [logs/nested-lab-pr704-run.txt](logs/nested-lab-pr704-run.txt)).

## Not covered

- Only unit tests covered the other two changes: IPv6 link-local `%zone` addresses and Qubes virtual DNS addresses in `is_blocked()`.

## Files

- [logs/before-stock.txt](logs/before-stock.txt) and [logs/after-pr704.txt](logs/after-pr704.txt): the run with the stock agent and the run with the PR, on bare metal.
- [logs/nested-lab-stock-run.txt](logs/nested-lab-stock-run.txt) and [logs/nested-lab-pr704-run.txt](logs/nested-lab-pr704-run.txt): the same on the nested test system.
- [logs/s704.sh](logs/s704.sh), [logs/mktpl.sh](logs/mktpl.sh) and [logs/lib.sh](logs/lib.sh): the test, the script that clones the template and installs the RPMs, and the helpers.
- [logs/template-install.txt](logs/template-install.txt), [logs/rpm-SHA256SUMS](logs/rpm-SHA256SUMS) and [logs/SOURCE_COMMIT](logs/SOURCE_COMMIT): the install into the template, the hashes of the RPMs and the commit they were built from.
- [backport-equivalence.txt](backport-equivalence.txt): the PR head and the backport compared.
- [traces.md](traces.md) and [tested-paragraph.md](tested-paragraph.md): the traces and test summary for the PR.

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

Models used: text of this page by Claude Opus 5.5, cut-only review by GPT 6.3 Astra, other steps as in the table above.

Written with AI assistance.
