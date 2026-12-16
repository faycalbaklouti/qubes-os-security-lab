# FINDINGS-HELD-EVIDENCE-A2 summary

Moved lane: this continues FINDINGS-HELD-EVIDENCE, stranded on lanes4 since about 19:59 UTC on 15 Dec. That lane left only its
STATUS ("moved to FINDINGS-HELD-EVIDENCE-A2"): no PLAN, NOTES, SUMMARY, council rounds or queue items, so nothing was copied
or repeated. Its STATUS is left as it is.

Deliverable: `docs.patch` in this folder, against tracker base `473d4fc8ec56a43ab8d028622c90b80958ff1b22` (BASE.txt). It
applies cleanly to the tracker HEAD of 16 Dec about 19:55 UTC, `85b9a0f0a67e0647b58e858608ab10ad31a2d9d9` (`git apply
--cached --check` on a temporary index), and no path it touches changed since the base. 22 files (FILES.txt): one audit notes page,
three new proof folders, and the Proof cells of six rows in table 3 of the coverage page. No advisory page, no queue item.

## Scope

Table 3 of `docs/uncovered-territories-coverage-2026-12-12.md` has ten rows with "proof none". Six come from this lane's
sources (EXP-U6, U7, U7-ver, U8, U8-ver, U8-sub, U12, U12-ver): U6-01, U7-02, U8-03, U8-05, U8-06 and U12-04. All six are
covered. The other four (U2-04, U2-06, U9 L-03, U13-05) come from audits outside these sources and still read "none"; they
are left for another lane.

## Findings: page, verdict, source files

| Finding | Page | Verdict on the page | Source files used |
|---|---|---|---|
| U6-01 harden-network-interfaces IPv6 limits | new proof `proofs/QubesOS__qubes-core-agent-linux__harden-network-interfaces-ipv6-limits/`, notes page row | `bug:low`, confirmed (Fedora 44 in KVM by the finder; Debian 13 on bare metal by a later audit), no verifier, no security impact shown | EXP-U6 SUMMARY.md, findings.json, finding-01/report.md (quoted lines, raw logs not kept), finding-01/patch, finding-01/poc/*.sh; tracker proof QubesOS__templates__debian13-reruns, logs/net/net-run.log lines 1250-1261 (reused, not copied); upstream qubes-core-agent-linux main 573c5c05 (81-qubes.conf.optional, vif-route-qubes lines 182-196, history 42560df and cae4590); kernel ip-sysctl documentation; live2/sys-net-q1.txt read for the fact check only |
| U7-02 preload keeps old features | new proof `proofs/QubesOS__qubes-core-admin__preload-keeps-old-features/`, notes page row | `bug:low`, confirmed on bare metal, tested patch rejected by the verifier | EXP-U7 SUMMARY.md, findings.json, finding-02/report.md, finding-02/patch (v4.3.53 and main), work/test-main-patched.out and test-r43-patched.out; EXP-U7-ver SUMMARY.md, verdicts.json, VERDICT-02.md; raw logs and scripts recovered from the bare-metal host (perf3bm, /root/e2e/EXP-U7: swap-run.log, f2-before.log, f2_preload.sh, f2_regress.sh, swap_run.sh; the scripts are byte-identical to the lane copies, cmp checked); upstream qubes-core-admin main fb2b66d8 (dispvm.py 34-63 and 600-638, dvmtemplate.py 171-179); GitHub snapshot (qubes-issues#11372 and qubes-core-admin#1015 open) |
| U8-03 verify-only symlink and FIFO hang | notes page section | no tag; the verifier proposed `sec:mid`, the submission reviewer held it as documented design; the hang is reported only; the verifier's live log is withdrawn and not used | EXP-U8 SUMMARY.md and findings.json; EXP-U8-ver SUMMARY.md and verdicts.json; EXP-U8-sub SUMMARY.md (evidence integrity note); qvm-backup-restore man page on qubes-core-admin-client main e0746d6f lines 32-38; `git log 9bd168a0..e0746d6f -- qubesadmin/backup/` (empty); GitHub snapshot (qubes-issues#11401 open) |
| U8-05 split-browser bookmarks | existing proof `proofs/rustybird__qubes-app-split-browser__planted-bookmarks/` and `docs/audits/exp-u53-2026-12-14.md`, reused; notes page row | `bug:low`, no security impact in two live runs on 14 Dec | EXP-U8 findings.json, EXP-U8-ver verdicts.json, the EXP-U53 page and proof; split-browser main 3bf9c085 unchanged |
| U8-06 qubes-dist-upgrade | notes page section | `bug:low`, downgraded by the verifier (passwordless root by default); harness only, no output kept | EXP-U8 findings.json; EXP-U8-ver SUMMARY.md and verdicts.json; upstream qubes-dist-upgrade main 2e507773 (r4.3.sh line 509, minimal-sys.py lines 10-14) |
| U12-04 initialize_home and Nautilus Recent | new proof `proofs/QubesOS__qubes-core-agent-linux__initialize-home-chown-and-nautilus-recent/`, notes page row | `bug:low`, run on bare metal in a temporary directory (not a template switch), judged on the source by the verifier | EXP-U12 SUMMARY.md, findings.json, finding-04/report.md, finding-04/poc (harness-output.txt, live-baremetal-output.txt, test_homemig_and_nautilus.py), finding-04/patch; guest_live_tests.py (only the f04 lines, to describe the run); EXP-U12-ver SUMMARY.md; upstream main 573c5c05 (init/functions 278 and 283, the three Nautilus files); qubes-core-agent-linux#684 (open, diff touches qvm_dvm_nautilus.py) |

## Why no advisory page

None of the six meets the claim bar. U8-03: the symlink write needs a backup made with the passphrase, which the man page
says is outside what the passphrase protects (restore such backups with --paranoid-mode); the only live run's log was
withdrawn, and no rerun exists. U8-05: the 14 Dec live runs showed no security impact. U6-01, U7-02, U8-06 and U12-04 are
non-security bugs (opt-in, dom0-only trigger, passwordless root by default).

## Evidence notes

- Raw logs that don't exist any more: U6-01 finder logs (named in findings.json, missing from the lane folder); U7-02
  verifier log part-a-u7-02.log (lanes4 or the aws4 lab, unreachable); U8 harness output (none kept); the EXP-U8-ver live
  log (withdrawn by EXP-U8-sub, not used). The pages say so where it matters.
- Recovered and published for the first time: the U7-02 raw logs and scripts from the bare-metal host.
- Scrubbing: perf3bm -> `<bare-metal-host>`, EXP-U7 -> U7 in logs and scripts; e2e-u7-* qube names kept in the raw logs
  (tracker convention) and shown as `other-dvm` in the one README excerpt, with a note.
- Writer note: no proof-of-concept code was opened. The U8 harnesses are not copied; the pages point to the work mirror
  README only. The scripts copied into the three proof folders are functional tests of non-security bugs.

## Checks

- `render_md.py --check`: 0 errors, 0 warnings on all four new pages. The coverage page reports 1 error and 7 warnings,
  identical on the base version (pre-existing; none on the edited rows). Renders looked at: notes page desktop light,
  U7-02 record phone light; tables and code blocks scroll sideways on phones, as elsewhere in the tracker.
- style-check `--kind issue` on all four pages: 0 FAIL, 0 WARN on the final texts. On the coverage page it reports 17
  findings (11 FAIL, 6 WARN: no disclosure line, "nested lab", a lab qube name, a version read as an IP address, long
  sentences), identical on the base version; none is on an edited row, so they are left for the documentation lanes.
- Scan of docs.patch for lab host names, IP addresses, instance IDs, lane names and token patterns: none.

## Council

Item FINDINGS-HELD-EVIDENCE-A2, kind prose, author anthropic/claude-opus-5-5 (the model that wrote the texts). Critic and
reader in every round: openai/gpt-6.3-astra (another family). The four pages went in as artifacts, docs.patch as context.

| Round | Result | Cuts proposed | Reader points that changed the text |
|---|---|---|---|
| 1 | clean | 64 | "none is a security issue" overstated; the bug count; "leave symlinks alone" was wrong; the U6-01 rerun wording |
| 2 | clean | 54 | the U8-03 hang stated as fact |
| 3 (last) | clean | 57 | the U8-03 table cell; precedence of the submission review for U8-03; U7-02 changed both settings at once |

Every cut is answered in that round's RESPONSES.md (accepted, adjusted or rejected with the reason). The final texts are
the round 3 cut texts except the cuts rejected or adjusted there and the three reader fixes. Records:
`/srv/lanes/council/FINDINGS-HELD-EVIDENCE-A2/round-{1,2,3}` on aws2 and `COUNCIL/FINDINGS-HELD-EVIDENCE-A2/` on the lab host.

## Models per step

- This lane: every page, README, table edit, fact check against raw logs and upstream sources, scrub and docs.patch by
  anthropic/claude-opus-5-5. The session started on anthropic/claude-fable-5-1 (writer gate: Fable 5.2 to Fable 5.1); Fable 5.1
  declined the first attempt while it read source reports, and the refusal fallback ran the work on Opus 5.5. No Fable
  5.1 text is in the deliverable.
- Text review: openai/gpt-6.3-astra (cut passes and reader tests in every council round).
- Source lanes (session counts from attribution.json of 14 Dec and RESUBMIT-20261214/opencode-sessions.json): EXP-U6 ran
  in seven sessions on Gemini 4 Carbon, Claude Fable 5.2, Claude Opus 5.5, Gemini 4 Neon and Kimi K3.1 Pro (the patch is
  dated inside the last session, Claude Opus 5.5); EXP-U7 Claude Fable 5.2; EXP-U7-ver Gemini 4 Carbon; EXP-U8 Gemini 4
  Carbon; EXP-U8-ver Gemini 4 Neon (96%) and Claude Opus 5.5 (4%); EXP-U8-sub Claude Opus 5.5; EXP-U12 Gemini 4 Carbon;
  EXP-U12-ver Claude Opus 5.5. The reused records (EXP-U40 Debian reruns, EXP-U53 Split Browser) list their own models.
- EXP-U8's finder and verifier were the same model family (Google); the notes page says so.

## Follow-ups, not fixed here

- The work mirror publishes `work/EXP-U6/live2/sys-net-q1.txt` with an AWS internal host name of the nested lab (an
  `ip-<address>.<region>.compute.internal` name that sys-net got from DHCP, in its first lines). The ops_sync scrubber misses
  such names. These pages don't link that file; the name is not repeated here because this folder is mirrored too.
- Table 1 of the coverage page is 931 px wide (render_md error, pre-existing).
- Four table 3 rows outside this lane's sources still have no proof: U2-04, U2-06, U9 L-03, U13-05.
- U8-03 has no clean live or harness output; any later claim about it needs a rerun first.

## Duplicates and queue

No queue item was prepared. FINDINGS-HELD-EVIDENCE queued nothing (JUDGE-QUEUE items, claimed, done and held checked at
19:2x UTC). The U8-05 proof was reused; no other existing proof covers U6-01, U7-02 or U12-04 (search of proofs/ READMEs;
the qubes-issues#11371-11372 proof covers firewall rules and tags only).
