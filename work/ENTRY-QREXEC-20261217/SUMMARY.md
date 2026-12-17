# ENTRY-QREXEC-20261217: summary

Lane note, internal. R = `/srv/qubes-lab/runs/completion-20261212`.

## What this lane did

It listed every qrexec entry point that an untrusted qube (or a compromised USB qube, net qube, GUI domain or stub domain, where a default or shipped opt-in policy allows it) can call into dom0, the GUI domain, the audio domain, the USB qube, the net and firewall qubes, sys-whonix, the UpdateVM or a management disposable. It covered both R4.3 (`release4.3`) and `main`. The list came from the default policy files, the Salt and Global Config policy writers, and the installed `/etc/qubes-rpc` of a real Qubes OS 4.3.2 dom0. Then it matched each entry point with this audit's own records, and read every handler that had no line-level review on record.

Result: no security finding and no new security lead. Coverage of these services was already close to complete. The gaps were handler bodies inside components the coverage map rates as covered: the gateway's `sdwdate-gui` server that every Whonix workstation reaches, the `release4.3` notification proxy that 4.3.2 actually ships, the new numpy icon conversion in dom0's `icon-receiver`, dom0's video-companion screen share, and three `features-request` handlers in qubesd. All of them hold up.

## Counts

| | Rows |
|---|---:|
| Entry points in INVENTORY.md | 51 |
| Reviewed earlier, with a named record | 34 (of them re-read now: rows 1, 2, 5, 7, 10, 11, 14, 34, 49) |
| No or only partial earlier line-level record, reviewed now | 8 (rows 3, 4, 6, 15, 16, 18, 35, 36): all clean |
| Not reviewed, with the reason | 2: row 25 (unreachable from any qube), row 29 (`admin.*`, the sibling lane ENTRY-ADMINAPI-20261217) |
| Policy rule without a handler | 2 (rows 37, 38) |
| Target with no qrexec entry point | 5 (rows 39 to 43) |
| Findings | 0 |
| Leads | 1, a duplicate: video companion keeps an unsupported webcam port name. Duplicate of https://github.com/QubesOS/qubes-video-companion/pull/48 (and QubesOS/qubes-issues#11380) |
| Notes, not leads | 3 (known DoS items N1 and N3, rules without handlers N2) |
| Ideas checked and dropped | 9 (FINDINGS.md) |

## Evidence tiers

- Source reading for every review, on the commits listed at the top of INVENTORY.md.
- Harness for L1: the shipped `webcam.py` ran unchanged with stubs for its framework and QubesDB (`logs/qvc-webcam-port-harness.log`).
- Live, read-only: the installed dom0 services, policy files and package versions of the 4.3.2 bare-metal host perf3bm (boot_id `7824a2b8-eb42-41a8-83e8-a7c58072aefd`, `logs/live-dom0-rpc-and-policy-perf3bm.txt`). KSM doesn't matter for a file listing.
- No lab was booted, no qube was created and nothing was installed. The harness ran on the lab host (boot_id `01ef7bf1-d7c3-428f-b267-d98f2b13ad88`), and its five temp dirs were removed afterwards.

## Files

- `INVENTORY.md`: 51 rows, entry point, caller, handler file:line, earlier evidence, verdict.
- `FINDINGS.md`: L1 with the four grounds, tier, logs, duplicate search and kind:priority; notes N1 to N3; dropped ideas; ranking; what was not reviewed.
- `logs/`: policy files and rules (`policy-files-main.txt`, `policy-rules-main.txt`, `policy-diff.txt`), installed handlers (`handlers-files.txt`, `install-policies.txt`), evidence searches (`evidence-search.json`, `evidence-lineref.json`), the live dom0 listing and the harness log.
- `scripts/`: every script that produced those logs.
- Queued: nothing, as the brief asked. No proof folder for publishing.

## For the verifier

The claims that rest on this lane alone are the eight "N" rows. These are the ones worth checking first:

1. Row 35: in the gateway's `sdwdate_gui_server.py`, the client name comes only from the qrexec header (`:266-311`), a duplicate name kicks the older connection (`:1171-1183`), and every display path is plain text (`:678`, `:683`, `:826`). The header format is set by `qubes-core-qrexec/libqrexec/exec.c:823` and `:886-889`.
2. Row 15: `release4.3` `3000dbc` of qubes-notification-proxy has the image hint disabled (`src/lib.rs:634`) and the same text handling as `main`.
3. Row 16: the numpy conversion in `icon-receiver:291-301` on both branches.
4. The reading of the s8 Whonix ledger as partial evidence for row 35 (`coverage-ledgers/s8-whonix-kicksecure-coverage.md:23` lists the file, while its findings S8-SG-01 to -03 are about the socket path).

Suggested follow-up outside this lane's targets: `qfile-unpacker.c` on `main` (`240165e7`) has no review record.

## Models

From this lane's own transcript (`/srv/lanes/ENTRY-QREXEC-20261217/out.jsonl` on aws2): all 259 assistant messages came from `claude-opus-5-5` (provider `anthropic`), and no refusal fallback answered any turn.

| Step | Model |
|---|---|
| Inventory of policies and handlers | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Evidence search and record reading | Claude Opus 5.5 |
| Line-by-line review of the 8 rows and re-reads | Claude Opus 5.5 |
| Harness for L1 (test code only, no fix code) | Claude Opus 5.5 |
| INVENTORY.md, FINDINGS.md, SUMMARY.md | Claude Opus 5.5 |

## Style check

`style-check --kind issue` on FINDINGS.md reported 16 FAIL and 13 WARN. Every FAIL is a rule for public texts: the AI-disclosure line, model names, lane IDs, internal paths and the title tag. None of them applies to an internal lane note, which has to name lanes, files and models, and nothing here is queued or published. The two semicolon WARNs are fixed. The identifier-density and parenthetical WARNs stay, because each of those sentences carries the file:line evidence the verifier needs.
