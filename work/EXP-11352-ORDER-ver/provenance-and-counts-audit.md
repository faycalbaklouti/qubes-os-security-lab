# Provenance, counts, citations, and style-check audit of EXP-11352-ORDER

Audited 14 Dec 2026 by `EXP-11352-ORDER-ver` (`ai-gateway/gemini/gemini-4-neon:xhigh`).

## 1. Transcript & file-mtime provenance forensics (`aws2` & `aws`)

- `/root/.omo/agent/sessions/--srv-lanes-EXP-11352-ORDER--/2026-12-14T13-29-47-050Z_01a274be-bd2a-7b4c-8c81-d41d29f58fa3.jsonl`:
  - `anthropic/claude-opus-5-5`: **307** assistant records (13:29Z–18:37Z).
  - `ai-gateway/gemini/gemini-4-neon`: **1** assistant record (line 1008; `model_change` at `2026-12-14T18:37:26.163Z`, message timestamp `18:39:57.667Z`). Its sole tool call was one read-only JS `eval` polling `ls` and printing `SUMMARY.md` / `ai-gateway_gemini_gemini-4-neon.md` in `/srv/lanes/council/EXP-11352-ORDER-reply/round-9`. It wrote **zero files**. The writer guard stopped the session at `18:39:58.172Z`.
- `/root/.omo/agent/sessions/--srv-lanes-EXP-11352-ORDER--/2026-12-14T18-40-36-331Z_01a275db-4deb-7a23-b94d-8baa3edfff07.jsonl`:
  - `anthropic/claude-opus-5-5`: **18** assistant records; `ai-gateway-anthropic/claude-opus-5-5`: **21** assistant records; Gemini: **0**.
- Public text mtimes vs the 18:37:26Z Gemini turn:
  - `/srv/lanes/EXP-11352-ORDER/reply/reply.md`: `2026-12-14 17:03:07Z` (1h34m before)
  - `/srv/lanes/EXP-11352-ORDER/ANSWER.md`: `2026-12-14 17:02:41Z` (1h34m before)
  - `/srv/lanes/EXP-11352-ORDER/proof/README.md`: `2026-12-14 17:26:44Z` (1h10m before)
  - `aws:.../proof-for-publish/tracker-fix/.../startup-shutdown-counts.md`: `2026-12-14 16:25:23Z` (2h12m before)
- Council rounds 1–9 (`/srv/lanes/council/EXP-11352-ORDER-reply`, 27 critic sessions under `/root/.omo/agent/sessions/*EXP-11352-ORDER*`):
  - Every single critic session held 100% pure assistant records from its configured model (`openai/gpt-6.3-astra`, `ai-gateway/gemini/gemini-4-neon`, `anthropic/claude-fable-5-2`), zero fallbacks.
  - Round 9 (`SUMMARY.md`): `RESULT: clean (3 valid critiques, 0 blocking points)` (GPT: 13 records, ready; Gemini: 14 records, ready; Fable: 13 records, ready after non-blocking changes).

## 2. File SHA-256 & lab-identifier scrub verification (`aws`)

- `reply.md` == `planned_sha256`: `061b72b0aa69f7eb2967ea228837362f8fc7ac6210a0911078c5d8dc2053c299` (MATCH)
- `proof README.md` == `proof_readme_sha256`: `36a48dcc435f0992449b410d0b683db62774b04035c8e22e27cfbafa189fbb33` (MATCH)
- `tracker-fix/.../startup-shutdown-counts.md` == `tracker_fix_sha256`: `14c4bc209281b0b9713ba59c45c2d88d4f53bbc3bb412f880fd488da67832f26` (MATCH)
- `originals/...comment-7695607994.md` == `original_sha256`: `85ddc414653fb5167c5e664e6e94bc35519c5e4f171716dbbbc11abdafd9c695` (MATCH)
- Regex scan (`e2e-11352o|perf3bm|perf2bm|EXP-[0-9A-Z]|u27v|e2e-[a-z0-9]+|/root/e2e|44\.255\.58\.149|198\.244\.200\.57|<local-dispvm>|i-0[0-9a-f]{8,}`) across all files in `proof-for-publish/`: **0 hits**.

## 3. Independent 77-run recount & artifact checks (`aws`)

- `proof-raw/runs/` contains 77 run directories + 13 top-level summary/env text files; `proof-for-publish/.../runs/` contains the exact same 77 run directories.
- Independent parsing of `arrivals.txt` + `events.log` across all 77 runs: **0 mismatches** vs `runs.md`.
- Start-up timing recount (`A1`, `A2`, `A3`): **16** starts while firewall qube was `Transient` and `0.12s–20.15s` before `Finished qubes-network.service` (`A1`: 7, `A2`: 5, `A3`: 4); **4** starts `1.14s–5.13s` after (`A1-fw-d6`, `d8`, `d10`, `A3-dfw-d6`). Matches `start-timing.txt` and `reply.md` exactly.
- `A2` slow-start logs: `ip_forward=0`, `network=inactive`, `qubes-firewall` tables present, `vif` rx counters `833..1939` across the 5 runs; `0/0/0` blocked packets reached upstream.
- Shutdown runs: `B1` (1, plain refused), `B2` (8, `--force`), `B3` (5, guest poweroff), `B4` (5, `qvm-kill`), `B5` (5, forced together) -> total `23` forced/poweroff/kill stops, `0/0/0` blocked each.
- Console stop order (`console-stop-order-firewall.txt`, ANSI-stripped): `46/46` shutdowns show `Stopped qubes-network.service` before `Stopping qubes-firewall.service`, `0` violations. (`A4b-d0.9`'s individual console file began mid-shutdown; lines 353–359 of the combined console log confirm `Stopped qubes-network.service` at `14:52:21` before `Stopping qubes-firewall.service` at `14:52:22`.)
- `D2-stale-1..10`: `0` phases with blocked packets after switching back to `fw` (all blocked counts occurred during the intentionally open phase and during `qvm-firewall reset`).
- `E1-stress-1..2`: `MainPID=1905` and `NRestarts=10` unchanged before and after both stress runs (311,404 & 314,960 `ipproto`, 490,400 & 496,000 `udp-flows`; `E1-journal-window.txt` has 0 lines).
- Earlier tcpdump proof at tracker commit `c890846c`: **29/29** `pcap-check.txt` files contain `RECORDS AGREE` and `only in the pcap: 0`.
- `tracker-fix/DIFF.txt` matches diff against current `/srv/qubes-lab/tracker` `HEAD` cleanly (2 paragraphs changed).

## 4. Pinned code citations & upstream `main` freshness

All 27 pinned citations verified against `/srv/qubes-lab/repos/*`:
- `qubes-core-agent-linux`: `v4.3.48` (`e1cf5585`) vs `main` (`573c5c05`): all 9 cited networking/firewall/systemd files are **byte-identical** on `main` (only `qubes-sysinit.sh` changed `+23/-6`, keeping `qubes-network` and `qubes-firewall` in `DEFAULT_ENABLED_PROXYVM` and `DEFAULT_ENABLED_NETVM`).
- `qubes-core-admin`: `v4.3.53` (`16d5a733`) vs `main` (`a9419362`): all cited behaviors remain unchanged on `main` (`qubesvm.py` `is_running` L3065-L3083, `start()` netvm check L1609-L1616, `domain-start` L1724; `net.py` `on_domain_pre_shutdown` L407-L427, `reload_connected_ips` L560-L561, `on_property_set_netvm` L630-L658 still attaches before `net-domain-connect`, `on_pre_spawn` L764-L772; `qubes-core.service` `ExecStop` L12; `r3compatibility.py` `ProxyVM` L53-L54).
- `qubes-core-admin-client`: `v4.3.36` (`57a4b6c6`) vs `main` (`1fa992e9`): `qvm_shutdown.py` refactored to async, still sets `args.force = args.force or (args.all_domains and not args.exclude)` at L102.
- `qubes-core-qrexec`: `v4.3.15` (`205db68a`) vs `main` (`af105736`): `systemd/qubes-qrexec-agent.service` **identical**.
- `qubes-core-admin-linux`: `v4.3.26` (`261db2ec`) vs `main` (`f2120f69`): no shutdown/firewall hook of its own.
- `qubes-core-qubesdb`: `v4.3.3` (`aeb3c8d8`) vs `main` (`ec6e8299`): `qdbpy_read_watch` -> `none(0)` -> `qubesdb.DisconnectedError` / `qubesdb.Error` unchanged; `qdb_read_watch` sets `errno = EPIPE` on `len == 0` (`client/qdb-client.c:800-804`).

## 5. `style-check` results

- `style-check --kind comment --repo QubesOS/qubes-issues reply.md`: `0 failures, 0 warnings` (341 visible words).
- `style-check --kind reply --repo QubesOS/qubes-issues reply.md`: `0 failures, 0 warnings` (341 visible words).
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab proof-for-publish/.../README.md`: `0 failures, 0 warnings` (1670 visible words).
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab tracker-fix/.../startup-shutdown-counts.md`: **`1 failures, 8 warnings`** (`FAIL models-line: no 'Models used: ...' line`) — flags a self-contradiction in `queue-item.json` condition 1 (Path F), which notes the counts page has no Models line yet requires `--kind issue` with `0 failures`.
