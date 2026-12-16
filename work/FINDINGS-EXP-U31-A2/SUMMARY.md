# FINDINGS-EXP-U31-A2: audit EXP-U31 (stubdomain kernel network path) written up for the tracker

Status: done, 16 December 2026. This lane continues FINDINGS-EXP-U31, which stopped on lanes4 after its council
round 3 (11 blocking points open, no docs.patch, no notes in its lane dir). It builds on that lane's round-3 drafts
and its round-1 file set, both kept as council inputs on aws, and closes the open points. Writer: Claude Opus 5.5
(the writer gate found Fable unavailable at 11:31Z).

## Deliverable

- `docs.patch`: `git diff --binary` with the new files added as intent-to-add, against `BASE.txt`
  (`29835fdd97f36b0dece313e19096ab456f2e37b2`). It only adds 37 files (19,406 lines); no existing file or index page
  is touched, so the documentation lanes still add the links. Checked in a clean worktree at BASE: `git apply
  --check` passes, and the applied tree is identical to the lane's clone. `git apply` warns about trailing
  whitespace on 6,762 lines: they are verbatim log lines and stay as recorded.
- `FILES.txt`: the 37 added files.
- No JUDGE-QUEUE item. None of the four findings is a security issue, so there is no advisory page and nothing to
  submit (non-security submissions are stopped, user decision of 14 Dec). FINDINGS-EXP-U31 queued nothing: no file
  in items, claimed, done, held, held-archive, held-released, prejudge or verdicts names EXP-U31.

## Pages

- `docs/audits/exp-u31-2026-12-14.md`: audit notes (what was audited, how, findings table, what the later checks
  changed, one section per finding, paths read clean, not assessed).
- `proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-net-path-audit/`: README.md and 36 raw files
  (11 live logs, 7 scripts, 14 source-check files, 4 kernel configurations).
- Finding 4 links the existing EXP-U24 folder `proofs/QubesOS__qubes-vmm-xen-stubdom-linux__r43-kernel-6.6.44-xsa-audit/`
  instead of copying it.

## Findings

| # | Finding | Verdict (verifier wins) | Tag | Where it went | Page sections | Source files |
|---|---|---|---|---|---|---|
| 1 | Priority VLAN tags stripped without a depth limit (CVE-2026-99805), 6.6.44 and `main` 6.18.62 | Source has no limit; 9 and 12 tags answered live with 6.6.44 on both systems and with 6.18.62 on the nested system; no security impact shown | `bug:low` | tracker only | audit notes, Finding 1; README section 1 | EXP-U31 finding-01/report.md, evidence/logs/{perf3bm-confirmation,netqube-4arm-u31,k61862-probe-u31,netqube-arm4-revert-u31}.log; EXP-U31-ver SUMMARY row 1, logs/02, logs/03 |
| 2 | USB/IP client trusts the packet count of a RET_SUBMIT reply (CVE-2026-31607), full flavor | Confirmed in the 6.6.44 source and a rebuild; `main` fixed; lowered from `bug:mid` by the verifier | `bug:low` | tracker only | Finding 2; README section 4 | finding-02/report.md, evidence/logs/binary-disasm-cve31607-full.log; EXP-U31-ver row 2, logs/02, logs/03 |
| 3 | An R4.3 kernel update needs `xen_privcmd.unrestricted` | The 6.6.164 test build needed it (A/B on the nested system); shipped packages work | none (maintenance note) | tracker only | Finding 3; README sections 2 and 3 | finding-03/report.md, evidence/logs/{k66164nc-emu-dm-console,topology-lab-k66164*,regression-u31-k66164}.log; EXP-U31-ver row 3, logs/01, logs/02 |
| 4 | xen-netfront leaks the skb on an overlong receive chain (CVE-2026-99057) | Confirmed in source; denial of service of one HVM only; duplicate of EXP-U24-01 | `bug:low` | already in the tracker (EXP-U24 folder) | Finding 4; README section 4 | finding-04/report.md, poc/01_netfront-diffs.txt, evidence/logs/binary-disasm-checks.log; EXP-U31-ver row 4, logs/03 |

Downgraded and refuted claims, on the audit page under "What the later checks changed": finding 2 `bug:mid` to
`bug:low`; offset wrap from the net qube not shown; the "about 3 s" PV boot window not measured (nested: link up at
25.2 s, gone by 98.0 s); "shipped kernel disassembled" was a rebuild; "USB detached cleanly on both systems" not
shown; the privcmd change "in 6.6.64 as 1879319d79f8" refuted (HTTP 404; it came in 6.6.130 as 1879319d790f and
1dacf6b3718a); "`main` 6.18.64 brings both network fixes" corrected (6.18.63 and 6.18.67). Checked and found clean:
"Other paths read in the code" (fix-table counts, configurations, bridge, sandbox, user space), with the items
confirmed by the 16 Dec source check kept apart from those that rest on the first pass only.

## What this lane changed against the stranded drafts

- Every cited line range, count and quote was checked against the files as published (EVIDENCE.md quotes them).
  Each published raw file was compared with its source in EXP-U31 or EXP-U31-ver: only the listed name
  replacements differ, and the three excerpts keep exactly the ranges the README names (lines 8-194; lines 1-57;
  lines 29-147 left out).
- Scrub: one upper-case lab host name in `scripts/run_bare_metal.sh` line 212 was replaced (`PERF3BM` to `BMHOST`),
  like the other occurrences. After that, no lab host name, lane name, lab path, instance ID or lab IP is left; the
  IPv4 addresses are the qubes' own 10.137.0.x, the Qubes DNS 10.139.1.x, broadcast and loopback.
- New own checks: `source/clean-paths-check.log` (16 Dec, R4.3 rootfs scripts, libvirt template, dom0 USB proxy,
  usb-import at the pinned commit, submodule pins, BusyBox version, branch heads) replaces the stranded lane's log of
  that name, which was lost on lanes4; `source/kernel-recheck.log` (6.6.129 has neither XSA-482 commit; a new bridge
  starts with spanning tree off). Scripts: `checks/clean_paths_check.sh`, `checks/kernel_recheck.sh` in this dir.
- Corrections: the fix table covers networking (xen-netfront included) and USB/IP code, not `drivers/xen`; the
  6.18.62 build does set the parameter (config line 374) although its console line is empty; the 98.0 s poll shows
  no device (`vif-state=none`), not state -1; the bare-metal service check used `test-svc-hvm`; all 123 reached CVE
  rows are built, so the blanket "code isn't built" elimination was dropped.
- Additions the council readers asked for: the privcmd parameter doesn't let the stubdomain harm other guests (commit
  message, and Qubes VM kernels already boot with it); USB attach and detach with the shipped package are listed as
  not tested.

## Checks

- `render_md.py --check`: 0 errors, 0 warnings on both pages. Desktop and phone screenshots were looked at; on a
  phone the wide tables of the README scroll sideways, as on GitHub.
- `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab`: 0 failures on both pages. One WARN on each,
  S6 long_sentence on the "Models used:" line. Answer: the line lists each step with its model in one sentence, the
  form of the sibling audit pages (for example `docs/audits/exp-u66-2026-12-15.md`), and the judges copy it as one
  line; it has no parentheses or semicolons left.

## Council (item FINDINGS-EXP-U31-A2, author anthropic/claude-opus-5-5)

- `PLAN.md` (layout option C, critiqued and chosen by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon in the
  stranded item's rounds 2 and 3, so no new plan round) and `PRIOR-ROUND3-RESPONSES.md` (answers to all 11 open
  blocking points and the non-blocking ones of FINDINGS-EXP-U31 round 3).
- Round 1 (prose, both pages): cut and reader by GPT 6.3 Astra, RESULT clean; `round-1/RESPONSES.md`.
- Round 2 (prose, both pages): cut and reader by GPT 6.3 Astra, RESULT clean; `round-2/RESPONSES.md`. The published
  pages are the round-2 cut texts with the restorations and deletions listed there (a downgrade verdict restored,
  the lead scoped to the test build, an attribution split, skimmed sentences removed, one untested case added).
- Records: `/srv/lanes/council/FINDINGS-EXP-U31-A2` on aws2 and `COUNCIL/FINDINGS-EXP-U31-A2` on the lab host.

## Models per step (from the transcripts)

| Step | Lane and time | Models that did the work |
|---|---|---|
| First pass: SRPM unpack, builds, fix table, call graph | EXP-U31 attempt 1, 14 Dec 06:36-07:23 | Claude Fable 5.2 (77 tool-use turns); Gemini 4 Neon and Fable through the gateway answered only with errors |
| First pass: live tests, bare metal, source reading, reports | EXP-U31 attempts 2, 3 and final, 09:55-18:10 | Gemini 4 Carbon (132 turns) and Gemini 4 Neon (81); Claude Fable 5.2 (23 turns, state recovery at the start of attempts 2 and 3); Claude Opus 5.5 (8 turns, state recovery and log reading). Kimi K3.1 Pro (14 messages) and Opus through the gateway answered only with errors, so they did no part of the step |
| Verification | EXP-U31-ver, 18:12-20:59 | Claude Fable 5.2 (56 tool-use turns) and Claude Opus 5.5 (15); GPT 6.3 Astra (9 messages) answered only with errors |
| Page drafts and own source checks (stubdom-repo-heads, privcmd-version-check, stable-6.18-check, headroom-check) | FINDINGS-EXP-U31, 15 Dec | Claude Opus 5.5, per its council records; its transcript is on the unreachable lanes4 and wasn't checked |
| Review of those drafts | COUNCIL/FINDINGS-EXP-U31 rounds 1-3 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (no valid answer in round 1; Carbon timed out in round 3) |
| Citation checks, new source checks, scrub fix, final texts, this summary | this lane, 16 Dec | Claude Opus 5.5 |
| Review of the final texts | COUNCIL/FINDINGS-EXP-U31-A2 rounds 1-2 | GPT 6.3 Astra (cut and reader passes) |

The pages carry this as: "builds, fix table and call graph of the first pass by Claude Fable 5.2, its live tests and
source reading by Gemini 4 Carbon and Gemini 4 Neon with a few turns by Claude Opus 5.5, verification by Claude
Fable 5.2 and Claude Opus 5.5, later source checks and text by Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4
Neon and Gemini 4 Carbon." No Gemini model wrote any page text or either of the two source checks this lane added.
The published scripts are the test harnesses of the first pass, kept verbatim as evidence.

## Left for others

- Index links (README.md, advisories/README.md) to the new pages: the documentation lanes add them.
- Untested scope, as both pages list it: frames that wrap a header offset, a USB/IP reply with a larger count, an
  overlong receive chain, the 4.4.0 package of `main`, Windows HVMs, USB attach and detach with the shipped package.
