# DOCS-ADV-02-3-A2: rewrite of folder 02 advisories 46 to 65 and the folder README

This lane rewrote 21 user-facing pages of the public tracker (`advisories/02-outside-threat-model-worth-fixing/` 46 to 65 and its `README.md`) for clearer prose and a page that reads well on desktop and phone. It replaces DOCS-ADV-02-3, whose runner was lost on 15 December; its partial plan and council notes were reused where they still applied, and every file was read again at today's base.

## Deliverables

| File | What it is |
|---|---|
| `docs.patch` | `git diff` of the 21 files against the base commit, 2891 insertions and 1300 deletions |
| `BASE.txt` | Base commit `ad086bfd19df84e7bfc2449f6f7f26a26f632b25` (tracker `main` when the lane cloned it) |
| `FILES.txt` | The 21 changed paths |
| `renders/` | For each file: the desktop light screenshot before and after, and the phone light screenshot after (`<NN>-before-desktop-light.png`, `<NN>-after-desktop-light.png`, `<NN>-after-phone-light.png`; `README-*` for the folder README) |
| `RESPONSES-round-1.md` to `RESPONSES-round-3.md` | Answers to every council point |
| `NOTES.md`, `PLAN.md` | Lane notes per page (changes, corrections with sources, style-check warnings answered) and the plan |

`git apply --check docs.patch` passes on a fresh checkout of the base commit (run with `GIT_LFS_SKIP_SMUDGE=1`). The publisher applies it through the tracker gate. No file is renamed, moved or deleted.

## What every page got

Each page of 46 to 65 now opens with what breaks, who is affected and what to do, then says in its first lines that it is not a security vulnerability under the Qubes OS threat model, and why it is still worth fixing. Where a page holds a demonstrated security bug in optional, community or sibling software (49 for the opt-in `onion-grater` profiles, 53, 55, 56, 57, 58, 59, 62, 63, 64), the first lines give the four grounds (attacker, what they control, boundary, precondition, what was shown) and say why the page is in folder 02. Each page has a short status table, user steps before background, wide tables cut to two columns (several base tables were up to 1,490 px wide and failed the render check), long logs and review records in folds whose summary says what is inside, corrections stated in their current form, and a `Models used:` line.

Every fenced code block is byte for byte the same as in the base (checked by `factcheck.py` on all 21 files), and every link target of the base is still a link target. Lab host names, IP addresses of the lab, instance IDs and lane names don't appear (scan of all 21 files); the IP addresses on the pages are Qubes and Whonix defaults, loopback and public resolvers that the base already had.

## The folder README

The old "Key reports" table (48 rows, the longest 2,006 characters; the old README had 131 checker failures, 85 of them for dashes and 44 for model names) and the list of older reports are replaced by:

- a lead that says what most reports are (not vulnerabilities under the threat model, and why they are still worth fixing) and what the rest are (security problems below the folder-01 bar, with the opt-in features of the old scope line), that none is a QSB, and which bulletins fix bugs described here;
- two ranked tables in the root README's two-column layout: 12 reports that reach a default install and 13 about optional and community software, each row with rank, title, status, impact and how it was shown, and the ranking rule above each table;
- "All reports, by area": all 87 reports in 11 groups. The old index listed 64 of them (and the retracted 19); the 23 reports 66 to 92, added from 15 to 18 December, were missing;
- the bulletins section (anchor `#closest-official-qubes-bulletins-for-reports-in-this-folder` kept, linked from `README.md` and `advisories/README.md`), as a two-column table, with the two review files whose URLs name models in a fold;
- "Newer patches for older reports" and "Program counter control proofs" as short tables.

All 192 link targets of the old README are kept, and 40 were added. The few facts that only the old README carried (none of them on the linked pages, found by script) stayed in the index rows: `domain.c:931, 1116` (26), `remove-all` (33), `librpm` (35), `net.c` and `t1..t3b` (38), `std VGA` and `bind_pt_irq` (46), `mmu_pv.c` and 100% of the Xen and USB/IP files (48), the `qubesd` locking items, `pylint` and `97/97` (49), `-Werror`, `curl --fail` and `sshd` (54), Salt 3007 (56), and `QubesOS/qubes-issues#10525` (01).

## Facts corrected, with sources

| Page | Correction | Source |
|---|---|---|
| README | "65 specialist reports" became the 87 reports in the folder on 18 December | folder listing at the base commit |
| README | The bulletins note, "checked 8 December", now covers QSB-129 to QSB-132: QSB-130 fixes XSA-537 and XSA-538 of 80 and 81 (`xen-hypervisor` 4.19.6-8), QSB-132 fixes 08-MEDIUM in `qubes-gui-daemon` 4.3.21. The precedent table keeps its 8 December date and says so | `qubes-secpack` on the lab host (commit `d04c6386`, QSB-129 to 131), QSB-132 from raw.githubusercontent.com on 18 December (QSB-133 returned 404), pages 80 and 81, the folder-01 README |
| README row 64 | "the maintainer's open PR #20" became merged on 14 December | page 64, GitHub API (`merged_at 2026-12-14T13:47:18Z`) |
| README row 63 | #11391 closed by `qubes-builderv2#275` on 16 December; this audit's #273 closed | `docs/submissions.md` (11391 completed, 273 not merged), page 63 |
| README row 46 | 18 patches became 20 fixes (`0019`, `0020`) | page 46, `p3-qemu-902/README.md` |
| README row 62 | "nothing live" became: many items later run on Qubes OS 4.3.2, FreeBSD or Whonix | page 62 and its proof folders |
| README bulletins, 48 | "Source-bound only" now notes that `0009` and `0010` were also shown on bare metal | page 48, `proofs/linux__xen-blk__e2e-2026-12-12` |
| README rows 01 and 49 | The preload fix `qubes-core-admin#1015` was reviewed by ben-grande on 16 December and isn't merged | page 49, GitHub snapshot |
| README row 04 | `qubes-gui-daemon` 4.3.20 in the stable repositories since 16 December | page 04 |
| README row 60 | The Qubes pull requests were closed on 11 December, and the xen-devel RFCs had no reply by 17 December | page 60 |
| README row 21 | #11324 is closed | `docs/submissions.md` (not planned, self-closed) |
| 47 | The moved title-bar issue (08-MEDIUM) is fixed by QSB-132 on 17 December in `qubes-gui-daemon` 4.3.21 | QSB-132 text ("qubes-gui-daemon package, version 4.3.21") |
| 46 | The TRIM hang and two `usb-uas` faults listed as open are fixed by `0019` and `0020` | `p3-qemu-902/README.md`, review `fable-5-2-p1-0019-and-p3-0019-0020-review.md` |
| 48 | "No live reproduction" was wrong for `0009`, `0010` and `0013`, tested on bare-metal Qubes OS 4.3.2 on 12 December; `0009`, `0010` and `0013` went out as RFCs that day, and the USB/IP v2 series was declined | `proofs/linux__xen-blk__e2e-2026-12-12`, `proofs/linux__xen-gntalloc-x86__e2e-2026-12-12`, `ops/completion-2026-12-12/ACTIONS.md`, memory notes of 12 December |
| 49 | The `onion-grater` cross-workstation leak was shown live on bare-metal Qubes-Whonix 18 and reported as Whonix/onion-grater#15 with PR #16 on 16 December | `proofs/Whonix__onion-grater__16/qubes-whonix/README.md`, GitHub snapshot |
| 50 | The "Upstream" line listed six items that are other bugs in the same repositories; they are now under Corrections with their state | GitHub snapshot, `docs/submissions.md` |
| 51 | `tor-control-panel` PR #7 was tested live on 13 December; #6 and #7 were closed by this audit on 16 December as duplicates of org-ai-assisted/tor-control-panel#18; `systemcheck` #7 and #8 belong to 65 | `proofs/Kicksecure__tor-control-panel__7`, `ACTIONS.md`, memory notes of 16 December |
| 53 | No QSB because community templates aren't security-supported (marmarek on #11350); labels `P: major`, `security` | GitHub snapshot |
| 55 | The `09alpha` branch has the first fix commit as `a25784208b`, not `736a4b1654` | `advisories/WORKAROUNDS.md` section 22, DOCS-README-STATUS-20261217 follow-up |
| 56 | The withdrawn claim about the `git-qrexec` logger race holds only for dash; under bash it hangs (fixed by shaker#38). Nine upstream pull requests were tested on Qubes OS 4.3.2 from 12 to 16 December. `qubes-shared-folders#29` (released in v0.5.2), `ansible-qubes#23` and `qubes-pass#16` are merged | proof folders listed in `NOTES.md`, `advisories/UPSTREAM-STATUS.md`, GitHub snapshot |
| 57 | The Mirage firewall was booted as a PVH qube in Trace 51 (5 of 5 packets before, 0 of 5 after); `shared-memory-ring#45` closed, #241 merged, #243 and #244 not merged | Trace 51, `docs/submissions.md`, GitHub snapshot |
| 61 | `qubes-core-admin-linux#253` closed by this audit on 16 December; `qubes-builder-rpm#161` merged on 14 December; the `usb-proxy` regression was removed by marmarek's revert `9d4e53d7` on 15 December | `docs/submissions.md`, `ACTIONS.md`, memory notes of 15 and 16 December |
| 62 | `anon-gw-anonymizer-config#10` and `#11` closed by this audit on 16 December; `qubes-mirage-dnshole#12` closed as completed; several Whonix, Kicksecure, Gentoo and Wayland items were later run live | `docs/submissions.md`, proof folders listed in `NOTES.md` |
| 63 | #11391 closed by fepitre's `qubes-builderv2#275`; this audit's #273 closed in its favour | GitHub snapshot, `docs/submissions.md` |
| 64 | `liteqube#20` merged on 14 December; omeg's review state on `qubes-core-agent-windows#20` and `#21` | GitHub API, snapshot |
| 65 | The Whonix installer was run on Windows 11; `tor-control-panel#7` and `systemcheck#8` were tested live | `proofs/Whonix__Whonix-Installer__5__rework`, `proofs/Kicksecure__tor-control-panel__7`, `proofs/Kicksecure__systemcheck__8` |

## Not verified, kept as written

- Replies to the `xen-blkfront` and `x86/xen` RFCs of page 48: lore.kernel.org is behind a bot check from this host. The page claims none.
- Page 40 says no live Windows qube was tested, while `advisories/README.md` mentions later Windows 11 tests of single QWT steps. The folder README keeps page 40's wording.
- The precedent table of the bulletins section was not re-mapped against QSB-129 to QSB-132; it says so.
- Models of the finding and patch steps of 47, 59 to 65 aren't in the records, so those pages say "not recorded".

## Checks

| Check | Result |
|---|---|
| `factcheck.py` (code blocks byte for byte, every old link target kept) | OK on all 21 files |
| `render_md.py --check` | 0 errors on all 21. The remaining warnings are source-length heuristics ("table row is N characters long", and unbreakable runs that count link URLs). |
| Phone width, measured | No table, paragraph or page scrolls sideways at 390 px on any of the 21 pages (Playwright on the rendered pages; `render_md.py` measures only at desktop width). Fourteen pages had such tables before this pass; they were fixed with two-column tables, short labels in the first column, results written out, and long names moved out of cells. |
| `style-check --kind issue` | 0 failures on all 21. The folder README has 0 warnings. The warnings on 46 to 65 are answered per page in `NOTES.md`: mostly W11 (file, function and option names are the facts readers match) and S11 parentheticals holding exact paths. |
| Visual check | By eye: the README at desktop and phone width, light and dark, folds closed and open; the top of every page at desktop light width; the phone layout of the README and of the seven pages whose tables changed most; dark mode on two pages. Every page's after-screenshots are in `renders/`. |

## Council

Round 1, prose, on the combined `docs.patch`: clean. The cut critic `openai/gpt-6.3-astra` proposed 35 cuts; 23 were taken (10 with a wording change), 1 in part, and 11 were not taken, with a reason each, mostly because they would have removed the required "not a vulnerability, and why still worth fixing" statement or a lead that says what breaks. The reader, `openai/gpt-6.3-astra`, restated the change and found three inconsistencies, all fixed (48 omitted the bare-metal test of `0013`, 49 omitted the live Whonix test in two places, and the README split-gpg2 advice missed approved decryption prompts). Answers: `RESPONSES-round-1.md`.

Round 2, on the revised patch: clean. The cut critic `openai/gpt-6.3-astra` proposed 40 cuts; 34 were taken, some in part or with a wording change, and 6 were not, each with a reason. The reader, `openai/gpt-6.3-astra`, restated the change and raised three points, all fixed: page 49 now opens its placement paragraph with its one exception, and the README index rows for 61 and 34 now say that the grant-page exhaustion was calculated and not run live, and that the fix for the three other `onion-grater` profiles is still an open pull request. Answers: `RESPONSES-round-2.md`.

Round 3, the last round the council allows, on the patch after round 2: clean. None of its 20 cuts was applied: they are wording changes only, and taking them after the last round would leave text that no round judged. The reader's three points were factual corrections and were applied after the round, and nothing else changed: page 58's placement sentence now says the bulletin folder covers default or very common installations, page 58's opening advice adds checking which key a decryption prompt names, and the README's xenstore row keeps page 60's wording (a harness-measured stall of about 30 seconds, and 12 GiB filled in about 30 minutes at the calculated rate). Answers: `RESPONSES-round-3.md`. The council records are in `COUNCIL/DOCS-ADV-02-3-A2/round-1` to `round-3` on the lab host, with each round's `RESPONSES.md`.

## Models

| Step | Model |
|---|---|
| Reading, fact checks, corrections, page text and structure of all 21 files, tools of this lane (`build.py`, `factcheck.py`, phone-width probes) | Claude Opus 5.5 (`anthropic/claude-opus-5-5`), this session, with no refusal fallback |
| Council round 1, cut pass and reader | GPT 6.3 Astra (`openai/gpt-6.3-astra`) |
| Council rounds 1 to 3, cut passes and readers | GPT 6.3 Astra (`openai/gpt-6.3-astra`), the first critic of another family that council.py picks; no other critic was needed |

The `Models used:` line of each page names Claude Opus 5.5 for the text; the judge adds the reviewing models from this table.

## Follow-ups for other owners

- `advisories/README.md` says folder 02 has 76 reports "as of 16 December"; it has 87.
- `style_check.py` crashes (exit 2) on a leading-zero IPv4 address such as `010.8.000.1`; page 57 writes it with HTML entities for the dots.
- `advisories/UPSTREAM-STATUS.md` links its "xen-netfront reads RX responses twice" entry to advisory 48, which never documented that finding.
- Page 37 says the `bind_pt_irq` bug was checked by source review and `pahole` only, while Trace 48 has a booted proof.
- `render_md.py` measures table width only at desktop size; a phone-width measurement would catch the tables fixed here.
