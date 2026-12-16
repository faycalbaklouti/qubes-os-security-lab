# DOCS-ADV-01: rewrite of 22 tracker pages (active isolation reports, community VPN audits, retracted reports)

`docs.patch` holds the eight retracted pages, part E of the council split. Council round 9 found them clean, and the patch is byte for byte the part that round reviewed. It applies to tracker commit `2354e66956ce` (BASE.txt, the head of my clone), to the first base `6ba87e622e4e` and to the lab tracker's head of 23:30 UTC, `32b422b233e5`. None of the 22 pages differs between those commits. Size: 8 files, 519 insertions, 108 deletions.

The other 14 pages, parts A to D (folder 01 and folder 03), are held. The orchestrator allowed one more council round for them, and round 10 found 8 blocking points, so they are not in `docs.patch`. Their fixes are in `held/docs-held-A-D.patch`, which no critic has reviewed.

## Status: done for part E, parts A to D held

At 23:23 UTC on 15 December the orchestrator allowed round 10 for parts A to D, with one critic each, through a `GRANT-ROUND-10` file in each item's council folder. A part that still blocked was to stay out of `docs.patch`. Round 10 ran from 23:29 to 23:33 UTC on the tree that `delta-round9-to-final.patch` describes. GPT 6.3 Astra answered for every part, and every part blocked:

| Part | Pages | Round 10 |
|---|---|---|
| A | 00a, 01, 02 and 04-HIGH | blocking, 2 points |
| B | 05-HIGH, 05-MEDIUM, 06-MEDIUM | blocking, 3 points |
| C | 07-MEDIUM, 08-MEDIUM, folder-01 README | blocking, 1 point |
| D | the four pages of folder 03 | blocking, 2 points |
| E | the eight retracted pages | not run; clean in round 9 |

I checked all 8 points against their sources, and all 8 are valid. Each one is fixed in `held/docs-held-A-D.patch`. `RESPONSES-round-10-<part>.md` answers each blocking and non-blocking point with its source. As the orchestrator decided, no further round was run.

| Part | Page | Open point | Fix in the held patch | Source |
|---|---|---|---|---|
| A | 02-HIGH | the self-check hides that a qube's own `gui-override-redirect` wins over the default | the qube's own setting decides first; a qube without it follows the default of its GUI qube | WORKAROUNDS.md section 18.2 |
| A | 04-HIGH | "as soon as the Qubes daemon restarts", "then silently allows all outbound traffic", though both tests started the qube after the restart | "When the qube starts after that ..."; step 4 says that a qube that keeps running across the restart was not tested | Trace 10; proof of #1000-r2, "Not shown" |
| B | 05-MEDIUM | "save the rules again" would save `accept` for a named disposable that lost its inherited rules | check the rules first, and set them again if they were replaced | #999 proof, last limit; WORKAROUNDS.md section 4 |
| B | 05-MEDIUM | both command blocks name `sys-firewall` | a paragraph says to use the net qube that `qvm-prefs <vm> netvm` prints | WORKAROUNDS.md section 5 |
| B | 05-HIGH | "The bare-metal host has none", about an analog microphone | the host "used the PipeWire `Dummy Output` instead" | Trace 57; old page |
| C | 07-MEDIUM | flush and check "in `sys-firewall`" | in the qube's net qube, `sys-firewall` by default | the page's own command; WORKAROUNDS.md section 7 |
| D | VPN 02 | the `vpn-failclosed` check follows both kill-switch options | the systemd unit is checked as section 8, step 3 says | WORKAROUNDS.md 8 and 21B |
| D | VPN 02 | the `sys-dns` steps leave out the old redirect lines, the resolver and the packet check | a new step 1, the `tcpdump` check and a link to section 21A | WORKAROUNDS.md 21A |

The held patch also carries the non-blocking changes that the answers list, such as the shutdown before `reset` on VPN 01 and three sentences on 08-MEDIUM. `held/delta-round10-to-held.patch` shows every change since the tree that round 10 reviewed: 10 pages, 33 insertions, 25 deletions. Before parts A to D can be published, a critic has to review that delta or the held patch.

## Deliverables in this folder

| File | What it is |
|---|---|
| `docs.patch` | `git diff` of the eight retracted pages against BASE.txt (part E) |
| `BASE.txt`, `FILES.txt` | the base commit; the eight changed paths |
| `renders/<page>/` | for the eight retracted pages: `before-desktop-light.png` (the published page), `after-desktop-light.png` and `after-phone-light.png` (390 px), from the final tree |
| `held/docs-held-A-D.patch`, `held/FILES-held.txt` | the 14 held pages of parts A to D with the round-10 fixes, against the same base; not reviewed since round 10, not for publication |
| `held/delta-round10-to-held.patch` | the round-10 fixes alone |
| `renders-held/<page>/` | the same three screenshots for the 14 held pages, from the held tree |
| `delta-round9-to-final.patch` | every change between the trees that rounds 9 and 10 reviewed |
| `RESPONSES-round-7-<part>.md` to `RESPONSES-round-10-<part>.md` | answers to every point of rounds 7 to 10 |
| `REVIEW-GUIDE-round-9.md`, `REVIEW-GUIDE-round-10.md`, `FACTS-round-8.md` to `FACTS-round-10.md` | the guides given to the critics, and the sources quoted for rounds 8 to 10 |
| `REVIEW-GUIDE*.md`, `RESPONSES-round-3.md` to `-6-<part>.md`, `round-2-RESPONSES.md`, `delta-*` | inputs and answers of rounds 2 to 6 |
| `NOTES.md`, `PLAN.md` | lane notes, and the plan with its council round 1 |

The council records are in `../COUNCIL/DOCS-ADV-01/` (rounds 1 to 5) and `../COUNCIL/DOCS-ADV-01-A/` to `-E/` (rounds 6 to 10), each round with its prompt, the critiques, SUMMARY.md and RESPONSES.md.

## What changed, page by page

Only the rows for the retracted folder are in `docs.patch`. The rows for folders 01 and 03 describe the held patch.

All pages follow the plan chosen in council round 1 (option B): the effect in plain words first, with the four security grounds on active reports; then what to do; a short facts table; "What was shown, and what was not" as a table that keeps live, assisted, sanitizer, model and source results apart; then mechanism, evidence (decisive lines visible, long traces folded with a summary that says what they show), fix, upstream history, code-execution section, references and the model line. Internal finding IDs, lane names, lab host names and lab qube names left the visible text; model names appear only in the model line. Retracted pages open with the retraction and its reason. Tables fit a 390 px phone screen.

| Page | Main changes |
|---|---|
| 01/00a-HIGH Xen `ioreq` page | Lead with the grounds (compromised device-model stubdomain, its qube keeps a page that Xen reassigned, dom0 code execution only with a test helper in dom0). Internal IDs and an internal lab path out of the text. Upstream status dated 15 December 2026. |
| 01/01-HIGH dom0 `xen-blkback` | "Until an official Qubes kernel update ships" replaced by the QSB-129 update (three packages). Repository state of 15 December, including `6.18.68-1` in current-testing. `rpm -q` against `uname -r`, `kernel-612`, AEM reseal. |
| 01/02-HIGH popup border | Update instruction names dom0 and templates of interface qubes (QSB-128). "Checked only in Xvfb" replaced by the live Trace 43 re-check the page itself reports. |
| 01/04-HIGH named disposable firewall | The workaround example states its precondition (a single rule, `0 accept` or `0 drop`) and points to examples A and B of WORKAROUNDS section 4 for other rule sets. Restore row corrected from the bare-metal restore log. PR qubes-core-admin#1000 described. Lab qube names moved into the fold. |
| 01/05-HIGH microphone detach | Second bare-metal series added from the #198 proof (6 of 6 delayed detach, 1 of 6 audio after detach), both series in the lead. The checks and the restart are scoped to audio in dom0, the default, and say they were not tested with a separate audio qube. Two wide tables reshaped. KSM line. DemiMarie's comment on #198 quoted. |
| 01/05-MEDIUM expiring firewall rule | Timing worded as recorded ("after the restart and a 25-second wait"). Patch prerequisites per branch (two on `main`, one on `release4.3`; the live test used the earlier revision). PR #999 as it stands on 15 December: one smaller commit, a design question to the maintainer, and the live proof of both cases. |
| 01/06-MEDIUM `xen-netback` | Defects named in words instead of IDs. "Deterministically panicked" became "panicked" (one run). Precondition "at least 2 vCPUs", with the default. XSA-547 status corrected and updated: of the two netback fixes only XSA-546 is in `6.18.66-2`; XSA-547 is in Linux 6.18.68 and in the Qubes package `6.18.68-1` in current-testing. Distribution-kernel exception. Long code-location lists folded. |
| 01/07-MEDIUM firewall tightening | Lead "A compromised qube keeps connections that it opened before you tightened its firewall." Each port range paired with the port it misses. Run-in fragments became headings. PR #704 described with its unit-test-only parts. Withdrawn patch 05 placeholder noted. |
| 01/08-MEDIUM title-bar and frame clip | "Not tested" statements superseded by Trace 52 (comments inside verbatim blocks stay, with a note). PR #193 "open and in review", marmarek's review question in "The fix". Package state of 15 December. |
| 01/README | One table with 1,700-character rows split into a three-column ranked table, a bulletin table, a section per report, a precedent table, a code-execution fold and a retracted table. The 00a row and section say that the qube, not the stubdomain, keeps the page mapped. Trace 27 scope (multicast race live, the other two fixes in harnesses). Trace 46 coverage stated without the wrong count. Broken WORKAROUNDS anchor fixed. Open PRs named. Fix states dated 15 December. |
| 03/01-HIGH four VPN guides | Two-column summary table. Workaround link is section 8, step 2. Connection-clearing claim scoped, with 07-MEDIUM as counterexample. Kill-switch ordering worded as the ledger has it. |
| 03/02-HIGH 18 ranked guides | Overview table of all 18 guides. Evidence kinds kept apart (captures in `sys-net`, Trace 45 template checks, namespace model, source). Step labels and round names in plain words. Sections renamed. Dates spelled out. |
| 03/03-MEDIUM user-created VPN qube | Upstream status of 15 December. PR qubes-core-agent-linux#705 described from its proof (bare metal, 4 of 4 replies before, none after). HW42 quoted word for word. |
| 03/README | Reports table in two columns with a subsection per report. Star counts in words. Captures in `sys-net`. Notice as a plain paragraph. |
| retracted/README | Four-column table in two columns. Link to the wording before the rewrite (commit `32f9e19e`). |
| RETRACTED-00b, 00e | Retraction reason first; IDs out; evidence tiers in plain words; "a PVH test qube" for a lab qube name. |
| RETRACTED-00c | Title "Retracted QSB rating: ...". XSA-543/QSB-126 package state dated 15 December. XSA-552 of 15 December covers the time-area race and ships in Xen 4.19.6-9. |
| RETRACTED-00f | Six of the nine patches superseded (table with XSA and CVE): five by 12 December, the sixth by XSA-552 on 15 December. XSA-548 fixed the same defect as `11327-04`; the root cause is addressed by a follow-up commit in Xen staging. |
| RETRACTED-03 | Retraction scoped to this chain, with a pointer to the later live paranoid-restore issue qubes-issues#11412. Jinja2 sentence scoped to the tests. |
| RETRACTED-06, 19 | The claim that old links still work replaced (old paths don't resolve; the retracted files keep the old names after `RETRACTED-`, so a search finds them). Withdrawn patch placeholders stated. |

## Facts corrected, with sources

As above, only the corrections on retracted pages are in `docs.patch`; the others are in the held patch. The round-10 corrections are in the status table at the top.

| Page | Old statement | Now | Source |
|---|---|---|---|
| 01-HIGH | "Until an official Qubes kernel update ships" | QSB-129 packages `7.3.7-2`, `6.18.66-2`, `6.12.120-2`, only in the testing repositories on 15 December | qubes-secpack QSB-129; yum.qubes-os.org r4.3 index, 13:20 UTC |
| 01-HIGH, 06-MEDIUM, 01/README | (not stated) | current-testing also has `6.18.68-1`, built from Linux 6.18.68, which contains the XSA-544, XSA-546 and XSA-547 fixes | repo index 13:20 UTC; kernel.org `ChangeLog-6.18.68`; qubes-linux-kernel `stable-6.18` commit `5545bd8` |
| 06-MEDIUM | "Until a Qubes kernel ships commit `d369d8cad458`" | stable commit `b3ac1cb3df61` in Linux 6.18.68, package `6.18.68-1` in current-testing | same |
| 06-MEDIUM | "deterministically panicked" | "panicked" | Trace 25 records one run |
| 02-HIGH | checked "only in Xvfb, not on a live dom0" | live re-check of 4.3.20 in Trace 43 | the old page and Trace 43 |
| 04-HIGH | restored backup "fails open", "unit test, not live" | stock backup omitted `firewall.xml`; restored qube listed `drop` on bare metal | `proofs/QubesOS__qubes-core-admin__1000/` restore log and README |
| 04-HIGH | the workaround example without a precondition | for a qube with a single rule; other rule sets use example A (reset first) or B (before the next restart) | `advisories/WORKAROUNDS.md` section 4; Trace 10 |
| 05-HIGH | "Run this read-only check in dom0 (or inside your AudioVM if you use sys-audio)" | the checks and the restart cover audio in dom0; with a separate audio qube the daemon runs there and uses that qube's QubesDB, and nothing was tested in that setup | the old page's own caveat ("A separate AudioVM ... was not tested live"); `proofs/QubesOS__qubes-gui-daemon__198/README.md` (not tested: a separate `sys-audio` qube); `docs/community-forum-audio-qube-policy-audit.md` section 1 |
| 05-MEDIUM | `r43` patch "still applies on its own"; "25 seconds past expiration" | needs `11318` first (two earlier patches on `main`, one on `release4.3`); "after the restart and a 25-second wait" | `patches/verified/core-python/README.md`; Trace 11 |
| 05-MEDIUM | PR #999 "A revision followed the same day (head `cbb0d31331fb`)"; "resyncs rules that have already expired"; live proof of the restart case | replaced on 15 December by one smaller commit (head `31f2251218f7`) with a design question to the maintainer; the PR starts the timer on load and on copy and loads every qube's firewall at start; live proof of the restart and of a named disposable, with a package from an earlier backport revision whose two `qubesd` files are identical | GitHub snapshot of 14:13 UTC; `JUDGE-QUEUE/done/REV-999-DEDUP.md`; `proofs/QubesOS__qubes-core-admin__999/README.md` (commit `c4d15cec`, in the base); the PR's four files match the proof's final patch (21/12, 58/2, 21/0, 11/0) |
| 08-MEDIUM | "A restart of the qube was not tested"; global default "not tested live" | both tested in Trace 52 | Trace 52 (reported further down the old page) |
| RETRACTED-00f | three of nine patches superseded; `11327-04` "fixed" by XSA-548 | five of nine (six since XSA-552, see below); XSA-548 fixes the same defect, and the root cause is addressed by `1c07278d90` in Xen staging, outside the XSAs | `verification/xen-recheck-2026-12-12/README.md` and `xsa-542-551-mapping.md` |
| VPN 01, VPN 02 | workaround "section 2"; "live captures in dom0"; per-qube rules "do clear" connections | section 8, step 2; captures in `sys-net`; "normally", with 07-MEDIUM cases | WORKAROUNDS.md headings; Trace 45 line 177; 07-MEDIUM and the #704 proof |
| VPN 03-MEDIUM | "Do not turn that limited review into ... a ready-to-merge PR" | PR qubes-core-agent-linux#705 exists and was tested on bare metal | GitHub snapshot; `proofs/QubesOS__qubes-core-agent-linux__705/README.md` |
| 01/README | "Fixed for users" for QSB-128 and QSB-129 | fixed in the testing repositories only | repo index |
| 01/README | "a stubdomain ... kept read/write access to a host page" | the stubdomain made Xen free the page while its HVM qube kept it mapped | 00a-HIGH, lead and steps 4 and 5 |
| 01/README | "Live-verified split fixes" `11328a` to `11328c` in Trace 27 | Trace 27 tested the multicast race live with all three installed; the other two fixes were checked with harnesses | 06-MEDIUM evidence table; Trace 27 |
| 01/README | Trace 46 covers "all 15 pages ... (the 9 listed above plus the 6 now in retracted)" (`15/15`); "`02` to `08` are ... logic bugs" | the pages in the folder on 10 December, which excludes the microphone report; the GUI, Python and `nf_tables` pages named one by one | `git ls-tree 5953d590` (Trace 46's last commit, 10 December 03:58 UTC) lists 14 advisory pages under the old numbering; the microphone page came in `68ab4d9a` on 11 December 06:58 UTC |
| 01/README | WORKAROUNDS anchor `...sys-audio-policy-...` (broken) | `...sys-audiopolicy-11-december-2026` | WORKAROUNDS.md heading |
| RETRACTED-06, 19 | old links from the issues still lead to the page | a search for the old name finds the page | retracted README ("old paths no longer resolve") |
| RETRACTED-19 | advice to split patch 03 | patch 03 is a placeholder without a diff | `patches/third-pass/03-...patch` |
| 04-HIGH, 05-MEDIUM, RETRACTED-03 | Jinja2 "immune to template injection" | the tested rendering path rendered the expression as text | Proof 17d |
| 05-HIGH | one bare-metal series | two series (2 of 2; 1 of 6 with 6 of 6 delayed detach) | `proofs/QubesOS__qubes-gui-daemon__198/README.md` |
| 08-MEDIUM, 01/README | PR #193 "open" | "open and in review"; marmarek's inline review of 15 December 11:53 UTC | GitHub snapshot |
| 05-HIGH | (not stated) | DemiMarie's comment of 14 December 2026 on #198 | GitHub snapshot |
| all pages | upstream and package states of 8 to 12 December | re-dated 15 December 2026 | snapshots of 13:08 and 14:13 UTC; repo index 13:20 UTC |

### Corrected in council round 6

| Page | Old or rewritten statement | Now | Source |
|---|---|---|---|
| 07-MEDIUM | the sibling IPv6 finding is "fixed in the same patch" (old page) | a separate patch, `h12-04-qubes-core-agent-linux-ipv6-l4proto` | `patches/verified/core-python/README.md` |
| 07-MEDIUM | "every mixed-digit range ... inverted" (old page) | string comparisons can give the wrong result when the numbers have different digit counts | the comparison itself (`'1' <= '5' <= '999'` holds) |
| 07-MEDIUM | IPIP under "source analysis and unit tests" | IPIP: source analysis only | `reproducers/H12-01-to-04-firewall-nftables/test_c2_and_c4.py` has no IPIP case |
| 06-MEDIUM | "could crash its network qube, not run code in it"; "0 indirect calls in `xen-netback.ko`" (old page) | the live test showed a crash and no code execution; no dynamic indirect calls or jumps in the 24 to 26 functions examined in each of three builds; QSB-129 allows a backend compromise | `verification/pc-control-proofs/proofs/lane-03-11328-netback.md`; QSB-129 |
| 06-MEDIUM | "a net qube with 2 vCPUs" | a net qube that offers at least two queues per interface, the default of `sys-firewall` and `sys-net` | the old page ("1-vCPU NetVMs with `max_queues=1` are not affected") |
| 05-MEDIUM | "restarting `qubesd` or rebooting" triggers it (old lead) | a reboot should have the same effect by the code if the qube starts again before expiry; only restarts were tested | old page line 29; `proofs/QubesOS__qubes-core-admin__999/README.md` ("The live runs did not test a reboot") |
| 05-MEDIUM | the PR's live result | shown with a backport of the change; the tested revision and the final backport run identical `qubesd` files; the PR's diff equals the proof's commit | `backport-equivalence.txt`; comparison of the snapshot's `QubesOS__qubes-core-admin__999.diff` with `0001-...patch` (233 identical lines, only the `@@` labels differ) |
| 04-HIGH | "A restart after the restore was not run" | the 14 December test restarted `qubesd` after a restore: `accept` with the signed `4.3.55-1`, `drop` with the patched package | `proofs/QubesOS__qubes-core-admin__1000-r2/README.md` |
| 04-HIGH | (not stated) | the preserved example's last two commands only check the file and list the rules | the block itself |
| 02-HIGH | "a `1x1` popup" | a popup with a `1x1` image (a `200x120` window) | Trace 43 lines 50 to 59 |
| 01-HIGH | "The fix removes the use after free" | this repository's patch, on `6.18.65-patched`; the official packages were not tested this way | Trace 34; no other trace has `W2_POINTER_MATCHES` |
| 08-MEDIUM | protected "only if its feature `gui-override-redirect` is `disabled`" | also protected by the `gui-default-override-redirect` of its GUI qube | the preserved block; Trace 52 run (c) (`0/5`, `guid-conf.69`) |
| VPN 02 | "A dummy `tun0` with the IP `10.0.2.2`" | `10.0.2.2` was the gateway address in the firewall rule | e5 coverage ledger, line 19; Trace 45 |
| VPN 02 | "R4.3 uses `iptables-nft`" | "On R4.3 with `iptables-nft`" | the old page; e5 ledger |
| VPN 03 | PR #705 "accepts forwarding only from" three sources | also where a `custom-forward` rule allows it, and replies; IPv6 forwarding and `docker -p` were not tested | `proofs/QubesOS__qubes-core-agent-linux__705/README.md` |
| VPN 03 | the limited review doesn't make the candidate a QSB | neither a QSB nor a ready-to-merge pull request (old limit restored) | old page line 32 |
| VPN README | group 1 "of the uplink `eth0` of an upstream net qube" | the uplink `eth0` inside the VPN or proxy qube; some uplinks stay in group 0 | 03-MEDIUM; Trace 13 |
| VPN README | "A compromised upstream net qube can forward packets into the tunnel"; "The fix is a standalone patch" | a lab test with a dummy tunnel; the patch is a candidate for review | 03-MEDIUM; `candidates/11320/README.md` |
| VPN README | "Everything in this section comes from models ..." | the audio policy review used offline tests and a bare-metal QubesDB check | `docs/community-forum-audio-qube-policy-audit.md` section 6 |
| RETRACTED-19 | the separate tag claim "is retracted as well" | not covered by this retraction; RETRACTED-03 retracts only the unassisted chain | old page ("does **not** cover `H05A-05`"); ledger 08 (`CONFIRMED_NON_QSB`) |
| RETRACTED-00c, 00f | "no result from a patched hypervisor" | the live tests did not demonstrate the claimed host panic or memory corruption; Trace 33 verified `11327-07` after the fix | trace index rows 32 and 33 |
| RETRACTED-00b, VPN 03 | "the lab host went offline" | SSH access to the lab host stopped working | old pages ("before AWS host SSH went offline") |
| RETRACTED-03, 00b | (not stated) | `11317c` and `11317d` must be applied together; `11326d` is a separate `xen_pt` and USB patch | patch indexes of `core-python` and `xen-qemu` |
| RETRACTED-06, VPN 03, VPN 01 | model lines without the finding step | the third-pass hunter and verifier pairing (ledger 08, row `H12-04`); the first-pass review by Claude Fable 5.2 on VPN 01 | ledgers 07 and 08; the review's file name |

The council also caught errors that the rewrite itself had introduced. In round 5: 07-MEDIUM had merged the old page's port and range pairs into one wrong claim, 05-MEDIUM said every patch needed two earlier patches, the folder-01 README gave the kept mapping to the stubdomain, and RETRACTED-06 used "Its file name" for the wrong page. In round 6: the `10.0.2.2` address on VPN 02, the unconditional "R4.3 uses `iptables-nft`", the narrowed PR #705 rules, the group-1 owner on the VPN README, "retracted as well" on RETRACTED-19, and the dropped "ready-to-merge" limit on VPN 03. Each is fixed as the table says.

### Corrected in council rounds 7 to 9 and with the updates of 15 December

| Page | Old or rewritten statement | Now | Source |
|---|---|---|---|
| 00a, folder-01 README | the later Xen updates "only add fixes for other Xen advisories"; no Xen advisory "existed then" | Xen 4.19.6-7 adds XSA-543, 4.19.6-8 adds XSA-537 and XSA-538 (QSB-130), 4.19.6-9 adds XSA-552; none changes the ioreq code, and the list of Xen advisories still had none for this bug on 15 December | qubes-vmm-xen `release4.3` (`9a0e6ec`, `6891a9a`, `b65c59e`, `b645d88`, `60777e8`); xenbits advisory list read at 21:20 UTC; QSB-130 |
| folder-01 README, RETRACTED-00c, 00f, retracted README | (not stated) | XSA-552 (`CVE-2026-142569`, public 15 December 19:21 UTC) is the time-area race of `00c`; one of its patches changes `map_guest_area()` in the same way as `11327-02`; Qubes ships it in Xen 4.19.6-9, in current-testing and security-testing; six of the nine `11327` patches are superseded | xenbits advisory-552; `0514-xsa552-4.19-2.patch`; yum.qubes-os.org r4.3 index at 21:13 UTC |
| folder-01 README, RETRACTED-00c | XSA-543 dated 4 December | XSA-543 published 3 December; QSB-126 dated 4 December; Xen 4.19.6-7 in the current repository on 15 December | xenbits advisory list; QSB-126; r4.3 index |
| 01-HIGH, 06-MEDIUM | the current repository "still had `6.18.64-1`" | it still had affected kernels in all three series; current-testing also had 6.18.68-1, 7.3.9-1 and 6.12.122-1, built from Linux releases that contain the XSA-544, XSA-546 and XSA-547 fixes | r4.3 index at 21:13 UTC; kernel.org ChangeLog-6.18.68, -7.3.9, -6.12.122 |
| 06-MEDIUM | XSA-546 "applied directly to two branches"; only `6.18.66-2` lacks XSA-547 | three branches (`main` `ecc055857f`, `stable-6.18` `57f9b7d155`, `stable-6.12` `d5af5f4db6`, all by marmarek on 10 December); none of the three QSB-129 packages has XSA-547 | qubes-linux-kernel `git log`; ChangeLog-7.3.8 and -6.12.121 lack the XSA-547 fix |
| 06-MEDIUM | "That puts the defects inside the Qubes threat model" | the multicast race is inside it and QSB-129 covers it; by source analysis and harnesses, the other two can at most hang or crash the net qube | QSB-129; the page's defect table |
| 06-MEDIUM | `rpm -q` on dom0 kernels; "the dom0 kernel packages are what the net qubes boot" | `rpm -q kernel-qubes-vm kernel-latest-qubes-vm kernel-612-qubes-vm`; a qube boots a VM kernel that dom0 provides | QSB-129 |
| 01-HIGH | "The official kernel packages were not tested this way"; affected if the kernel is `6.18.64-1` or earlier | the QSB-129 packages were not tested this way; affected if the kernel is older than the fixed release of its series, 7.3.7-2, 6.18.66-2 or 6.12.120-2 | Traces 17 and 34; QSB-129 |
| 02-HIGH | "a popup without any border" | a popup without its colored border, with none of the 1264 border pixels in the qube's red label color | Trace 29 line 23; QSB-128 |
| 04-HIGH | the unit test reproduces the defect "before and after a fix"; old backups and existing disposables | the test asserts the defect on stock code; the patch doesn't repair earlier backups without `firewall.xml`, and named disposables created before the fix need their rules saved or set again | `test_invariants.py` test 1; old page; the #1000-r2 proof |
| 05-HIGH | "all 5 seconds" reached the qube; "This repository does not record which models found, tested and patched this issue" | "almost all of the 5 seconds" (881,856 and 881,852 of 882,000 bytes); the #198 proof notes name the models of the second series | Trace 57; the #198 proof notes, line 64 |
| 05-HIGH | `#8887` (unverified) | `qubes-issues#8887`, linked | gui-daemon commit `9795a4e` |
| 05-MEDIUM | stock `qubesd` reloads `firewall.xml` when it starts; the unit test covers loaded and copied rules; `qvm-firewall --reload` helps after a restart | `firewall.xml` is read when something first uses the firewall; the test covers rules loaded from disk only; saving again reschedules the expiry, and `--reload` pushes only rules that have not expired | qubes-core-admin `v4.3.53` (`vm_firewall_reload()`, `Firewall.qdb_entries()`, `Firewall.save()`); `test_invariants.py` lines 193 to 236 |
| 05-MEDIUM | the self-check "finds any `firewall.xml`" with an expiring rule | it searches the `firewall.xml` files under `/var/lib/qubes/appvms/` and can miss rules that exist only in memory or elsewhere | the command in the check block |
| 05-MEDIUM | PR #999's backport "changes the same lines as the pull request"; the disposable case "observed live once" | the backport equals the proof's commit for `main`, and the PR at head `31f2251218f7` has the same added and removed lines; the named disposable failed again in both stock runs of 14 December | snapshot of 21:43 UTC and `0001-...patch`; proof README of #999 |
| 07-MEDIUM | ICMPv6 with the unit-tested protocols | a separate row: source analysis only for the bug; after the fix the `11321` tests cover it | `test_c2_and_c4.py` (no ICMPv6 line); the `11321` patch |
| 08-MEDIUM | a qube is protected if the setting says `disabled`; `qubes-guid` was started by hand | protected once its GUI daemon has started with popup mode disabled; started by hand in runs 1 to 4 of Trace 42 | Traces 42 and 52 |
| folder-01 README, RETRACTED-06, VPN 03 | Trace 28 is the live test of the `11320` patches | Trace 28 shows their IPv4 rule loaded live, with no traffic test of it | Trace 28, lines 11 to 24 |
| VPN 02 | self-check only in WORKAROUNDS section 8; the drop-ins "need no template edit" | `sys-dns` qubes use section 21A; the template is needed with `custom-persist` or for a named disposable | WORKAROUNDS.md 21A and 21B |
| VPN 02, VPN README | the third-pass reviewers are in `verification/adversarial-review/` | they are in the report of the third pass | the e5 report of the third pass, line 23 |
| VPN README | the 03-MEDIUM lab test used a user-created proxy qube; "One live test" of the WireGuard gateway | the dummy tunnel was on `sys-firewall`; live bare-metal tests (Traces 60 and 63) covered `qubes-core-wg` | Trace 13; the WireGuard gateway audit |
| RETRACTED-00c, 00f | "The live tests did not demonstrate ..." | "This audit never demonstrated what this report claimed: a host panic or memory corruption triggered by a guest on a running Xen hypervisor." | trace index rows 32 and 33 |
| RETRACTED-00f | the patch index has the upstream commits | the XSA mapping has them, except for `11327-02`; the upstream fix of `11327-07` is not an XSA and is listed for `stable-4.22` only | `xsa-542-551-mapping.md` of the Xen re-check of 12 December; patch index |
| RETRACTED-03, 19 | `tag-created-vm-with` called a tag; "the narrower defect in tag handling" | the tag `backup-restore-mgmt` and the feature `tag-created-vm-with`; defects in tag and feature handling | `11317b` (`DANGEROUS_RESTORED_FEATURES`); the bounded restore observation |
| RETRACTED-00b, 00e | defects "remain verified as unpatched" | "were verified as unpatched" (at the inspected versions) | the pages' own version references |

Checked and left unchanged: qubes-issues#11368 and gui-daemon#198 were retitled `[sec:mid]` at 15:22 UTC (the pages quote no title tags); qubes-issues#11367 was closed on 11 December with `R: not applicable`, as the retracted README says; our six pull requests that the pages cite (qubes-gui-daemon#193 and #198, qubes-core-agent-linux#704 and #705, qubes-core-admin#999 and #1000) were still open in the snapshot of 21:43 UTC.

The council also caught errors that my own rewrite had introduced in these rounds: the unit-test scope on 05-MEDIUM, the ICMPv6 row on 07-MEDIUM (an earlier answer of mine pointed to a test that has no ICMPv6 line), "without any border" on 02-HIGH, the proxy qube of Trace 13, and the "Neither do" sentence. Each is fixed as the tables say.

## What I could not verify

- Closing dates of closed qubes-issues items (#11315, #11316, #11328 and others) are kept as the pages and `docs/submissions.md` give them. The GitHub snapshot holds only open items, and I didn't use the shared anonymous API quota for them.
- KSM state: Traces 17, 23, 33 and 34 don't record it, and the pages say so.
- Which model did which step of the third-pass findings: the ledger records only the pairing, and the model lines say so.
- Whether the rewritten PR #999 still "resyncs rules that have already expired", as the old page said of an earlier revision. Its proof doesn't say so, so 05-MEDIUM describes only what the proof states.
- The default vCPU count of `sys-whonix` is not in the audit's sources. 06-MEDIUM names it among the default net qubes without a queue count.
- The view counts on VPN 01 have no date; the old page gives none. VPN 02 dates its own counts (9 December 2026).
- Package and pull-request states are those of the yum.qubes-os.org r4.3 index at 21:13 UTC and of the GitHub snapshot at 21:43 UTC on 15 December. Later moves, such as the QSB-129 kernels or Xen 4.19.6-9 reaching the current repository, are not on the pages.
- WORKAROUNDS.md anchors: the pages link 9 distinct anchors of that page, among them sections 4, 8, 21A and 21B. They resolve at the base commit. The DOCS-WORKAROUNDS lane rewrites that page, so the publisher should run `render_md.py --check` on these pages again after applying both patches. Of the published pages, only RETRACTED-00c links an anchor of WORKAROUNDS.md. The held VPN 02 adds the anchor of section 8, step 3 (`#step-3-check-that-it-worked`).

## Checks

| Check | `docs.patch` (8 retracted pages) | held patch (14 pages) |
|---|---|---|
| `tools/build.py`: verbatim blocks byte-identical; link targets, code spans and numbers compared with the old page | ok on all 8 | ok on all 14 |
| `render_md.py --check` | 0 errors, 0 warnings | 0 errors, 0 warnings |
| tables at 390 px | none wider than the screen | none wider than the screen |
| `style-check --kind issue` (`--sec` on folder 01) | exit 0, no FAIL or WARN on all 8 | FAILs only inside verbatim blocks or in file names of link targets, and 6 W11 warnings (below) |
| `git apply --cached --check` | applies to `2354e669` | applies to `2354e669` |

Screenshots: I looked at desktop and phone, light and dark, at the passages changed in rounds 8 and 9: the 05-MEDIUM and 07-MEDIUM evidence tables, the 06-MEDIUM backport table and kernel section, the VPN 02 drop-in section, the VPN README table and the retracted README. After round 10 I looked at the 04-HIGH lead (desktop and phone), the 05-MEDIUM "What to do" section (desktop, dark), the VPN 02 `sys-dns` list (desktop and phone, dark) and the VPN README table (phone).

Style-check FAILs on held pages that can't be fixed without editing a verbatim block or renaming a file:

- 00a-HIGH lines 102 and 130: audit ID `M5-01` in trace lines inside a verbatim block.
- 06-MEDIUM lines 48 and 49: audit IDs `M4-01`, `M4-04` and `M4-03` in the comments of a verbatim command block.
- 08-MEDIUM lines 519 to 522: model names in the file names of four review files (link targets).
- VPN 01 line 100 and VPN 02 line 280: `fable-5` in the file name `verification/03-fable-5-2-adversarial-did-and-vpn-review.md`.

W11 warnings on held pages (more than two code identifiers in one sentence), kept because each sentence lists names that a reader needs exactly: 06-MEDIUM line 75 (the three default net qubes), 07-MEDIUM line 32 (the comparison in `is_blocked()` that the self-check matches), 08-MEDIUM lines 420 and 473 (file names of the patch variants and of the harness), and folder-01 README lines 77 and 87 (a branch with its release and commit; an issue with its pull request). The round-10 edits added none: an S6 warning (long sentence) on the 04-HIGH lead, a security-grounds FAIL after that sentence was split, and a 401-character table row on the VPN README were fixed before the checks above.

## Council

| Round | Scope | Result |
|---|---|---|
| 1 | PLAN.md | blocking, 17 points (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5) |
| 2 | all 22 pages | incomplete: one valid critique, 2 points |
| 3 | all 22 pages | blocking, 14 points (GPT 10, Neon 4; Opus ready) |
| 4 | all 22 pages | incomplete: no valid critique |
| 5 | all 22 pages | incomplete: GPT 8 points, both Gemini timed out |
| 6 | five parts | A, B, C incomplete (GPT 3, 3, 4 points); D blocking, 12; E blocking, 3 |
| 7 | five parts | A blocking, 3; B incomplete, 2; C blocking, 1; D blocking, 4; E blocking, 7 |
| 8 | five parts | A blocking, 2; B blocking, 5; C blocking, 3; D incomplete, 1; E blocking, 6 |
| 9 | five parts | A blocking, 1; B blocking, 6; C blocking, 2; D blocking, 3; E clean |
| 10 | parts A to D, one critic each | A blocking, 2; B blocking, 3; C blocking, 1; D blocking, 2 (GPT 6.3 Astra) |

From round 4 to round 9 the critics were GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon; each round's SUMMARY.md names who answered and on which model. Round 10 ran one critic per part, as `council.py` has done since the user's request of 15 December ("tone down the multi model verification abit"), and was allowed by the orchestrator's `GRANT-ROUND-10` files. Every point of every round is answered in that round's RESPONSES.md. The parts are A (00a, 01, 02, 04-HIGH), B (05-HIGH, 05-MEDIUM, 06-MEDIUM), C (07-MEDIUM, 08-MEDIUM, folder-01 README), D (folder 03) and E (folder retracted). The last round of the published part E, round 9, is clean.

## Models: who wrote what

From the transcripts of every session of this lane (model of each assistant message):

| Session (UTC) | Model | Work |
|---|---|---|
| 1: 14 Dec 19:29 to 22:24 | Claude Fable 5.2 (`anthropic/claude-fable-5-2`, from 22:05 the `ai-gateway-anthropic` route of the same model) | plan, all 22 page texts, build and check tools, council rounds 1 and 2 |
| 2: 14 Dec 22:25 to 23:16 | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; both Fable routes failed) | round-2 answers and fixes, council round 3 |
| 3: 15 Dec 02:59 to 03:09 | Claude Fable 5.2 | round-3 fixes on 04-HIGH |
| 4: 15 Dec 07:20 to 07:28 | Claude Fable 5.2 | checks only, no edits |
| 5: 15 Dec 07:30 to 07:33 | none (provider errors) | none |
| 6: 15 Dec 09:46 to 10:08 | Claude Fable 5.1 (`anthropic/claude-fable-5-1`, writer gate) | round-3 fixes on 01-HIGH, 02-HIGH, 05-MEDIUM, 06-MEDIUM |
| 7: 15 Dec 10:30 to 11:07 | Claude Opus 5.5 (writer gate) | round-3 fixes on the other pages |
| 8: 15 Dec 11:11 to 14:36 | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, short spells on `ai-gateway-anthropic/claude-opus-5-5`) | 15 December fact updates, rewrite of the fork edits, round-3 answers, council rounds 4 and 5 |
| 9: 15 Dec 14:36 to about 17:05 | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, every turn; the writer gate chose it because Fable 5.2 was unavailable) | round-5 fixes on 9 pages, the #999 update, round-5 answers, council round 6 in five parts, the 25 round-6 fixes, the start of round 7 |
| 10: 15 Dec from 21:08 | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; from about 23:10 UTC, after a provider error, `ai-gateway-anthropic/claude-opus-5-5`, the same model on another route) | the updates of 15 December (XSA-552, Xen 4.19.6-7 to -9, kernels 7.3.9 and 6.12.122), the answers and fixes of rounds 7, 8 and 9, council rounds 8 and 9, the final checks and renders, and this summary |
| 11: 15 Dec from 23:23 | Claude Opus 5.5 (`anthropic/claude-opus-5-5` until 23:27 UTC, then `ai-gateway-anthropic/claude-opus-5-5` after a provider error; the writer gate chose Opus because Fable 5.2 was unavailable) | council round 10, the answers to its points, the fixes in the held patch, the split of `docs.patch`, the checks and renders of the changed pages, and this summary |

Three memory-reflection copies of session 8 (`omo -p --fork` started by the memory supervisor) did lane work in this folder instead of only their memory task: reflection-run-1 (12:13 to 12:26 UTC) and reflection-run-2 (12:44 to 13:06 UTC) answered on Claude Sonnet 5.5, reflection-run-3 (from 13:15) on Claude Opus 5.5. Run 1 made five template edits (08-MEDIUM, folder-01 README, 05-HIGH, RETRACTED-00c, VPN 02). Each fact was checked again and each passage rewritten by Claude Opus 5.5 at 13:25 UTC, so no Sonnet wording is in the patch. Run 2 only read facts and ran checks; it ran `git pull` and `git stash` in the clone (the stash list was empty afterwards) and left an empty stray file `advisories/(`, which was removed. Run 3's process tree was stopped at 13:17 UTC. No fork ran during session 9. The orchestrator may want to look at why reflection forks continue lane work (see `/root/.omo/memory/agents/docs-adv-01-941a3e8d/runtime/reflection/runs/`).

Model lines on the pages: every page names Claude Fable 5.2 for the text. 01-HIGH, 02-HIGH, 05-MEDIUM and 06-MEDIUM add "with edits by Claude Fable 5.1 and Claude Opus 5.5"; the other 18 pages add "with edits by Claude Opus 5.5". The finding, verification and review steps come from the review ledgers and proof notes, as each page states.

NOTES.md records no session between the end of round 7 (17:05 UTC) and 21:08 UTC. Gemini 4 Neon, Gemini 4 Carbon and GPT 6.3 Astra only critiqued; no Gemini model wrote any text, and no step used a model outside the approved routes.

## Notes for the publisher

- Apply `docs.patch` on BASE.txt, on `6ba87e62`, on `32b422b2` or on any later commit where the eight retracted pages are unchanged (`git diff --stat 2354e669 <commit> -- $(cat FILES.txt)` is empty). It touches only `advisories/retracted/`.
- Don't publish `held/docs-held-A-D.patch`. No critic has reviewed its round-10 fixes. It applies to the same commits.
- Clone or fetch with `GIT_LFS_SKIP_SMUDGE=1`. A first fast-forward without it failed on the LFS object `ops/secrets/resume-secrets.tar.gpg` and left `ops/` files changed. They were restored with `git checkout HEAD -- ops/` before the merge, so the patches contain only the 22 pages.
- If the WORKAROUNDS rewrite lands first, re-run `render_md.py --check` on RETRACTED-00c for its WORKAROUNDS anchor.
