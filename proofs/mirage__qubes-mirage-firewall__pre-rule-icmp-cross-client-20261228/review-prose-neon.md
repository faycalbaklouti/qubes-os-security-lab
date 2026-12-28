# Independent Cross-Family Prose Review: W10-4-01 Part 2 (`mirage/qubes-mirage-firewall` `[sec:mid]`)

- **Date:** `2026-12-28`
- **Reviewer:** Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, cross-family review of prose drafted by Claude Sonnet 5.5)
- **Reviewed Artifacts:**
  - `/work/issue-title.txt`
  - `/work/issue-body.md`
  - `/work/README.md`
- **Verdict:** **`APPROVE`** (prose and proof page pass all four verification gates; see non-blocking notes and pre-filing reminders below)

---

## 1. Scope & Deduplication Check (`PASS`)

- **Title (`issue-title.txt`):** `A drop-all qube can send ICMP errors to another qube through the Mirage firewall [sec:mid]`
  - 80 characters before `[sec:mid]`, plain-English symptom, no `component:` prefix, scoped strictly to Part 2 (`action=drop` sender + ICMP errors).
- **Strict Part 2 scoping (`issue-body.md`, `README.md`):**
  - Focuses solely on pre-rule `My_nat.translate` forwarding cross-client ICMPv4 errors even from an `action=drop` qube into another client qube's NATed flow.
  - Cross-references `mirage/qubes-mirage-firewall#238` (point 2) and `mirage/qubes-mirage-firewall#243` concisely in one paragraph (`issue-body.md`) and in "Related reports" / "Files" (`README.md`) without duplicating Part 1 (`Rules.from_client` default `action=accept` inter-client forwarding).
  - Targets `mirage/qubes-mirage-firewall` issue-first (per Rule 7e for `@palainp`, ending with a direct design question and no PR), never `QubesOS/qubes-issues` (`QubesOS/qubes-issues#11462` is cited only as related Linux `sys-firewall` context).
  - Accurately flags which checks in the shared proof logs (`Checks 1a and 1b` in `verify_mirage_invariants.log`; `P1-*` lines in `verify_wire_level.log`) belong to `#238` rather than this report.

---

## 2. Technical Accuracy, Honest Test Scope, Snippets, Permalinks & Provenance (`PASS`)

### 2.1 Honest Test Scope
- `issue-body.md` states in paragraph 1 that the rewrite was confirmed *"in an isolated OCaml test of `main` (`6188bf46`) with mirage-nat 3.1.0, not on a live Qubes OS system"*, and states in paragraph 7 that no recipient behind the Mirage firewall was tested.
- `README.md` states in paragraph 1 that the test compiles the NAT, rule, and client-table modules without running the dispatcher, Xen, or a live Qubes OS system (*"a unit-level result and not a live reproduction"*).
- `README.md` ("What the tests don't show") explicitly enumerates all untested surfaces: no live Xen/Qubes boot, `dispatcher.ml` read but not executed, no recipient Linux qube tested (calling out unchecked test-log remarks such as `ct state related` and `dropped by sys-net`), port-guessing speed untested, and single-commit coverage.
- `README.md` transparently documents the minor test-1 harness defect (`verify_mirage_invariants.ml:115` sets `dst_port = 22` while printing `:443`, whereas test 2 builds and asserts port `443`) and the extra reverse `request_mapping` line without overclaiming its impact.
- Port-space math matches `my_nat.ml:20-21` (`1024 + Randomconv.int ~bound:(0xffff - 1024) Mirage_crypto_rng.generate` = 64,511 values, described accurately as *"about 64,500 random values"* since `#241`, commit `80bdb88499771ed74fbeae001f24b58643a2acbb`).
- OpenBSD-like net qube caveat matches `dispatcher.ml:372-376` (`if src = iface#other_ip` runs before `else if iface#other_ip = router.config.netvm_ip`, routing gateway-originated ICMP errors into `ipv4_from_client` first).

### 2.2 Verified Commits, Inline OCaml Snippets & Permalinks
- **Pinned commits verified directly in local clones:**
  - `mirage/qubes-mirage-firewall` `main` HEAD: `6188bf46460ba53c27d2571d3a302d14c73def83` (`v0.9.6` tag `1c582c8` + 2 commits: `80bdb88` `#241` and `6188bf4` `#246`).
  - `mirage/mirage-nat` `v3.1.0` tag: `ef7b7b616e39eee1af921398e65284eda253c2f0`; `main` HEAD: `d73729355c327d4f43ddf75eed005344a4182c75` (diff verified: 1 line in `CHANGES.md` only).
- **Inline OCaml snippets in `issue-body.md` verified byte-for-byte:**
  - `dispatcher.ml#L307-L314` at `6188bf46460ba53c27d2571d3a302d14c73def83`: exact byte-for-byte match.
  - `lib/nat_rewrite.ml#L249-L257` at `ef7b7b616e39eee1af921398e65284eda253c2f0`: exact byte-for-byte match.
- **All 7 URLs in `issue-body.md` and all 12 URLs in `README.md` verified against exact file line ranges:**
  - `dispatcher.ml`: `#L131-L134` (`target`), `#L205-L211` (`forward_ipv4`), `#L224-L227` (`add_nat_and_forward_ipv4`), `#L307-L314` (`ipv4_from_client` NAT path), `#L315-L328` (`ipv4_from_client` rules fallback), `#L359-L376` (`client_handle_ipv4`), `#L372-L376` (`src = iface#other_ip` vs `netvm_ip` check). Notably, the prose writer independently fixed the shifted `dispatcher.ml` line numbers that appeared in `triage-w10-4-neon.md` (`260-269`, `127-131`, `313-318`).
  - `rules.ml`: `#L106-L116` (`from_client`).
  - `my_nat.ml`: `#L20-L21` (`pick_port`).
  - `mirage-nat` `lib/nat_rewrite.ml` (`ef7b7b61...`): `#L24-L48` (`dup` / `with_channel`), `#L195-L219` (`rewrite_packet`), `#L221-L231` (inner-header rationale comments), `#L249-L257` (TCP lookup/rewrite arm).
  - Qubes firewall doc link (`https://doc.qubes-os.org/en/latest/user/security-in-qubes/firewall.html#enabling-networking-between-two-qubes`) matches the official Qubes documentation reference cited in `#238`.
- **Quoted log lines & co-located proof files verified:**
  - All 6 quoted log lines in `issue-body.md` match `verify_mirage_invariants.log` (1 line) and `verify_wire_level.log` (5 lines) verbatim.
  - In `README.md`, 7 of 8 quoted log lines match verbatim and 1 line (`[P2-TCP]`) shortens `93.184.216.34` to `[ext]` with an explicit disclosure right above the code block (to satisfy `style-check`'s public-IPv4 gate while keeping the unedited raw log in `verify_wire_level.log`).
  - `verify_mirage_invariants.ml` and `.log` match the original `HUNT` files by SHA-256. `verify_wire_level.sh` and `.log` match the final executed script (`TRIAGE` transcript line 9603) and output (line 9738) byte-for-byte.
  - Container/package versions in `README.md` (`OCaml 5.5.2`, `mirage-nat 3.1.0`, `tcpip 9.0.1`; test 2 additionally pinning `pf-qubes 0.1.2` and logging `arp 4.1.0`) verified directly against `HUNT` and `TRIAGE` transcripts.

### 2.3 Model Provenance Verified Against Actual Transcripts
Audited every `message_end` and `tool_execution_start` event across all three `out.jsonl` transcripts:
- **`HUNT-W10-4-WHONIX-TOR-MIRAGE-20261228`:** 48/48 assistant turns on `ai-gateway/gemini/gemini-4-carbon`, 0 provider errors, 0 fallbacks, 0 subagents. Matches `README.md` table row 1.
- **`TRIAGE-W10-4-NEON-20261228`:** 26/26 assistant turns on `ai-gateway/gemini/gemini-4-neon`, 0 provider errors, 0 fallbacks, 0 subagents; explicitly disclosed as same model family as Hunt (not a cross-family review). Matches `README.md` table row 2.
- **`PROSE-W10-4-01-MIRAGE-ICMP-20261228`:** 131 assistant turns total, 0 subagents:
  - Turn 1: `ai-gateway-anthropic/claude-sonnet-5-6` (initial tool calls only: `todo`, `read` skills, `eval` listing).
  - Turn 2: `ai-gateway-anthropic/claude-sonnet-5-6` -> HTTP 503 `all_keys_exhausted` (fallback #1 -> `anthropic/claude-sonnet-5-6`).
  - Turn 3: `anthropic/claude-sonnet-5-6` -> HTTP 503 `all_keys_exhausted` (fallback #2 -> `ai-gateway-anthropic/claude-sonnet-5-5`).
  - Turns 4-131: all 128 turns on `ai-gateway-anthropic/claude-sonnet-5-5`, including 3 turns (#18, #48, #65) stopped by Anthropic's Cyber safeguards error and re-run on `ai-gateway-anthropic/claude-sonnet-5-5`. Every `write`/`edit` producing the output files ran in turns #104-#126 on `ai-gateway-anthropic/claude-sonnet-5-5`. Matches `README.md` table row 3 accurately.

---

## 3. Sanitization, Style, Formatting & Placeholders (`PASS`)

- **Internal IDs:** Zero matches across `issue-title.txt`, `issue-body.md`, and `README.md` (no `W10-4-01`, `D-01`, lane IDs, or `EXP-*` tokens).
- **Lab hostnames / infra leaks:** Zero matches across `issue-title.txt`, `issue-body.md`, and `README.md` (no `build-host`, `test-host`, `perf*bm`, `host`, `host`, `mv2-fw-builder`, `aihubmix`, or `localhost`).
- **Formatting & chatbot tells:** Zero em/en dashes, zero bold-headed bullet lists, zero emojis or smart quotes, zero banned chatbot vocabulary, and no sentences exceeding 35 words or 2 code identifiers in visible prose. Security grounds open paragraph 1 of `issue-body.md` with no code identifier in sentence 1.
- **Model names:** Absent from `issue-title.txt` and `issue-body.md`; present in `README.md` only inside the `<details><summary>Which model did each step</summary>` provenance table.
- **Placeholders:** Consistent and exact:
  - `issue-body.md`: `https://github.com/faycalbaklouti/qubes-os-security-lab/tree/PROOF_COMMIT_SHA/proofs/mirage__qubes-mirage-firewall__pre-rule-icmp-cross-client-20261228`
  - `README.md`: `mirage/qubes-mirage-firewall#ISSUE_NUM`

---

## 4. Independent Mechanical Checks (`PASS`)

Ran both checkers independently with `HOME=/root`:

1. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo mirage/qubes-mirage-firewall --title "A drop-all qube can send ICMP errors to another qube through the Mirage firewall [sec:mid]" /work/issue-body.md`
   - Exit code `0`: `result: 0 failures, 0 warnings` (474 visible words; 3 low-level INFO prompts only; also `0 failures, 0 warnings` without `--repo`/`--title`).
2. `/root/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue --repo mirage/qubes-mirage-firewall /work/README.md`
   - Exit code `0`: `result: 0 failures, 0 warnings` (1008 visible words; 9 low-level INFO prompts only; also `0 failures, 0 warnings` without `--repo`).
3. `python3 /srv/lanes/tools/render_md.py --check /work/issue-body.md`
   - Exit code `0`: `0 errors, 0 warnings`.
4. `python3 /srv/lanes/tools/render_md.py --check /work/README.md`
   - Exit code `0`: `0 errors, 0 warnings`.

---

## 5. Non-Blocking Notes & Pre-Filing Reminders

1. **Update `README.md` model table before committing proof:** Append a row recording this independent cross-family prose review (`Gemini 4 Neon`, `ai-gateway/gemini/gemini-4-neon`), plus rows for any subsequent cross-family technical review (`openai/gpt-6.3-astra`) and live Qubes OS 4.3.2 E2E run before pushing the proof folder and substituting `PROOF_COMMIT_SHA` / `ISSUE_NUM`.
2. **Pre-filing gates outside prose scope:** Per `triage-w10-4-neon.json`, live bare-metal Qubes OS 4.3.2 two-AppVM E2E reproduction (Rule 6a) and cross-family technical review (`openai/gpt-6.3-astra`) are still open. If live E2E proof is added prior to posting, refresh the scope sentences and trace folds in `issue-body.md` and `README.md` before submission.
3. **Optional minor polish (not blocking):**
   - `issue-body.md`'s `<details>` block omits `[P2-UDP-Redirect]` (and `[P2-TCP]`, which avoids redacting `93.184.216.34` inside the issue body) while the preceding sentence says *"four error types on UDP"*; `[P2-UDP-Redirect]` contains no public IP and could be added verbatim if desired.
   - `README.md` line 25 links `[nat_rewrite.ml#L249-L257]` (TCP arm only); `#L232-L265` spans ICMP, TCP, and UDP together.
   - The final disclosure line in `issue-body.md` and `README.md` uses two short sentences (`...wrote this text. Nobody re-ran the tests by hand.`). It passes `style-check` cleanly, though joining with `, and nobody re-ran the tests by hand.` would strictly match the literal one-sentence wording in `qubes-description-quality` D2.1.6.
   - Co-located raw script `verify_wire_level.sh` retains the original executed executable name `verify_neon` and payload strings `NEON-EXFIL-*` (none appear in `issue-title.txt`, `issue-body.md`, `README.md`, or `verify_wire_level.log`); keep as-is so the proof archive matches the executed run verbatim.
