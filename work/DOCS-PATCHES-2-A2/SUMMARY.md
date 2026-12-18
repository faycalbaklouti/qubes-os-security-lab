# DOCS-PATCHES-2-A2: rewrite of 23 patch-folder READMEs

All 23 pages were rewritten for clearer prose and a clearer rendered page, checked against the base commit, rendered, run through style-check and reviewed in two council rounds. Both rounds came back clean on every page. `docs.patch` applies to the base commit and reproduces the final pages byte for byte.

Base commit: `78290f01424a859cf0c82d01e5daa7f741d766f6` (tracker `main`, 18 December 2026 06:33 UTC). Apply with `git apply --binary docs.patch`: the base copy of `expansion/e3-contrib-mirage/README.md` holds a raw NUL byte, so git treats that file as binary.

This lane replaces DOCS-PATCHES-2. Its folder `R/DOCS-PATCHES-2/` didn't exist on the lab host or here, so nothing was reused.

## What changed on every page

- A plain title that names the main bug, and a lead of one or two paragraphs: what the patches fix, who is affected, whether it's a Qubes security bulletin issue, and how far the evidence goes (live, lab-assisted, container or source-bound).
- "The patches" as a two-column table (patch, what it fixes) that fits a phone.
- "Where they were sent": every issue, pull request and mail with its state on 17 or 18 December 2026, or "not sent" with the reason.
- "How they were tested", then the long per-patch notes, review records and stacking notes in folds whose summary says what is inside.
- One checksum line, and one disclosure sentence at the end: "Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand."

Every number, date, version, hash, command, link target and verbatim block of the base pages is still there (`work/preserve.py` against the base). The only intended removals are the internal audit IDs (`W2-*`, `M4-*`, `H03-*`, `QSTUB-*` and the like), which style-check flags as FAIL and the workspace rules say to strip.

| Page | Sections h2/h3 | Tables | Folds | Visible words | Notes |
|---|---|---|---|---|---|
| `expansion/e1-whonix-priv-browser` | 0/0 -> 4/7 | 1 -> 1 | 0 -> 2 | 577 -> 445 | Scope "inside one qube" in the title; tor-control-panel state |
| `expansion/e2-whonix-net-system` | 0/0 -> 4/15 | 1 -> 3 | 0 -> 2 | 678 -> 603 | AppArmor escape first; optional tools and packaging split into their own tables |
| `expansion/e3-contrib-mirage` | 0/0 -> 4/10 | 1 -> 3 | 0 -> 2 | 517 -> 587 | Mirage #238, #242, #243, #244 states; test table |
| `expansion/e4-qubes-extra` | 0/0 -> 4/12 | 1 -> 1 | 0 -> 2 | 766 -> 676 | Arch Linux key first, with ratings per patch |
| `expansion/v3-windows-gui` | 0/0 -> 5/0 | 0 -> 0 | 0 -> 1 | 259 -> 393 | What goes wrong, the fix, the approved PR |
| `final-completion-20261212` | 5/0 -> 6/0 | 4 -> 8 | 0 -> 3 | 1827 -> 1781 | Grouped by advisory; states corrected (below) |
| `frontiers` | 0/0 -> 6/14 | 1 -> 6 | 0 -> 2 | 1021 -> 1101 | Grouped by advisory 32 to 36 |
| `full-tcb-20261210` | 0/0 -> 3/0 | 1 -> 3 | 0 -> 0 | 228 -> 782 | Upstream state for all 19 diffs added |
| `linux-kernel` | 0/0 -> 5/0 | 1 -> 3 | 0 -> 1 | 576 -> 974 | XSA and PR states added |
| `post-saturation` | 0/0 -> 3/0 | 1 -> 2 | 0 -> 0 | 311 -> 587 | Index with the state of each folder |
| `post-saturation/p1-xen-419` | 4/0 -> 6/0 | 1 -> 4 | 0 -> 2 | 951 -> 1141 | IO-APIC crash first; XSA-549 |
| `post-saturation/p2-linux-618` | 2/3 -> 6/2 | 0 -> 2 | 0 -> 1 | 714 -> 1100 | Patch table; 6.18.66 note |
| `post-saturation/p3-qemu-902` | 4/0 -> 5/1 | 1 -> 4 | 0 -> 2 | 1344 -> 1203 | Default devices; why not sent |
| `post-saturation/p4-gui-x11` | 7/0 -> 12/6 | 8 -> 9 | 0 -> 1 | 4019 -> 4035 | Security status and QSB-132 first; data tables kept |
| `post-saturation/p5-ipc-userspace` | 9/0 -> 11/0 | 12 -> 12 | 0 -> 0 | 3139 -> 3152 | Three real bugs first; result tables kept |
| `post-saturation/p6-qubesd-net-whonix` | 4/0 -> 6/5 | 1 -> 2 | 0 -> 2 | 1183 -> 1134 | Upstream table; dropped changes listed |
| `post-saturation/pass2-unified` | 1/0 -> 4/3 | 1 -> 2 | 0 -> 1 | 1923 -> 2038 | Upstream table; advisory 17 |
| `qemu-upstream-master` | 0/0 -> 4/0 | 1 -> 1 | 0 -> 0 | 209 -> 314 | Where `01` went, why `02`/`03` weren't sent |
| `qwt-win64-upstream` | 0/0 -> 3/0 | 1 -> 1 | 0 -> 0 | 218 -> 548 | State of each QWT PR |
| `saturation` | 0/0 -> 4/8 | 1 -> 2 | 0 -> 2 | 1088 -> 1276 | Folder table; upstream per folder |
| `userspace-c` | 0/0 -> 6/0 | 1 -> 3 | 0 -> 0 | 855 -> 1250 | Upstream table; QubesDB and GUI daemon branch notes |
| `xen-qemu` | 0/0 -> 5/0 | 1 -> 3 | 0 -> 1 | 831 -> 1072 | Upstream table with XSA states |
| `xen-upstream-staging` | 0/0 -> 5/0 | 1 -> 0 | 0 -> 0 | 187 -> 423 | One section per fix with its upstream state |

The base pages mostly kept their structure in one large table, which is why the section counts start at 0. Pages grew where the base had no upstream state at all.

## Facts corrected or added, with sources

Upstream states come from `docs/submissions.md` (18 December 2026, 06:02 UTC), the upstream sections of the advisories (17 and 18 December) and `advisories/UPSTREAM-STATUS.md`.

1. final-completion `01`: qubes-issues#11391 was closed on 16 December by the merge of Frédéric Pierret's own fix, qubes-builderv2#275, and this audit's #273 was closed (submissions.md, advisory 63).
2. final-completion: arkenoi/liteqube#20, the maintainer's own fix, was merged on 14 December (advisory 64).
3. final-completion `14` and e1: Kicksecure/tor-control-panel#6 and #7 were closed by this audit on 16 December, because `org-ai-assisted/tor-control-panel#18` fixes the same bugs (submissions.md lines for #6 and #7).
4. final-completion `13`: the first report said the Whonix installer searched all of `C:\` for `VBoxManage.exe`. A live Windows 11 test didn't confirm that, so the page now says the installer ran programs saved in its start folder (`proofs/Whonix__Whonix-Installer__5/README.md`, `docs/not-sent-accounting-2026-12-12.md`).
5. linux-kernel and userspace-c: the bundled issues #11331 and #11330 were narrowed and no longer track every patch named after them; #11329 and #11327 were closed by this audit (submissions.md, advisory 28).
6. linux-kernel: qubes-linux-kernel#1426 was merged; #1427 was closed after marmarek applied XSA-546 himself; XSA-544 and XSA-546 ship with QSB-129, and on 18 December the kernels were in the R4.3 testing repositories, not in stable (UPSTREAM-STATUS.md, advisory 01).
7. userspace-c and p4: `qubes-gui-daemon` 4.3.20 reached the R4.3 stable repositories on 16 December (UPSTREAM-STATUS.md).
8. p4 and the post-saturation index: qubes-gui-daemon#193 was merged on 17 December, and the fix ships in 4.3.21 with QSB-132, in testing and not yet in stable (updates-status#7116, UPSTREAM-STATUS.md). The index no longer says "shipped".
9. p1, xen-upstream-staging and the index: XSA-549 fixed the IO-APIC crash on 11 December; no Qubes package carried it when advisory 45 was checked on 16 December.
10. p3: `SHA256SUMS.txt` lists 20 files and all 20 check OK (run in this lane on 18 December).
11. pass2: advisory 17 found that the effects the QubesDB `Q1` and `Q2` guards address don't happen in the daemon; the guards stay as clean-ups.
12. p2: `0002`, `0004` and `0005` were in the anonymous usbip RFC that the USB maintainer declined, and won't be sent again (`proofs/linux__usbip__stub-rx-vhci-four-fixes/README.md`).
13. e3: the base page had a raw NUL byte inside the `tr -d` example of the qubes-tunnel patch; it is now written `tr -d '\000'`, as in the patch.
14. qwt, qemu-upstream-master, saturation, frontiers, full-tcb, xen-qemu, e2, e3, e4: the upstream state of each item was added from the advisories and submissions.md (for example the PCI fix merged as qubes-core-admin#1009 with #11357 closed and in dom0 current-testing, per its labels).

## Not verified, kept as it was

1. full-tcb diffs `14` and `15`: the page keeps "No upstream submission is recorded". I didn't check whether Qubes has since applied XSA-545 and XSA-547 by other means.
2. p5: the replay line says `14/14 OK`, while the folder holds 15 `.patch` files. The count is the one recorded in the round-3 sign-off; I didn't re-run the replay.
3. full-tcb row `16`: securedrop-workstation#2070 and #2071 are kept as "related"; the relation wasn't re-checked.
4. e1 and final-completion: that `org-ai-assisted/tor-control-panel#18` fixes the same bugs with a more general design is taken from the closing record, not compared line by line.
5. The finding IDs `P4-0x` and `P6-x` stay: the advisories and file names use them. The `verify-*` names in p1 to p6 are the file names of the published review records under `verification/verified-patches/post-saturation/reviews/`, so they stay as references.
6. GitHub states after 18 December 06:02 UTC (the submissions.md snapshot) were not re-checked; the anonymous API quota was not used.

Follow-up outside this lane's files: advisory 65 still has the old `C:\` claim of item 4.

## Checks

| Check | Result |
|---|---|
| `work/preserve.py` against the base | No link, verbatim block, code span or number lost, apart from the internal audit IDs removed on purpose |
| `work/datecheck2.py` against the round-2 input | No date, version, issue number, code span or link lost in the round-2 cuts |
| `render_md.py --check` | 0 errors on all 23 pages (the base pages had 3) |
| Tables at 1280 px | 0 of 75 scroll sideways (base: 2 of 42) |
| Tables at 390 px | 33 of 75 scroll (base: 41 of 42). Most are the many-column result tables of p4 (8) and p5 (11); the others are in final-completion (4), xen-qemu (3), p1 (2), p3 (2), and one each in linux-kernel, pass2 and userspace-c |
| `style-check --kind issue` | 0 FAIL on all 23 pages (base: 1 to 65 FAIL per page) |
| `git apply --check --binary docs.patch` on a fresh copy of the base | Applies, and the result is byte-identical to the final pages |

`style-check` crashes on the literal `010.8.000.1` in e3 (a leading-zero IP address the qubes-tunnel patch rejects), so e3 was checked on a copy with that literal masked: 0 FAIL, 3 WARN.

The WARN classes on the final pages, with the answer:

| WARN | Count | Answer |
|---|---|---|
| W11 identifier_density | 239 | Patch notes name the files, functions, commits and branches a reader must find or type; the leads keep few, and the per-patch detail sits in folds and tables |
| S6 dash_semicolon | 68 | Mostly in the technical notes in folds and in table cells kept from the base; none left in the visible leads I touched |
| S11 parenthetical | 42 | Commit hashes, versions and dates in parentheses after the fact they belong to |
| S6 long_sentence | 37 | Mostly long technical notes in folds and table cells. Eight leads keep one long sentence that lists several parallel bugs (final-completion, frontiers, full-tcb, the index, p1, p5, saturation, userspace-c); both council rounds read them, and splitting them now would be new, unreviewed wording |
| W12 possessive | 13 | Six are on identifiers (for example "`sys-net`'s `dm-argv`", "`master`'s `.o` files") and came from the council's own cuts; they read clearly and stay as reviewed. The rest are two possessives in one technical sentence in p1, p4, p5 and pass2 |
| lead | 11 | The first sentence names the component the page is about (`bindp`, `xen-blkfront`, a version); that is the subject of the page |
| W5 intensifier | 1 | "seamless mode" in v3 is the Qubes Windows Tools feature name, not praise |

## Council

| Item | Pages | Round 1 | Round 2 |
|---|---|---|---|
| DOCS-PATCHES-2-A2-1 | e1, e2, e3, e4 | clean, 62 cuts, 0 open reader points | clean, 21 of 53 cuts taken |
| DOCS-PATCHES-2-A2-2 | v3, qwt, qemu-upstream-master, xen-upstream-staging | clean, 47 cuts | clean, 15 of 37 taken |
| DOCS-PATCHES-2-A2-3 | final-completion, full-tcb, frontiers | clean, 49 cuts | clean, 35 of 51 taken |
| DOCS-PATCHES-2-A2-4 | linux-kernel, xen-qemu, userspace-c, saturation | clean, 72 cuts | clean, 39 of 66 taken |
| DOCS-PATCHES-2-A2-5 | post-saturation index, p1, p2, p3 | clean, 84 cuts | clean, 32 of 54 taken |
| DOCS-PATCHES-2-A2-6 | p4, p5, p6, pass2 | clean, 100 cuts | clean, 62 of 83 taken |

Critic in every round and role (cut and reader): `openai/gpt-6.3-astra`, from the council `SUMMARY.md` tables. `--kind prose`, with the fact sheet `council-input/CONTEXT.md` and before/after screenshots as context.

Round 1: the cut texts were taken as the text, and a few facts the cuts had removed were put back (the main fix in several leads, the "no security impact demonstrated" marker, two test facts in p5, a list label in p4); each is answered in `round-1/RESPONSES.md`. Round 2 then reviewed those pages. To keep every sentence reviewed, each round-2 cut was either taken exactly as written or left out with its reason in `round-2/RESPONSES.md`, and no new wording was written after round 2, apart from removing one leading space in userspace-c. Records: `council/DOCS-PATCHES-2-A2-{1..6}/round-{1,2}/` here and in `COUNCIL/` on the lab host.

## Models used for each step

| Step | Model |
|---|---|
| Reading the base pages and sources, fact checks, corrections | anthropic/claude-opus-5-5 (this lane; the writer gate fell back from Fable 5.2, see `family.note`) |
| Writing all 23 pages, responses to the council | anthropic/claude-opus-5-5 |
| Council rounds 1 and 2, cut and reader roles | openai/gpt-6.3-astra |
| Render checks, style-check, patch test | tools run by anthropic/claude-opus-5-5 |

The lane transcript has 1,115 assistant messages, all from `claude-opus-5-5` (anthropic); no refusal fallback answered.

## Files here

`docs.patch`, `BASE.txt`, `FILES.txt`, `renders/` (desktop-light before and after, and phone-light after, for each page: 69 PNGs), `council/` (both rounds, with responses), `PLAN.md`, `NOTES.md`, this file, and `STATUS`.
