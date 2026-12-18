# DOCS-PROOFS-11-A2: 26 proof READMEs rewritten

`docs.patch` rewrites the 26 proof READMEs of the brief against tracker `main` at `81a0ce8d3fbb8cc3c5e3eca4894fdf01b14818c6` (BASE.txt, the lab checkout's detached HEAD, equal to GitHub `origin/main` at 2026-12-18T04:38:34Z; the lab's local `main` branch is 129 commits stale). It changes only those 26 README files: no file was renamed, moved or deleted, and nothing was committed, pushed or posted. The lab tracker's HEAD has moved to `cf83e1a8` since the base (8 commits, 18 Dec 06:27 UTC); none of them touches these 26 files, and `git apply --check` of `docs.patch` passes there. The predecessor lane DOCS-PROOFS-11 left no folder on the lab host or on aws2, so every page was written from its current version on `main`.

Every page now opens with what was shown, then the state of the upstream item on 18 December 2026 and, where the item moved on, a link to the newer record. Then come the results, how the test ran, versions, what was not covered, the protected models sections (unchanged), a `Models used:` line and `Written with AI assistance.` The shape is the one the other A2 lanes applied on `main` today.

## Checks

| Check | Result |
|---|---|
| Fact guard against `main` (`checks/guard.py`: every fenced block, models section, number, hash, code span and URL of the old page; every relative link resolves) | no fact lost. Two fences changed on purpose: the hand-written policy line on ssh-agent 20 and the topology line on miragevpn 25, whose lab qube names became roles in a sentence. The code spans that are gone are lab qube names (`e2e-l6-*`, `e2e-mv2-*`, `e2e-mv2t-*`, `e2e-mf241-*`, `e2e-k1a-shot`, `e2e-t6l-*`, `e2e-gxpriv-vm`), the never-published `logs/console-all-e2e-gx-pv.log`, `/srv/qubes-lab/runs/...` (now "paths under `/srv/`"), and `mremap(MREMAP_MAYMOVE \| MREMAP_FIXED)`, which outside a table is written without the table escape. The remaining "numbers" hits are comma artifacts (`2026,`, `1,`, `2,`, `21,`, `0,`) of numbers still on the pages |
| Protected `<!-- models: -->` sections | byte-identical to `main` on the 14 pages that have them |
| Incoming anchors | `#both-prs-together-on-current-main`, `#what-was-built`, `#where-it-ran` (243-244) and `#must-keep-working-...`, `#what-was-built`, `#where-it-ran` (dnshole 14) are linked from posted comments; all six headings kept word for word |
| `render_md.py --check` | 0 errors on all 26 (before: 13 pages had a table wider than the desktop view). 2 warnings: a 519-character row inside the protected models section of Heads 2280, and link markup in a table cell of 243-244 that renders as `#243` |
| Tables at 390 px (Playwright, folds closed and open) | every visible table fits. Before: 24 of 26 pages had a table that scrolled sideways, up to 960 px. The only table still wider is the protected models table of Heads 2280 (45 px), which must stay byte for byte |
| Tables at 1280 px | 0 px overflow on all 26 (before: 14 pages, up to 423 px) |
| `style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` (`--sec` on Heads 2280, firewall 242-mv2 and 243-244, whose items are `sec`) | 0 FAIL outside the protected sections, except `<public-ip>` on the three dnshole pages (see below); the security-grounds check passes on the three `sec` pages |

## Council

| Round | Patch (sha256) | Critic | Result | Outcome |
|---|---|---|---|---|
| 1 | `96d41323` | GPT 6.3 Astra, cut pass and reader test | clean, 0 open reader points | 31 cuts: 25 applied, 4 applied with a change (possessives on identifiers, a semicolon), 2 rejected ("This head is no longer the PR.", "That's why passthrough qubes work today."); three reader questions led to corrections (net-xen T5/T6 under stock, #244 "when DNS doesn't answer", "current main") |
| 2 | `9600135d` | GPT 6.3 Astra, cut pass and reader test | clean, 0 open reader points | 24 cuts: 23 applied, 1 rejected (the merge note in the 243-244 section that posted comments link); three reader questions led to new wording (the "current main" heading, the privcmd v2 hypercall row, "a blocklist bypass and the missing check on client source addresses" on dnshole 13) |
| 3 | `bab3597c` | GPT 6.3 Astra, cut pass and reader test | clean, 0 open reader points | 25 cuts: 24 applied, 1 rejected (xen-pt possessives); no author wording after this round; its three reader notes concern wording already on `main` and are follow-ups below |

Round 2 was run on the patch with sha256 `9600135d`, round 3 on `bab3597c`; the final `docs.patch` has sha256 `5a4b578811f4b56d917b2df9a21c4e3e6972a9d04dec9b4a14ad2bff1772fbde`. It equals round 3's cut text (`/srv/lanes/council/DOCS-PROOFS-11-A2/round-3/cut-docs.patch`, lab copy under `COUNCIL/DOCS-PROOFS-11-A2/`) except for the rejected cut, the git blob lines, the miragevpn cut that the tool had applied to a removed line of the patch, and two blank lines the tool left where it deleted a sentence. The answers to every point are in `RESPONSES-round-1.md` to `RESPONSES-round-3.md`.

## Skills

skills loaded: clear-human-communication, qubes-description-quality, qubes-submission-council, qubes-code-quality 2026-12-18T04:42Z (read; no code changed, and no repository guide exists for the tracker). No context compaction happened in this session.

## What changed per page

| Page | Change |
|---|---|
| linux xen-gntalloc-x86 | plain title; lead with both results; mail status; 5-column table narrowed to 3, patch subjects below it; Files says the whole-console log is not published |
| linux xen-net | lead; mail status; table cells shortened, exact strings in the paragraph below; normal-use checks as a list; short sections |
| linux xen-privcmd e2e | title marks the `mmap_resource` patch as the first version; status: `mremap()` fix mailed, v1 replaced by v2 before mailing; 4-column table narrowed; "what breaks" in its own section; the five traces folded under Traces; access paragraphs split |
| linux xen-privcmd v2 | mail status; the three traces folded; environment table became a list |
| linuxboot heads 2280 | lead with the security grounds of the issue; status with tlaurion's draft PR #2295; summary table with short cells, the exact markers and exit codes in a fold; the two screenshots embedded in a fold |
| linuxboot heads issue-2280 | the bare file list now says what each log shows; link to the QEMU record |
| OCaml harness (mirage-qubes#83, ssh-agent#19) | lead and a results table from the log; links to the current live records |
| mirage-net-xen ring and Ndpv6 | lead and status (both issues open); 5-column table narrowed, exact results as a numbered list; link to the rerun with shared-memory-ring#47; versions and files as lists |
| mirage-qubes 84-mv2 | title "split revision of 12 Dec"; status: pushed 13 Dec with the same trees, revised 16 Dec, link to `84-rework`; results table shortened, exact output as a list; hashes out of tables |
| mirage-qubes 84 | title "first head `96213ff1`"; status with the 13 Dec cut-down, #85 and the 16 Dec revision; table shortened, exact output as a list |
| firewall 241-randomconv | status: merged 13 Dec with this head, the merge commit builds to the same hash; qube names as roles; the two indented blocks are fenced `text` blocks with the same lines |
| firewall 242-mv2 | security grounds first (#238 `[sec:mid]`); status: never pushed, #242 closed in favour of palainp's #243 and #244; correction about #239; hashes out of tables |
| firewall 243-244 | grounds first; both PRs open; "main at the time" instead of "current main"; anchored headings kept; build table became a list; Not covered as a list |
| shared-memory-ring 46 | title "first head `7b0bbbc2`"; status: closed 16 Dec in favour of #47 (merged, closed #45); links to `46-v3` and `47-retest`; qube table became a list |
| qubes-screenshooter | title "(first version, 12 Dec)"; status: revised 16 Dec, link to `unstripped-send-v3`; 4-column table narrowed; contact sheet of the received files embedded; harness notes as a list |
| dnshole 13-mv2 | status: never offered, #13 closed for palainp's #14 (merged 15 Dec); table split into the probes that differ and those that don't |
| dnshole 13 | status: closed 13 Dec for #14 (merged 15 Dec, fixed #12); the two bypasses as a list, the rest in a two-column table; builds as a list |
| dnshole 14 | status: merged 15 Dec, #12 closed; anchored headings kept; "main at the time of the test"; probe names moved out of the tables |
| ssh-agent 20-mv2 | status: pushed 13 Dec with the same tree, rebased 16 Dec to the prefix check alone, link to `20-v3`; table narrowed, exact messages below |
| ssh-agent 20 | title "first head `8fda120b`"; status; table narrowed; short-command table became a list; the policy line in words |
| miragevpn 25 | status: revised 16 Dec to one commit with the tested tree, link to `25-rework`; sha256 values out of the table; topology in words; raw files as a list |
| rust-vmm 221 | says it is the mocked-run page the issue links; each log described from its own result lines; link to the live run |
| split-dm-crypt | lead says what breaks; status; the bold-label list became a plain Setup list; "nested lab" in plain words |
| t6-live Salt | plain lead; lab qube names replaced by the page's own `<tpl>` placeholder; table narrowed; link to the not-sent accounting |
| t6-live viewer | plain lead instead of a bold result line; the claim with links to `full-tcb/17` and section 3-C of the not-sent accounting; table narrowed |
| t6-live xen-pt | status: filed as qubes-issues#11403 (open), which links the page; cause paragraph split; tables narrowed, rootfs sums in a sentence; link to `full-tcb/18` |

## Facts corrected, with sources

| Page | Correction | Source |
|---|---|---|
| mirage-qubes 84, 84-mv2 | the split branch was pushed to #84 on 13 Dec with the same trees; the PR was revised again on 16 Dec (head `9675fafc`, `Flow.read_line` now uses `split`) and links `84-rework` | done notes MV2-mirage-qubes-84 and RESUBMIT-V3-mirage-mirage-qubes-PR-84; `84-rework` README; snapshot 18 Dec 04:40 UTC |
| ssh-agent 20, 20-mv2 | simplified branch pushed 13 Dec with the same tree; rebased on 16 Dec (head `55c6b132`) to the prefix check alone, so the length limit tested on the mv2 page is no longer in the PR | done notes MV2-mirage-ssh-agent-20 and RESUBMIT-V3-reynir-qubes-mirage-ssh-agent-PR-20; `20-v3` README |
| miragevpn 25 | revised 16 Dec to one commit `15cf74fd` with the same tree as the tested `f9fcab55` | done note RESUBMIT-V3-robur-coop-qubes-miragevpn-PR-25; `25-rework` README |
| screenshooter | revised 16 Dec (head `82c2a4b4`); the PR links `unstripped-send-v3` | done note RESUBMIT-V3-nil0x42-qubes-screenshooter-PR-4; snapshot |
| dnshole 13, 13-mv2, 14 | #13 closed unmerged 13 Dec in favour of palainp's #14, merged 15 Dec; #12 closed as completed; the mv2 branch was never offered | done notes MV2-T-mirage-dnshole-13-close, held MV2-mirage-dnshole-13; GitHub API; submissions.md |
| firewall 241 | merged 13 Dec 14:43 UTC with the tested head `48746c8`; the merge commit `80bdb884` builds to the same hash | GitHub API; 243-244 record |
| firewall 242-mv2 | never pushed; #242 closed unmerged 13 Dec in favour of palainp's #243 and #244 (open on 18 Dec) | done note MV2-T-mirage-firewall-242-close, held note MV2-mirage-firewall-242; API |
| firewall 242-mv2 | the page said the unresolved-drop choice "is asked in #239"; that question was never posted, and #239 now says #244 fixes points 1 and 2 | held note MV2-mirage-firewall-242; snapshot of #239 |
| firewall 243-244, dnshole 14 | "current main" meant main at the time of the test; both repositories moved since (`6188bf46`, 16 Dec; `0f72c419`, 15 Dec) | GitHub API, 18 Dec |
| shared-memory-ring 46 | closed 16 Dec without merging in favour of palainp's #47, merged the same day, which closed #45 | done note RESUBMIT-V3-mirage-shared-memory-ring-close-46; API |
| mirage-net-xen | the stock column showed T5 and T6 results, but stock run A stopped during T4; those values came from run B (with #46) | `netif-harness.log` lines 6-25 |
| heads 2280 | maintainer tlaurion opened draft PR #2295 on 15 Dec for #2280; the page's results cover our two patches, not #2295 | API; issue body (edited 18 Dec 03:26 UTC) |
| xen-pt Patch0005 | filed as QubesOS/qubes-issues#11403 (minor bug, open), which links the page | done note T6-live-stubdom-xen-pt-patch0005; snapshot |
| Linux pages | mail state: gntalloc and x86/xen mailed 12 Dec 16:02 UTC; privcmd `mremap()` and `mmap_resource` v2, netback and netfront 21:05 to 21:13 UTC; the v1 `mmap_resource` patch on the earlier privcmd page was replaced before mailing | `ops/completion-2026-12-12/ACTIONS.md` lines 324-325 and 409-412; done notes GX-*; GX-privcmd-fix2 summary |
| gntalloc-x86 | the page listed `logs/console-all-e2e-gx-pv.log`, which was never published | git history of the tracker (no commit has the file); PROOF-REPAIR-20261217 summary ("absent") |
| test models on all pages | named from the session records | `work/RESUBMIT-20261214/opencode-sessions.json` (model counts per session) and `RESUBMIT-ATTRIB/attribution-v1.json` |

## Not verified, kept or worded with care

- Replies on the Linux lists: the inbox isn't reachable from aws2, so the pages say only that the patches were mailed and when. lore.kernel.org answers with a bot check, so no archive links were added.
- The screenshooter page names the tested commit `4e93ca4` as before; the PR head before the 16 Dec push was `4f7b1153` (lease in the done note). Whether they carry the same change was not checked; the v3 record says the first run tested "the first version of this change".
- Test models where a lane had several sessions: GX-net3 ran a Kimi K3.1 Pro session (209 messages) and a Claude Opus 5.5 session (102); GX-privcmd a Gemini 4 Carbon session (109) and a Claude Opus 5.5 session (7). The records don't say which session ran which run, so the model lines name both.
- The three file-list pages (Heads issue-2280, OCaml harness, rust-vmm 221): the runs were made on 11 Dec by sessions no record names; the page model lines say so and name the TR-issues lane (Claude Opus 5.5) as the one that published the logs.
- `<public-ip>` on the dnshole pages is the test's stand-in for an internet host (the address the test net qube's DNS server gave `example.com`), not a lab address. It is kept, because the results are stated in it.

## Style-check warnings

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` (with `--sec` on Heads 2280, firewall 242-mv2 and 243-244): outside the protected models sections, FAILs went from 138 on all 26 pages (`main`) to 14 on 3 pages. The FAILs inside the protected sections are identical to `main` on all 10 pages that have them (32, 32, 34, 39, 18, 13, 13, 11, 19, 13): model names, lane IDs and record paths that the pipeline writes.

- FAIL "public IP address `<public-ip>`" (dnshole 13: 6, 13-mv2: 5, 14: 3): the test's stand-in for an internet host inside a closed test network (the address the test net qube's DNS server gave `example.com`), not a lab address. The results are stated in it, so it stays.
- WARN W11 identifier density (192): the sentences carry the exact package names, file names, hashes, rules and messages a reader has to find in the logs; many of them moved out of table cells so the tables fit a phone.
- WARN S11 parentheticals (57): mostly versions and log names in the environment and file lists, which are facts of the records.
- WARN "first sentence names code" (9): a branch name (`main`, `master`), the command the user runs (`qvm-block-split attach`) or the ioctl name on the privcmd v2 page; none of them names a file or function where words would do.
- WARN S6 (5): three semicolons in the dnshole 13 bypass list and the ssh-agent 20 note, and two long sentences (net-xen run B, dnshole 13-mv2 status). All five were in the text of rounds 2 and 3, which cut neither, so they stay rather than adding unreviewed wording.
- `render_md.py --check`: 0 errors; the 519-character row is inside the protected models section of Heads 2280, and the 64-character run in 243-244 is link markup that renders as `#243`.

## Follow-ups outside this lane

- Three reader notes of council round 3 concern wording already on `main`, which this lane left as it was because any change after round 3 would be unreviewed: the x86/xen row "right order in 16 of 30 boots" (the race was hit in 16 of 30 patched boots, always with the right order); the Salt page's "Re-running with `--max-concurrency 1` works", which the logs show only for the Whonix-like pair, not for the same-class pair (`salt-run2.log` has only the three parallel runs); and "both prefixes are rejected" on ssh-agent 20 (the frame is rejected with either prefix).
- `proofs/linux__xen-gntalloc-x86__e2e-2026-12-12/xen-1/README.md` still lists `logs/console-all-e2e-gx-pv.log`, which was never published.
- The protected models table of Heads 2280 has a 519-character row that scrolls on a phone; the pipeline that writes these sections could wrap long cells.

## Files in this lane dir

- `docs.patch`, `BASE.txt`, `FILES.txt` (the 26 changed files).
- `renders/<folder>/`: `desktop-light-before.png`, `desktop-light-after.png` and `phone-light-after.png` for each page.
- `PLAN.md`, `CONTEXT.md` (what the critic was given), `RESPONSES-round-1.md` and later rounds (copies of the answers in `COUNCIL/DOCS-PROOFS-11-A2/`).
- `checks/`: the final guard, `render_md.py --check`, `style-check` and table-width output, and the scripts (`guard.py`, `fill.py`, `measure_tables.py`, `cellwidth.py`).

## Models

| Step | Model |
|---|---|
| page text of all 26 pages: structure, prose, status lines, table work, the edits after each council round | Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, provider anthropic; all 799 assistant messages of this session's transcript are claude-opus-5-5, no refusal fallback ran; the writer gate chose it because Fable was unavailable: `family.note`) |
| fact checks (snapshot, API, queue notes, logs) | Claude Opus 5.5 (same session) |
| text review | GPT 6.3 Astra (COUNCIL/DOCS-PROOFS-11-A2 rounds 1, 2 and 3: cut pass and reader test each) |
| renders and checks | `render_md.py`, Playwright, `style-check`, the guard script of DOCS-PROOFS-05-A2 and this lane's `fill.py`, `measure_tables.py` and `cellwidth.py` |

The closing `Models used:` line of each page names the test models from the session records, "page text by Claude Opus 5.5" and "text review by GPT 6.3 Astra":

| Pages | Test model on the page |
|---|---|
| gntalloc-x86 (GX-misc), privcmd v2 (GX-privcmd-fix2), 241 (MF241), the three t6-live pages (T6-live), screenshooter (K1a), 84, 20, 46, 25, dnshole 13 (L6-e2e-mirage), 84-mv2, 242-mv2, 20-mv2, dnshole 13-mv2 (MV2), 243-244, dnshole 14 (MV2-T) | Claude Opus 5.5 |
| xen-net (GX-net3) | Kimi K3.1 Pro and Claude Opus 5.5 |
| privcmd e2e (GX-privcmd) | Gemini 4 Carbon and Claude Opus 5.5 |
| Heads 2280 (B2D) | Gemini 4 Carbon, Gemini 4 Neon and Claude Opus 5.5 |
| net-xen and Ndpv6 harness (EXP-U8-ver) | Gemini 4 Neon and Claude Opus 5.5 |
| split-dm-crypt (EXP-U13-ver) | Claude Opus 5.5 and Gemini 4 Neon |
| Heads issue-2280, OCaml harness, rust-vmm 221 | runs by a model no record names; logs published by Claude Opus 5.5 (TR-issues) |

`council.py` ran with `--author anthropic/claude-opus-5-5`, the model this lane ran on, instead of the `claude-fable-5-2` in the brief.
