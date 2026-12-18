# DOCS-PATCHES-1-A2: rewrite of the 23 patch-note pages

Result: done. All 23 pages of the brief are rewritten, and `docs.patch` applies cleanly to base commit `62a8ab8009fe320b2d90c3d4674b6c5e5c424d88`, the tracker's main at 08:43 UTC on 18 December. Diff: 23 files, 2111 insertions, 770 deletions; `docs.patch` sha256 `cf21154e7af158bc0b5ef2c20f5a16a018215469c6bdf0715fd81880030c1394`. The tracker's push gate refused the first version over one issue link. The next section has the fix and the gate checks, which now pass.

Nothing was pushed, committed on the lab host, posted or mailed, and no subagent was started. No PR, issue, comment or mail was prepared, so the duplicate-submission check doesn't apply. The predecessor lane DOCS-PATCHES-1 left no folder on the lab host, so the rewrite starts from today's main.

## Push gate fix (18 December 2026)

The docs publisher accepted the first `docs.patch` (sha256 `847f4888…`, on base `e46429b0`) after its three part councils, but the tracker's push gate refused it. The gate's first check, `verification/maintainer-triage/check_index.py`, printed `FAIL: linked issues: missing=[], unexpected=[10534]`. The check allows a full `https://github.com/QubesOS/qubes-issues/issues/<N>` URL in a tracked `.md`, `.log` or `.txt` file outside `proofs/`, `advisories/`, `docs/audits/`, `ops/`, `skills/` and `work/` only for its eight OTHERS issues and the issues that docs/submissions.md lists as ours. My rewrite of `patches/verified/ecosystem-xenstored-20261211/qubes-core-pr-queue/README.md` had turned the plain reference `qubes-issues#10534` of the base page into such a link.

The fix, made in a new clone of the tracker:

1. The patch moved to today's main, `62a8ab80`. None of the 23 pages, docs/submissions.md or check_index.py changed in the 13 commits since `e46429b0`, and the patch applied without conflict. With it applied and staged, check_index.py printed the gate's FAIL line again.
2. On the PR-queue page, "Related: qubes-issues#10534 (the same fix was proposed there)." is plain text again, exactly as on the base page. check_index.py found no other link outside the allowed set.
3. docs.patch, BASE.txt and FILES.txt were written again. The new patch differs from the approved one only in that line and in the blob hash on that file's `index` line, and FILES.txt lists the same 23 files. No wording changed, so no council round ran, as the resume note allows.

The three read-only checks that the gate runs before it commits all pass on a fresh scratch clone at `62a8ab80`, with the new `docs.patch` applied and `git add -A` run first (23 files staged, none untracked). The script is `gate_check.sh`, and its full output, with host and boot id, is `gate-check.txt` in this folder:

```
$ python3 -B verification/maintainer-triage/check_index.py
PASS: 85 linked issues (including log-only #9084), 7427 local review links present, GUI fix coverage truthful
NOTE: this check does not prove any issue, build any patch, or replace before/after tests
exit: 0

$ python3 -B -m pytest -q -p no:cacheprovider verification/maintainer-triage/test_index.py
..............                                                           [100%]
14 passed in 7.82s
exit: 0

$ python3 -B verification/maintainer-triage/secret_scan.py
PASS: 23 staged/outgoing paths scanned; no credential or VM machine-ID patterns matched
exit: 0
```

Main without the patch passes check_index.py with the same 85 linked issues and 7367 local links. So the patch links no issue outside the allowed set, and its 60 extra local links all resolve. The gate's last check before the push looks for the exact secret values, which only the gate holds, so it didn't run here.

The changed page was checked again. style-check gives 0 FAIL and the same 23 WARN as before, answered by kind below. `render_md.py --check` gives 0 errors and 0 warnings, and `preserve.py` reports no lost block or link against the base page. I took the page's two after-screenshots in `renders/` again and looked at them on desktop (light and dark) and phone (light): the reference shows as plain text and nothing else moved. On the new base, no tracked page outside `work/` and `ops/` links into an anchor of the 23 pages.

## Council

The 450 KB diff was split into three items of similar size, so that no critic call came near its time limit, as the sibling docs lanes did. Each item had one critic from another model family per round, GPT 6.3 Astra (cut pass and reader test), with the fact sheet `CONTEXT.md` and before and after screenshots as context.

| Item | Pages | Round 1 | Round 2 | Round 3 |
|---|---|---|---|---|
| DOCS-PATCHES-1-A2-1 | patches/README, WITHDRAWN, backports, third-pass, fourth-pass, core-admin-evidence, verified/README | clean, 27 cuts | clean, 37 cuts | clean, 31 cuts |
| DOCS-PATCHES-1-A2-2 | the eight first-pass evidence pages | clean, 33 cuts | clean, 50 cuts | clean, 24 cuts |
| DOCS-PATCHES-1-A2-3 | the eight pages under verified/ subfolders | clean, 29 cuts | clean, 31 cuts | clean, 26 cuts |

Every round had 0 open reader points. Every cut has an outcome in that round's `RESPONSES.md` (applied, applied with a change, or rejected with the reason). The reader questions led to these fixes: the retraction note in the README, the dated later states in the withdrawal tables, "applied on 30 November 2026" for the `git am` checks, the QubesDB link, the scope of the kernel patch on the stubdom page, the apply-order wording on core-python, patch 39 on the ecosystem page, the stub gpg on the split-gpg page, and missing full stops after parentheses. Round 3 was the last: its cuts were taken exactly as written or rejected, and no new wording of the author's was added after it. Records: `COUNCIL/DOCS-PATCHES-1-A2-{1,2,3}/round-{1,2,3}/` on the lab host.

## How the rewrite was done

- Verbatim log and trace blocks were never retyped: `assemble.py` inserts each fenced block of the base page byte for byte. `preserve.py` then checks every page against the base for lost blocks, links, code spans, numbers and anchors. The final run reports no lost block and no lost link on any page; the code spans and numbers it lists are the rewordings recorded below (for example `0010,0017,0018` written as `0010`, `0017` and `0018`, or `133★` written as 133 stars).
- No other tracker page links into an anchor of these 23 pages (searched all `.md` files outside `work/` and `ops/`), so headings could change.
- Dense tables that scrolled sideways, several of them on desktop too (WITHDRAWN, third-pass, qrexec, qubesdb, gui-agent, ecosystem), became sections with one heading per patch or finding, lists, or two-column tables built from the exact cell text. `measure.py` at 390 and 1280 px: no table scrolls on any of the 23 pages (before: 31 tables scrolled on a phone and 8 on desktop).
- Two tables of the base were broken by a blank line, so GitHub showed their last rows as plain text: the first withdrawal table of WITHDRAWN.md (rows 10, 17, 22, 24, 25) and the table of expansion/README.md (the c3 row). Both are fixed.
- Every page ends with `Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.` and `Written with AI assistance.`, as on the sibling pages already rewritten.

## What changed per page

| Page | Change |
|---|---|
| `patches/README.md` | New lead and alert; the 2-column index table became short sections per folder; new issue status table (18 December); the counts of post-saturation and saturation corrected |
| `patches/WITHDRAWN.md` | Lead on the withdrawal and the replacements; the broken 4-column table rebuilt as two 2-column tables of all 18 bundles; the 18 SHA-256 digests moved to a `sha256sum -c` block (all 18 match the files); repaired patches as sections with their upstream state; later states dated inside the rows |
| `patches/backports/README.md` | Lead, the patch as a numbered list, the upstream fix with its release to `current` |
| `patches/core-admin-evidence.md` | Lead, results as two short sections, the source report linked |
| `patches/core-agent-admin-client-evidence.md` | Lead, status table, lab paths replaced by the published reports, findings as sections, ten verbatim runs folded |
| `patches/fourth-pass/README.md` | Lead and alert, upstream fixes, the 26 rows grouped by state, later PRs per patch, two audit IDs replaced by descriptions |
| `patches/gui-agent-evidence.md` | Lead, status, the key-value table as paragraphs, 15 findings as sections, lab provider name removed |
| `patches/gui-daemon-evidence.md` | Lead, status with QSB-127 and the three PRs, findings F1 to F8 as sections with their failing tests, model names out of the prose |
| `patches/qrexec-evidence.md` | Lead, status with qubes-core-qrexec#256, findings F1 to F9 as sections, four verbatim runs folded |
| `patches/qubesdb-linux-utils-evidence.md` | Lead, status with qubes-core-qubesdb#88 and #89, findings as sections, five verbatim runs folded |
| `patches/split-gpg-evidence.md` | Lead, status table with split-gpg#125, commits as a list, fixes of split-gpg2 as a list, runs folded |
| `patches/stubdom-virt-evidence.md` | Lead, status, commits as a list, bold-label bullets made plain, the stubdomain results table as a list |
| `patches/third-pass/README.md` | Lead and alert, upstream fixes, a short summary table, one section per patch, narrower result tables |
| `patches/u2f-usb-evidence.md` | Lead, status with upstream PR #64, bold-label bullets made plain, runs folded |
| `patches/verified/README.md` | Lead; the overview and expansion lists; companion and bundle list with states; the long apply rules as one section per repository; build bullets; the review details in a fold |
| `verified/baremetal-and-community-20261211/README.md` | Lead, one section per file with its upstream state, diff count corrected |
| `verified/core-python/README.md` | Lead, one section per issue with its PR, apply order, the rebase history as dated paragraphs, review records in a fold |
| `verified/ecosystem-xenstored-20261211/README.md` | Upstream items list, the 5-column table split into 13 two-column tables by project |
| `verified/ecosystem-xenstored-20261211/qubes-core-pr-queue/README.md` | Lead, one section per patch with the PR it became |
| `verified/expansion/README.md` | Lead, one section per subfolder, broken row fixed, model names out of the prose |
| `verified/expansion/c1-top-community/README.md` | Lead in short sentences, one section per patch, upstream items, review records in a fold |
| `verified/expansion/c2-community-vpn-mirage-hardening/README.md` | The same |
| `verified/expansion/c3-community-salt-split-tools/README.md` | The same |

## Facts corrected, with sources

1. Post-saturation counts: patches/README.md said 90 files with `p1-xen-419` 18, `p3-qemu-902` 18 and `p5-ipc-userspace` 14, and verified/README.md said 91 in its build section. The folder has 94: 19, 13, 20, 6, 15, 6 and 15 (file listing at the base commit; the first bullet of verified/README.md already said 94 with this split).
2. Saturation count: patches/README.md said 132 files; the folder and verified/README.md have 133.
3. Bare-metal bundle: "Nine verified `.diff` files" and "9 diffs and 1 script" are 8 diffs and 1 script (file listing: 01 to 06, 08 and 09 are `.diff`, 07 is `.sh`; verified/README.md said 8 in another place).
4. `#11316`: fixed by Qubes in `qubes-gui-daemon` 4.3.20 (QSB-128), closed as completed (docs/submissions.md). The dated note that on 5 December `current` had 4.3.18 stays; the pages now add that 4.3.20 reached `current` on 16 December 2026 (advisory 04-MEDIUM, status of 17 December, updates-status#7078).
5. `11327-01`: "upstreamed in `v4.19.6-7` `0510-xsa543.patch`" now says that Xen fixed the grant part itself as XSA-543 (QSB-126) with the same check (advisories/retracted/README.md; root README, QSB-126 row). 4.19.6-7 had reached `current` by 15 December (root README).
6. Issue states added from docs/submissions.md (18 December 06:02 UTC): #11315 and #11328 closed as completed, fixed by QSB-129, no credit claimed (root README); #11317, #11326, #11327 and #11329 closed by this audit after their claims were retracted (advisories/retracted/README.md); #11322 fixed by qubes-core-qubesdb#86 (merged), in `qubes-db` 4.3.4; #11324 closed as not planned, qubes-desktop-linux-common#84 open; #11318, #11319, #11320 and #11321 open, with qubes-core-admin#1000 and #999 and qubes-core-agent-linux#705 and #704 open; #11325 open, qubes-vmm-xen#227 and #228 closed without merge; #11330 open with qubes-gui-daemon#191 open; #11331 open with qubes-core-qrexec#256 open; #11391 closed as completed; #11392 open; #11368 open with qubes-gui-daemon#198 open; #11367 closed as not planned with qubes-core-qrexec#260 closed; #11361 closed with qubes-vmm-xen-windows-pvdrivers#9 closed.
7. Pull requests named for patches only where title and commits match (GitHub snapshot of 04:40 UTC, commit headlines): split-gpg#125 for the `--trusted-key` change; qubes-core-agent-linux#710 for the IPv6-disabled rules; qubes-gui-daemon#190, #191 and #200 for F3, F6 and the cork commands of F7; qubes-core-qrexec#256 for F3 and F7; qubes-core-agent-linux#714 for the `meta l4proto` match; for the PR queue, #544, #199, #1014, #1015, #710, #711, #261, #262 and #88, all opened on 11 December 2026. Elsewhere the pages say "related" or list "Opened by this audit" for the repository.
8. Community repositories: Rudd-O/qubes-shared-folders#29, Rudd-O/ansible-qubes#23 and Rudd-O/qubes-pass#16 merged; James333666999/qubes-core-wg#2 merged with issue #1 closed; the open items of mirage-qubes, qubes-mirage-ssh-agent, shaker, qusal, qubes-screenshooter, qubes-keepass, securedrop-workstation, heads, whonix-firewall and others (docs/submissions.md).
9. The review-only candidate for #11318 "still requires ... before upstream PR": the page now says the fixes later went upstream as the PRs in the status table.
10. WITHDRAWN fourth-pass/16: "no completed post-fix run" stays for that patch; the row adds that a replacement passed 10,000 rounds in Trace 27 on 3 December 2026 (advisory 06-MEDIUM) and that QSB-129 shipped the fix on 11 December.
11. `git am` checks: "still applies to current upstream" now says it applied on 30 November 2026, the date of the second-pass `git-am-check.log` (a reader point in round 2).
12. The verified index now lists the folder `linux-usbip-v2/`, which it missed; the submission manifest records its mail of 12 December 2026.
13. Claims narrowed to their evidence: "live-verified replacement patches" (third pass, fourth pass, WITHDRAWN) and "All 25 patches above pass live Qubes OS 4.3.2 verification" (core-python) now say that live and nested-Xen runs after the fix are in the named traces; the split-gpg lead no longer says the tests used real GnuPG, because the gpg-sign test uses a stub gpg.
14. Wording: "duplicate static IPs" is now "duplicate manually set IPs", the Qubes term.
15. Lab identifiers: "AWS lab host" is the lab host, the host kernel `7.0.0-1018-aws` is "the Ubuntu cloud kernel 7.0.0-1018", "AWS keys" in a secret scan is "Amazon Web Services keys", and lab paths in prose became the published reports (`audit/phase1/*.md`, `audit/phase2/*.md`) or "stayed on the lab host and are not in this repository" (checked: no raw log of these runs is in the tracker). The audit IDs M4-01, M4-03, M4-04, M2-01 and W2-5-05 in prose became #11328 or plain descriptions (from advisory 06-MEDIUM and the coverage ledgers).

## What I couldn't verify, kept as written

- "100%" line-by-line coverage of the post-saturation lane, and "every valid defect has a replacement" (fourth pass): claims of the base pages.
- `git am --whitespace=error` for every patch, next to the three packaging patches that need `--whitespace=nowarn` (verified/README.md): both statements kept, the second as advice.
- Review counts of P1 (19 files) and P3 (20 files) against "18/18" in the review records; GUI agent finding 9h with 7 cases and 8 passed; the finding `H12-03` with files named `h12-04-*`; the note "Accepted as is" in the ecosystem table (rows 43, 44 and 54), whose meaning the base page doesn't say.
- Package repository states after the dates given (the pages date each state).
- The PR queue patch 03 against qubes-gui-daemon#200 is described as "fixes the abort in its own way", from the commit headlines only.
- "No suppressed warnings" for the builds (verified/README.md), next to `-Wno-unused-parameter` in the kernel `KCFLAGS`: both are in the base page.
- The "one exception" to applying core-python patches on their own covers both files of `11319` (`main` and `release4.3`); the base page counts it as one.
- "Where review found a bug, only `v2` remains" on the ecosystem page, while entries 39 and 53 are `v3`: both rows say so themselves.

## Style check and render check

`style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab` on every page: no FAIL in prose. The only FAILs are lab paths inside verbatim log blocks, which stay byte for byte as the brief requires: core-agent-admin-client-evidence 3, gui-agent-evidence 1, gui-daemon-evidence 3, split-gpg-evidence 1, u2f-usb-evidence 10. Each line number was checked to fall inside a fenced block.

The WARNs, answered by kind:

- W11 identifier density (most of them): these pages are patch notes; they name the files, functions, options and commands that readers search for, and the cell text of the base keeps them.
- S6 semicolons and long sentences, S11 parentheticals: almost all are in the finding paragraphs built from the base table cells, which keep the cell text so that no fact changes; sentences written for this rewrite were split where flagged.
- W12 possessives: the ones left are in cell text of the base (`parse_number`'s, `main()`'s).
- W5 intensifiers and lead warnings: fixed where flagged.

`render_md.py --check`: 0 errors on all 23 pages. Its WARNs are fences without a language on verbatim blocks (the fence lines stay as in the base), long table rows, and "unbreakable runs" that count link URLs; `measure.py` shows that no table scrolls.

The screenshots of every page were looked at on desktop and phone, light and dark, with folds closed, and with folds open for the evidence pages.

## Models

| Step | Model |
|---|---|
| Reading the pages and sources, fact checks, the rewrite of all 23 pages, the answers to the council, renders and checks | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), first session; the writer gate chose it because Fable was unavailable at the start |
| Council critic, rounds 1 to 3, all three items (cut pass and reader test) | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Resume on 18 December: the move to base `62a8ab80`, the link fix, the gate checks, the re-render and the push gate section | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), resumed session; the writer gate chose it again because Fable was unavailable (`family.note`, 08:36 UTC) |

No refusal occurred in either session, so no fallback model answered any part. The resume ran no council round, because no wording changed. `council.py` ran with `--author anthropic/claude-opus-5-5`, the model this lane ran on, instead of the `claude-fable-5-2` of the brief.
