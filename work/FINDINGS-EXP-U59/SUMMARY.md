# FINDINGS-EXP-U59: the EXP-U59 audit in the tracker

`docs.patch` (against tracker `0b6d415f71c914740f5aab8dc15d75061474b52d`, 3,914,896 bytes, sha256 `21234186a0dde62cf009684dad42cf60e55cc5868c666b297668d27f99edf69b`) publishes every result of EXP-U59 (net and firewall qubes on minimal and Whonix templates, under traffic and failures) and of its verification EXP-U59-ver. Nothing was pushed, posted, mailed or queued. No index page was edited; the documentation lanes add the links.

| Path | Change |
|---|---|
| `docs/audits/exp-u59-2026-12-15.md` (new) | The audit notes page: lead, a table of all findings with verdict, tag and record, why no security impact is claimed, the Whonix finding, the failure cases on the minimal templates, the two corrections of the first run, checked and found clean (one record per row), not covered, versions, commits and test levels. |
| `proofs/Whonix__qubes-whonix__uplink-without-firewall/` (new) | EXP-U59-01. README written in this lane; `logs/` and `scripts/` from the verifier's proof-for-publish folder, plus its upstream heads, code read and post-checks; `first-run/` with the finder's four sys-whonix runs and scripts; hash lists of the captures. |
| `proofs/QubesOS__qubes-core-agent-linux__minimal-template-firewall-qubes/` (new) | The finder's bare-metal runs on `debian-13-minimal` and `fedora-44-minimal`: normal use, failures F1 to F5 and F3b, two net qubes with a direct client. README written in this lane; all text logs, the scripts, the setup command taken from the finder's session, and capture hashes. |
| `proofs/QubesOS__templates__debian-minimal-gnome-comparison/README.md` (modified) | Reused for the template data, as the brief asks: one paragraph in "Minimal templates as a firewall qube" that points to the new bare-metal record, a new section "Added on 15 December 2026: Whonix 18, Debian 12 and Fedora 44 GNOME", and one added sentence in the Models line. The rest of the page is unchanged. |
| same folder, new files | `inventory/` for `whonix-gateway-18`, `whonix-workstation-18`, `debian-12-xfce` and `fedora-44-gnome` (same layout as the five there), `difference-tables-nine-templates.generated.md` (output of the table script), `logs/whonix-18/` (the workstation open check and settings). |

`FILES.txt` lists all 241 paths (240 new, 1 modified). The patch is text only. The packet captures are not in it: they are binary, and the verifier's full ones are 140 MB of mostly Tor traffic. Each proof folder publishes their text renderings and lists the sha256 of every capture, and the captures stay in the lane dirs on the lab host (`R/EXP-U59/raw/`, `R/EXP-U59-ver/logs/lab/`). So the patch needs no Git LFS objects.

## No advisory

No finding is a security issue under the claim bar: none has an attacker, a boundary and a demonstrated break. EXP-U59-01 needs `nft` to fail inside sys-whonix at boot, which takes root in sys-whonix, its template or dom0, and workstation traffic stayed at 0 in every run. The two duplicates need a fault or root inside the firewall qube. So, as the brief says for non-security findings, they are on the audit notes page and in proof folders, and nothing was added to `advisories/`. The EXP-U40 page is the precedent; it says the same for its four `bug:low` findings.

## Findings

Verdicts are the verifier's (EXP-U59-ver, Claude Opus 5.5). Where it corrected the finder (EXP-U59, Gemini 4 Neon), the pages say so and the verifier's verdict stands.

| # | Finding | Verdict | Tag | Page | Sources (lab host, `R` = `/srv/qubes-lab/runs/completion-20261212`) | Where it went |
|---|---|---|---|---|---|---|
| 1 | EXP-U59-01: sys-whonix configures `eth0` and a default route when `whonix-firewall` and its lockdown both fail; programs in sys-whonix reach the network without Tor; workstation probes 0 in every run | confirmed by both runs, also with the current packages (C1); workaround tested (B0, B0r, B1) | `bug:low`, below the `security` label of qubes-issues#2248, with the reason on both pages | uplink record, audit page | `R/EXP-U59-ver/SUMMARY.md`, `verdicts.json`, `logs/lab/*.json`, `logs/lab/filtered/`, `logs/01-*`, `02-*`, `03-*`; `R/EXP-U59/raw/aws4-whonix/`, `findings.json` | tracker only: duplicate of open upstream requests (QubesOS/qubes-issues#2248, Whonix task T875 in forum topic 18563, the TODO in whonix-firewall); our Whonix/whonix-firewall#23 changes a different step |
| 2 | F1: a minimal-template firewall qube forwards forbidden traffic while `qubes-firewall` fails at start (1,293 and 1,289 packets in 30 s, IPv4 and IPv6) | confirmed as a duplicate; counts re-added by the verifier, not re-run | `bug:low`, as the held item EXP-U27-ver-forwarding-waits-for-firewall-pr | minimal-template record, audit page | `R/EXP-U59/raw/perf2bm-failures/`, `R/EXP-U59-ver/logs/04-f1-f2-duplicates.txt` | duplicate of qubes-issues#2248 and of the held EXP-U27-ver item; nothing queued |
| 3 | F2: three `qubes-firewall` restarts let 5 and 14 forbidden packets through | confirmed as a duplicate, not re-run | `bug:low`, as advisory 05-LOW | minimal-template record, audit page | same | duplicate of QubesOS/qubes-issues#11352 and advisory 05; nothing queued |
| 4 | The Whonix 18 templates carry the Debian 13 file-name table (116,248 code points, EXP-U40-01) and the Debian `drop_unsolicited_na` setting, so EXP-U40-03 doesn't apply to them | confirmed as coverage data | `bug:low` for EXP-U40-01, as EXP-U40-ver | comparison README (new section), audit page | `R/EXP-U59/raw/inventories/`, `raw/aws4-whonix/ws-appvm-parity.txt`, `R/EXP-U59-ver/logs/05-parity-spotcheck.txt` | tracker only |
| 5 | Correction: the first run credited the forward chain of `qubes-firewall` in sys-whonix; forwarding off is enough (A3) | corrected by the verifier | none | uplink record, audit page | `R/EXP-U59-ver/SUMMARY.md`, `logs/lab/A3-*` | pages only |
| 6 | Correction: the first run's tinyproxy capture (W2b) held no packet at all; re-tested in a live capture (A1), 0 packets toward the targets | corrected by the verifier | none | uplink record, audit page | `R/EXP-U59/raw/aws4-whonix/W2b-notbl-*`, `R/EXP-U59-ver/logs/lab/A1-*` | pages only |
| 7 | Clean: minimal-template normal use (60 of 60 allowed, 0 of 16 forbidden kinds), net qubes with a direct client, F3, F3b, F4, F5; sys-whonix W0/A0, W1/A3, W2a/A2; the update proxy; `qubes-open` on desktop entries in a Whonix 18 workstation (a text editor is picked, nothing ran); inventories of four more templates | hold | n/a | audit page table, the three records | `R/EXP-U59/raw/`, `R/EXP-U59-ver/logs/lab/postchecks.txt`, `logs/lab/A0-*`, `A2-*` | pages only |

Numbers checked in the raw logs and not used: the finder's `covered-clean.md` gives W0 as "86 rounds" with 258 DNS and 88 TCP redirects. The raw files show 93 rounds (`W0-steady-ws-probe.json`) and counters of 279 and 96 (`W0-steady-gw-state.txt`), and no raw file gives 86, 258 or 88. The pages use only counts that the raw files carry (1,369 Tor packets, 0 others). Every log line quoted on the pages was matched byte for byte against the published files.

## Duplicate check

Read: `docs/submissions.md` at the base, the JUDGE-QUEUE items, claimed, done and held dirs, `R/GITHUB-SNAPSHOT/INDEX.json` (taken 2026-12-15T23:51Z), and two anonymous API calls (QubesOS/qubes-issues#2248 and #11352, both open on 16 Dec). The tracker had no page for EXP-U59, only the `work/` mirror. No item was prepared for upstream, so nothing can duplicate a submission. Existing tracker records are linked, not copied: the forwarding record (#2248 on full templates), the #11352 record and advisory 05, the file-name and network-setting records of EXP-U40, and the desktop-entry record of qubes-core-agent-linux#715 (not edited: it belongs to that open PR).

## Scrubbing

`build_proofs.py` (copied to this lane dir) copied every text file and mapped internal names, then failed the build if a lab host name, lab IP, lane name or work path remained. Mapping:

- qube names to role names: `gateway`, `workstation`, `uplink`, `gateway-template`, `workstation-template`, `fw-d13`, `fw-f44`, `net-d13`, `net-f44`, `client`, `template-d13min`, `template-f44min`
- the verifier's tag `u59v` to `test`, the finder's `u59`/`U59` to `tst`/`TST` (same length, so the tcpdump length fields stay true)
- `/root/e2e/exp-u59[-ver]` to `/root/test`, `aws4-lab-dom0` and `ssh perf2bm` to `dom0`, `qubes-lab-aws2` to "a build host", and three internal IDs in comments to the issue numbers they stand for
- `systemd.machine_id=<32 hex>` to `systemd.machine_id=<redacted>` in five inventory files, as in the published inventories (the tracker's secret scan refuses VM machine IDs)

Hashes were never touched: every pattern holds characters that aren't hex. The capture hash lists were written from `sha256sum` on the lab host. A last scan of every added line found no lab host, lab IP, instance ID, lane ID or credential, and the tracker's own secret-scan patterns (`verification/maintainer-triage/secret_scan.py`) match nothing in the 241 files. The public IPs left in the logs are Tor relays and Tor exits; the verifier checked the second run's against the relay list.

## Checks

- Test apply: `git apply docs.patch` on a fresh checkout of `0b6d415f7` reproduces all 241 files byte for byte. `git apply` reports 434 lines with trailing whitespace, all inside verbatim logs; the publisher applies with `--whitespace=nowarn`. `check_index.py` and `test_index.py` of the tracker pass with the new files in place.
- `render_md.py --check`: 0 errors, 0 warnings on the four pages; desktop and phone renders looked at. The generated nine-template table reports tables wider than the page, and `style-check` fails it for the missing disclosure line. Its sibling `difference-tables.generated.md`, published by FINDINGS-EXP-U40, gets the same two results; both are verbatim output of the table script, kept as data.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on the four pages (`CHECKS.txt`). Warnings, answered:
  - Whonix record, W11 on six lines of the Files list and the role-name sentence: they list the file and qube names a reader has to find, one file group per line.
  - Whonix record, W11 on the `nft --version` sentence: the three names are the output text, the command and the check a user runs.
  - Comparison README, S6 on the Models line: the long first sentence is the existing one; the added steps are a separate sentence.
  - Audit notes page and minimal-template record: no warnings.
- Council (`COUNCIL/FINDINGS-EXP-U59/round-1` to `round-3`), prose, author Claude Opus 5.5, cut pass and reader both by GPT 6.3 Astra: rounds 1, 2 and 3 each `RESULT: clean` (0 open reader points). Round 1 led to 31 cuts, mostly taken, and four precision fixes; round 2 to 36 cuts, mostly taken, and three fixes. Round 3's 30 cuts were all rejected, so that the shipped bytes are the reviewed ones. The four pages in docs.patch are the round 3 input byte for byte (`cmp` with `round-3/inputs/docs-prose.patch`, sha256 `cece5d18c7f7b397a584fe2fc44741a6f00e4c37888b82e26a899959d297be4e`). Every point has an answer in its round's `RESPONSES.md`. The council read the four prose pages; the rest of docs.patch is verbatim logs, scripts, inventories, hash lists and one generated table, checked by the scrub build and the scans above.

## Follow-ups (not done here)

- Round 3's reader asked whether "No qube behind the firewall qube can cause either" (audit notes page) and "no qube behind the firewall qube can cause either failure" (minimal-template record) should read "no way is known". Both verifications support the sentence as their placement, and the published forwarding record says the same. A docs lane may soften it with its own review; the Whonix sentences already use "no way is known".
- `advisories/WORKAROUNDS.md` could carry the sys-whonix drop-in, and the index pages need links to the three new pages; both belong to the documentation lanes.
- From the verifier's tracker notes: the held judge item EXP-U27-ver-forwarding-waits-for-firewall-pr still carries a `Co-authored-by: sisyphus-dev-ai` trailer, which the user dropped on 14 Dec, and its proof could take the minimal-template and IPv6 numbers if it is ever reworked. The EXP-U12-ver items could say that Whonix 18 workstations are not affected.

## Models used

| Step | Model | Source |
|---|---|---|
| Finding, first run: the minimal-template tests on bare metal, the sys-whonix runs W0 to W2b, the inventories, the finder's notes | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, xhigh) | the finder's SUMMARY.md and NOTES.md; the verifier counted 605 of 605 assistant messages in `/srv/lanes/EXP-U59/out.jsonl` |
| Verification, second run: runs A0 to C1 and B0 to B1, code read, duplicate search, parity spot checks, count re-check, its proof README draft | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) | the verifier's SUMMARY.md; no refusal fallback |
| This lane: source and raw-log checks, scrub and copy, all page text (audit notes page, two proof READMEs, the comparison addition), the council responses, SUMMARY.md | Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Fable 5.2 was unavailable at lane start, and the writer gate chose Opus 5.5 (`family.note`). | every assistant message in `/srv/lanes/FINDINGS-EXP-U59/out.jsonl` is `anthropic/claude-opus-5-5` (146 message_end events at 01:49Z); no refusal, no other model |
| Council, rounds 1 to 3 (cut pass and reader) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) | `COUNCIL/FINDINGS-EXP-U59/round-*/SUMMARY.md` |

The pages' own Models lines say: finding and first run by Gemini 4 Neon, verification by Claude Opus 5.5, text by Claude Opus 5.5.

## Apply notes

- Apply with `git apply --3way --whitespace=nowarn docs.patch` on `0b6d415f7` or later. The one modified file is the comparison README; if another lane changed it since, its three hunks are small and separate (one paragraph, one section, one sentence).
- skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-16T00:39:45Z (no compaction happened).
- Hosts: reads and writes on the lab host only in the lane dirs of EXP-U59, EXP-U59-ver and this lane, COUNCIL, the JUDGE-QUEUE, the GitHub snapshot and the tracker checkout (read only). No VM, lab boot, lock or package swap was used. On aws2 the tracker clone, the apply-test clone, the source copies and the renders are deleted at the end; the lane's scratch notes stay in `/srv/lanes/FINDINGS-EXP-U59/tmp/`.
