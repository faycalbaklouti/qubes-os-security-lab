# DOCS-PAGES-A2: rewrite of 24 tracker pages

Result: done. All 24 pages in the brief are rewritten, and `docs.patch` applies cleanly to base commit `ad086bfd19df84e7bfc2449f6f7f26a26f632b25`. None of the 24 files changed on tracker main in the 4 commits after the base (checked against `origin/main` `6832f9fb0` on the lab host), so the patch also applies to today's main. Diff: 24 files, 1172 insertions, 750 deletions.

Every prose council round is clean: eight items, with a round 2 for six of them and a round 3 for one. Nothing was pushed, posted or mailed, no subagent was started, and no PR, issue or mail was prepared, so the duplicate-submission check doesn't apply. The predecessor lane DOCS-PAGES left only `files.txt` and `ext_inbound.py` in its lab folder, and its drafts were lost with its runner host, so the rewrite starts from today's main.

## What changed per page

| Page | Change |
|---|---|
| `audit/README.md` | New plain lead, folder table, the first-pass-notes warning as a short list, review-changes table |
| `docs/audit-completion-and-submission-manifest-2026-12-11.md` | Dated-record note with a pointer to `submissions.md`, a stale state fixed, three Message-ID tables narrowed so none scrolls on desktop, one "nested lab" reworded |
| `docs/aws-qubes-lab.md` | Header row for the key-value table, cloud provider name and two lab paths out of the prose, an em-dash sentence split |
| `docs/baremetal-xen-419-verification-2026-12-11.md` | Lead split into short sentences, a wrong row reference fixed, two wording tells removed |
| `docs/community-devuan-template-audit.md` | Lead bounded to what was checked, release and patch hashes moved from two over-wide tables into text blocks (the patch hashes in `sha256sum -c` form) |
| `docs/community-forum-audio-qube-policy-audit.md` | Lead bounded by the page's own disposable-tag exception, first sentence without code |
| `docs/community-qubes-core-wg-audit.md` | Upstream state added, the 5-column findings table split into two 3-column tables |
| `docs/coverage-ledger-2026-12-12.md` | Plain lead, phone-width tables, shorter sections |
| `docs/mirage-firewall-openbsd-flip-audit.md` | H1 first, lead bounded (packet tests and source review only, crash path named), upstream note with current states, stray second H1 removed and review sections nested under one H2, test addresses described by role, the "not tested" line pointed to the later bare-metal runs |
| `docs/not-sent-accounting-2026-12-12.md` | Dated-record note, "right now" dated to 12 December, internal lane names removed |
| `docs/qubes-issue-9717-dev-xen-permissions-research.md` | H1 first, sentence-case title, 11 bold-label items made plain, two over-wide tables narrowed, references to an unpublished work folder corrected |
| `docs/title-suffix.md` | Rewritten; the workflow text now says it also removes other `P: ` labels |
| `docs/uncovered-territories-coverage-2026-12-12.md` | Table 1 states updated to 18 December, table 1 narrowed from 6 to 4 columns, "Nested lab" renamed "Nested Qubes", "priority judge" reworded |
| `reproducers/H09-01-H10-01-live-chain/CORRECTIONS.md` | The five corrections as short sections with their decisive output |
| `reproducers/H09-01-H10-01-live-chain/README.md` | New title and lead with the fix status, bold-label bullets made paragraphs, 2-column result table, reclaim details folded unchanged, file table, staging names for the runner |
| `reproducers/README.md` | New lead and safety section, the 7-column ranked table made a 2-column table plus a fold with each folder's links, bold labels, dashes, audit IDs and lab paths removed from the prose, post-saturation list made short sections |
| `reproducers/fourth-pass/linux-xen-backends/m401-live/README.md` | New title and lead without audit IDs, file and run table, post-fix record and QSB-129 added, retraction kept, numbered steps |
| `reproducers/pc-control-proofs/README.md` | Plain lead, results with a pre-fix case table, long case list and tool internals folded unchanged, 4-column lane table made 2 columns with all 31 run commands in a fold |
| `reproducers/trace42-gui-p401/README.md` | New title and lead, expected-result table, safety list without bold labels, checksums as a `sha256sum -c` block |
| `reproducers/trace43/README.md` | New title and lead, the eight lab-assistance steps without bold labels, notes as paragraphs, checksums as a `sha256sum -c` block |
| `reproducers/trace44/README.md` | New title and lead, setup as paragraphs, step 1 block moved inside its list item, checksums as a `sha256sum -c` block |
| `reproducers/trace48-xen-vtd-bind-pt-irq/README.md` | New title and lead, result table, file table, "orchestrator" and dashes removed |
| `reproducers/trace49-qwt-wine10/README.md` | Title without a dash, plain lead, build table, runner named, limits section |
| `reproducers/trace50-qemu-master-xen/README.md` | Plain lead, result table, numbered steps, runner named |

Every page ends with `Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.` and `Written with AI assistance.`

## Facts corrected, with sources

1. The m401-live README said no post-fix record existed. Trace 27 (`traces/27-live-netback-m4-01-post-fix-10000-rounds.txt`, 3 December) is that record, and QSB-129 (11 December) ships the fix. Sources: the trace file, and advisory `01-in-qubes-threat-model-qsb/06-MEDIUM-xen-netback-multiqueue-mcast-double-free-and-panics.md` ("Fixed for users by QSB-129", "live post-fix update (3 December 2026)").
2. The live-chain README and the reproducer index now say both bugs are fixed. H09-01 is fixed in `qubes-db` 4.3.4 (advisory 18, status of 15 December). H10-01 is fixed as XSA-544 by QSB-129 (advisory `01-HIGH-dom0-kernel-xen-blkback-uaf.md`).
3. qubes-core-wg: upstream issue #1 is closed as completed, and the fix PR #2 is merged (`docs/submissions.md`, entry updated 14 December 07:22).
4. Mirage page: `mirage/qubes-mirage-firewall#239` is open, and `mirage/shared-memory-ring#45` and PR #46 are closed (`docs/submissions.md`). The "not tested: live Xen boot" line now points to the 11 December bare-metal sections and Trace 65 on the same page.
5. Manifest: "#45 and #46 ... both open" now says both were closed by 18 December (`docs/submissions.md`).
6. Uncovered-territories page: the table 1 state line said every PR was open. By 18 December, `qubes-core-admin-linux#254`, `qubes-app-linux-img-converter#27` and `qubes-anaconda-addon#30` were merged. `qubes-anaconda#42`, `qubes-qubes-release#38`, `qubes-builderv2#274` and issues `qubes-issues#11404` and `#11408` were closed (`docs/submissions.md`).
7. Bare-metal page: the caveat "on the last row" pointed at the wrong row after the Trace 65 row was added. It now names the unresolvable-name test. The round 1 critic found this, and I checked it against the table.
8. Audio page: "cannot list or inspect qubes whose `audiovm` is not `sys-audio`" is bounded by the disposable-tag bug in the page's own section 3. This fault was flagged in the old DOCS-PAGES round 1 critique.
9. Devuan page: "Nothing was added" is bounded to what the audit checked, and the one drift line it found is named (old critique).
10. Not-sent page: "In test ... right now" now says 12 December, and three lane names and one lane reference are gone.
11. 9717 page: `track-14/run_nested_xen_suite.sh` and `track-14/patches/` pointed to a lab work folder that isn't in the tracker (`git ls-files` has no `track-14` path). The page now says the script isn't published and links the published patches folder.
12. Title-suffix page (first turn): the workflow also removes other `P: ` labels (old critique).

## Could not verify, kept as is

- `docs/aws-qubes-lab.md`: the package list is the 9 December trace record. I didn't check the lab's current packages; the tracker's copy of AGENTS.md mentions Xen `4.19.6-7`. Its QubesDB note lists Trace 45, which ran after the 04:31 UTC restore. Whether the qubes it used were still running from before the restore wasn't checked, and a council reader asked the same.
- `reproducers/README.md`, ranked row 7, says "45 to 56 bytes", while advisory 18 now says "35 to 56". Not reconciled.
- The post-saturation section of `reproducers/README.md` says "all 75 advisories", while the pc-control page says 76.
- Whether `qubes-db` 4.3.4 has reached `current` (advisory 18 on 15 December: `current-testing` only).
- Whether the merged qubes-core-wg PR #2 is the same as the tested v2 diff. The page says upstream merged "the fix pull request" and makes no claim about identity.
- The 9717 page still cites work-folder paths (`logs/`, `bins/`, `opus-review/`) that aren't in the tracker.

## Checks

- `preserve.py` on all 24 pages: no fenced block or link target of the base is missing, and every block is byte for byte (some were moved or indented into a list). The removed code spans and numbers are intended: the audit IDs `M4-01`, `W2-x-01` and `XEN-419-M5-01`, two lab paths in prose, and three test IP addresses on the Mirage page, now described by role.
- Inbound anchors that other tracker files link to all still resolve: the manifest's late-December and mailed-patches sections, not-sent 3-A to 3-F, uncovered tables 2 and 3, bare-metal sections 3/4 and 13 to 15, and audio section 3.
- `render_md.py --check`: 0 errors on all 24 pages (13 errors on the base).
- Tables at 1280 px: 0 scroll sideways (12 on the base). At 390 px, 55 of 81 tables still scroll inside their own box, against 57 of 73 on the base; most are ledger tables with long code names. This is the main open item.
- Screenshots: I looked at desktop and phone, light and one dark sheet, folds closed, before the council and again after it.

### style-check `--kind issue`

0 FAIL on 21 pages. The 8 FAILs on the other 3 pages are all in text the brief keeps unchanged, or false positives:

- `reproducers/README.md` (5): `AWS` and two `/srv/qubes-lab` paths inside verbatim command blocks, and the test IPs `<public-ip>` and `<public-ip>` inside verbatim output blocks.
- `reproducers/H09-01-H10-01-live-chain/README.md` (1): `AWS` in a comment line of the verbatim command block.
- `docs/uncovered-territories-coverage-2026-12-12.md` (2): `e2e-2026-12-12` is part of proof-folder names in link targets, and files can't be renamed. `<public-ip>` is the `dnf5` version number, not an address.

WARN answers, by class, over all 24 pages:

- W11 identifier density (405): the identifiers are file names, commands, functions and package versions that readers of harness and ledger pages have to find or type. Every rewritten lead puts the behaviour first.
- S11 parentheticals (113) and S6 long sentences or semicolons (110): mostly in ledger rows and folded base text, where splitting would separate a value from its source. The new leads and new prose avoid them.
- W12 possessives (38): possessives on code names in kept technical text, such as `sys-audio`'s.
- Lead (6 pages: core-wg, 9717, title-suffix, m401-live, trace42, trace44): the first sentence names the qube, component or package the page is about, and rewording it would hide the subject.
- W6 (1, "As a result" on the 9717 page): kept base text.

## Council

The prose council runs its pages one after another with a 900 s limit per critic, so the 24 pages went into eight parallel items with one fact sheet (`council-input/CONTEXT.md`) and a before and after screenshot of each item's largest page. Records are on the lab host in `COUNCIL/DOCS-PAGES-A2-1` to `-8`, with `SUMMARY.md` and `RESPONSES.md` in each round folder.

| Item | Pages | Round 1 | Round 2 | Round 3 |
|---|---|---|---|---|
| A2-1 | manifest, title-suffix | clean | clean (manifest) | - |
| A2-2 | reproducer index, trace49, trace50 | clean | clean (trace49) | - |
| A2-3 | 9717, coverage ledger, audit README | clean | - | - |
| A2-4 | Mirage, uncovered territories | clean | clean (Mirage) | clean (Mirage) |
| A2-5 | not-sent, bare-metal | clean | clean (both) | - |
| A2-6 | pc-control, devuan, audio | clean | clean (pc-control) | - |
| A2-7 | lab, core-wg, trace43, trace44, trace42 | clean | - | - |
| A2-8 | live-chain README and CORRECTIONS, m401-live, trace48 | clean | clean (live-chain README) | - |

Every cut pass and reader test was done by GPT 6.3 Astra, with no refusal or timeout. Every reader restated its page, so there are 0 open points. I took each cut text as the page text. Where a cut removed a required fact, I put it back and sent the page through another round. The restores were a linked heading, the evidence-tier word "real", "In the flip" (twice), two function names, the observation sentence and the bold-label form. They are listed in the RESPONSES.md files. Round 2 also covered one sentence a round 1 reader asked for (the live-chain runner names) and two straightened apostrophes. The final page texts are exactly the cut texts of their last round.

## Model record

| Step | Model |
|---|---|
| Page rewrites, restructuring, fact checks, restores, the helper scripts in the lane dir | Claude Opus 5.5 (`anthropic/claude-opus-5-5`). The writer gate fell back from Fable 5.2 (`family.note`). All 164 assistant messages in the transcript are Opus 5.5. |
| Council cuts and reader tests, rounds 1 to 3 | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Gemini | Not used |

The first turn ended on a provider safety refusal of Opus 5.5 right after `CORRECTIONS.md` was written, and no fallback model answered. The orchestrator's check resumed the lane in a new turn.

## Deliverables

In `/srv/qubes-lab/runs/completion-20261212/DOCS-PAGES-A2/` on the lab host: `docs.patch`, `BASE.txt`, `FILES.txt`, `PLAN.md`, this `SUMMARY.md`, `renders/` and `STATUS`. `renders/` holds 72 PNGs: before and after desktop light, and after phone light, for each page. The council records are in `COUNCIL/DOCS-PAGES-A2-1` to `-8`.

## Follow-ups

- Make the ledger tables fit a phone (manifest, uncovered, not-sent, Mirage, devuan, audio). This needs its own council rounds.
- Reconcile "45 to 56" with "35 to 56" bytes, and 75 with 76 advisories, in `reproducers/README.md`.
- Refresh the lab page's package state from a current trace, and settle its Trace 45 wording.
- Publish the 9717 work-folder files, or drop the references to them.
