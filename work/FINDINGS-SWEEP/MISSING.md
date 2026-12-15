# FINDINGS-SWEEP: audit findings not yet published in the tracker

Tracker checked at commit `f54a159d1a44` (14 Dec 2026, 18:23 UTC). Lanes EXP-U31 to EXP-U54 are out of scope (round-3 writer lanes cover them or they are still running).

## Result

207 rows in `FINDINGS.csv`. 23 findings are not published yet: 15 are missing, 5 are listed with a verdict but without evidence, and 3 sit in queued judge items that would publish their proofs. They form 5 writer batches below.

| Status | Rows |
|---|---|
| published (a proof folder, advisory or docs page states the verdict and evidence; refuted and downgraded ones with the reason) | 124 |
| published (cross-ref): SEC-SEND submission-ledger rows that point to another lane's finding | 49 |
| published (dup row): verifier lanes' copies of a source lane's finding | 11 |
| partial: verdict row on a docs page, no evidence | 5 |
| queued: proof folder ready in a lane dir and attached to a queued judge item | 3 |
| missing | 15 |

How a finding was matched: its id, patch and PoC names, proof-for-publish folder names, linked upstream numbers and rare title tokens were searched in the tracker text, then every candidate was checked by hand against the proof README or page. All 123 tracker paths cited in the CSV were checked to exist. `docs/uncovered-territories-coverage-2026-12-12.md` already states verdicts and reasons for U1 to U13 (tables 1 and 3); U14 to U30 have no such page, but every one except those below has its own proof folder.

## FINDINGS-FUZZ-R2 (7)

Publish the seven low-priority robustness bugs from the 13 Dec fuzzing campaigns on the stubdomain QEMU devices, the qrexec/qubesdb/libvchan parsers and the GUI daemon and agent, together with the clean campaign results, as one audit notes page.

Page: `docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md`. Sources: `R/EXP-U20`, `R/EXP-U21`, `R/EXP-U22`.

| Finding | What | Verdict | Kind:priority | Now in the tracker |
|---|---|---|---|---|
| EXP-U20 EXP-U20-01 | QEMU EHCI: a qTD with PID SETUP or the reserved PID on a non-zero endpoint aborts QEMU (usb_ep_get assertion) | lane's own fuzz repro, no independent verifier | bug:low (proposed) | missing (missing) |
| EXP-U20 EXP-U20-02 | QEMU DMA helpers: a partly mapped IDE DMA leaks the bounce buffer and never completes; cancelling a DMA that waits for the bounce buffer never returns, so a guest reset h | lane's own fuzz repro, no independent verifier | bug:low (proposed) | missing (missing) |
| EXP-U21 EXP-U21-01 | qrexec client never exits after the remote qube dies, if its local reader went away first | lane's own fix and proof, no independent verifier | bug:low (proposed) | missing (missing) |
| EXP-U21 EXP-U21-02 | upstream qubesdb OSS-Fuzz harness never reaches the message parser | lane's own fix and proof, no independent verifier | bug:low (proposed) | missing (missing) |
| EXP-U22 EXP-U22-01 | qubes-guid: stale _NET_FRAME_EXTENTS on withdrawn windows remapped override_redirect=1 triggers do_shm_update() SIGABRT assertion failure and process_xevent_configure() X | lane's own harness, no independent verifier | bug:low (proposed) | missing (advisory 23 covers a different _NET_FRAME_EXTENTS item) (missing) |
| EXP-U22 EXP-U22-02 | qubes-gui (gui-agent/vmside.c): unchecked XGetWindowAttributes() in process_xevent_map() and handle_configure() sends 4 uninitialized stack bytes in MSG_MAP and logs unin | lane's own harness, no independent verifier | bug:low (proposed) | missing (advisories 09/23 cover other vmside.c and MapNotify leaks) (missing) |
| EXP-U22 EXP-U22-03 | qubes-guid: handle_create() allocates 88-byte struct windowdata before VERIFY() dimension check and leaks it on early return | lane's own harness, no independent verifier | bug:low (proposed) | missing (missing) |

Notes: No independent verifier lane exists for any of the seven: state each as the lane's own harness result (evidence tier: harness), or run a verifier first. All are non-security (user decision of 14 Dec: tracker notes only, no PR or issue). Include the clean results as coverage (U20: 42.5 M inputs, 24 jobs; U21: 824.5 M executions, no crash; U22: 12.9 M executions). Advisory 23 already covers a different _NET_FRAME_EXTENTS item and advisory 09 other vmside.c bugs: link them, do not repeat them.

## FINDINGS-R2-CORE (5)

Publish the remaining dom0 core and Xen notes: the EXP-U23 duplicate verdict and ro-GUI-domain metadata leak, the xenoprof build hardening item, and the two qubesd/netvm-change ordering bugs found while answering qubes-issues#11352.

Page: `docs/audits/dom0-core-and-xen-notes-2026-12-13.md`. Sources: `R/EXP-U23`, `R/EXP-U23-ver`, `R/EXP-U26`, `R/EXP-11352-ORDER`.

| Finding | What | Verdict | Kind:priority | Now in the tracker |
|---|---|---|---|---|
| EXP-U23 EXP-U23-02 | qubes/ext/{gui,audio}.py: disposables of out-of-scope templates keep system-default guivm-*/audiovm-* protected tags (duplicate of QubesOS/qubes-issues#11371) | confirmed duplicate of qubes-issues#11371 | none (duplicate) | missing (proofs/QubesOS__qubes-issues__11371-11372 is about our unit tests, not this verdict) (missing) |
| EXP-U23 EXP-U23-03 | admin.vm.Stats (R4.3.2 / release4.3) and admin.pool.volume.List (R4.3.2, release4.3, and main) lack per-qube filtering for ro GUI domains | confirmed, low, tracker only | bug:low | missing (missing) |
| EXP-U26 EXP-U26-01 | Qubes R4.3 Xen is built with xenoprof, which every PV domain and (on Intel hosts where oprofile initialises) HVM/PVH guests can still reach; build with CONFIG_XENOPROF=n | lane's own review, hardening only, no verifier | bug:low (tracker only) | missing (advisory 45 only has an unrelated xenoprof logging patch) (missing) |
| EXP-11352-ORDER 11352-ORDER-1 | qubesd raises an unhandled qubesdb.Error when a qube starts while its net qube shuts down; user sees 'Got empty response from qubesd' | confirmed (lane's own live runs, no verifier) | bug:low (proposed) | missing (missing) |
| EXP-11352-ORDER 11352-ORDER-2 | netvm change attaches the interface before the new net qube has the qube's rules; old chains are never removed; nothing leaked in 10 runs | observed in code and runs, no leak shown | bug:low (proposed) | missing (missing) |

Notes: EXP-U23-02 must read as a confirmed duplicate of qubes-issues#11371 (link it, no new claim). EXP-U23-03 is a low, tracker-only metadata leak to ro GUI domains (admin.vm.Stats on R4.3, admin.pool.volume.List on R4.3 and main). EXP-U26-01 has no verifier; advisory 45 only has an unrelated xenoprof logging patch. The two 11352-ORDER items are non-security (nothing leaked in 10 runs); their raw logs are in EXP-11352-ORDER/proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown, which a queued comment item may publish first: link that folder instead of copying it if it is in the tracker by then.

## FINDINGS-FORUM-GUIDES (3)

Publish the three trouble spots found in the most-viewed Qubes Forum guides that change dom0, Xen, the stubdomain or qrexec policy (Nvidia RPM Fusion route, Salt sys-backup firewall, CUDA stubdomain patch), each with its lab reproduction.

Page: `docs/audits/forum-guides-dom0-xen-qrexec-2026-12-13.md`. Sources: `R/EXP-U30`.

| Finding | What | Verdict | Kind:priority | Now in the tracker |
|---|---|---|---|---|
| EXP-U30 EXP-U30-01 | Nvidia driver guide (forum 18987): RPM Fusion route installs packages built in an app qube into dom0 without a warning | lane's own lab repro, no verifier | proposed medium (forum guide) | missing (not in advisories/03) (missing) |
| EXP-U30 EXP-U30-02 | Salt beginner's guide (forum 20126): sys-backup firewall rules written to firewall.xml stay inactive until qubesd and the qube restart | lane's own lab repro, no verifier | proposed low (forum guide) | missing (missing) |
| EXP-U30 EXP-U30-03 | CUDA passthrough guide (forum 9515): the stubdomain patch it points to stops every HVM from starting on Qubes OS 4.3.2 | lane's own lab repro, no verifier | proposed low (forum guide) | missing (missing) |

Notes: Reproduced in a private lab by the finding lane; no independent verifier. Add a one-line link from advisories/03-community-vpn-guides-leaks/README.md only if the tracker's structure owner agrees; otherwise the docs page alone. The forum account is the user's: nothing is posted to the forum.

## FINDINGS-HELD-EVIDENCE (5)

Give the five held or tracker-only findings that table 3 of docs/uncovered-territories-coverage-2026-12-12.md lists with 'proof none' a notes page with their evidence, and link it from that table.

Page: `docs/audits/held-findings-evidence-2026-12-12.md`. Sources: `R/EXP-U6`, `R/EXP-U7`, `R/EXP-U7-ver`, `R/EXP-U8`, `R/EXP-U8-ver`, `R/EXP-U8-sub`, `R/EXP-U12`, `R/EXP-U12-ver`.

| Finding | What | Verdict | Kind:priority | Now in the tracker |
|---|---|---|---|---|
| EXP-U6 EXP-U6-01 | harden-network-interfaces never applies net.ipv6.max_hbh_length / max_dst_opts_length (filtered by --prefix, and first key misspelled) | not yet through a verifier | bug:low (held) | docs/uncovered-territories-coverage-2026-12-12.md (table 3, proof none) (partial) |
| EXP-U7 EXP-U7-02 | Waiting preloaded disposables keep the disposable template's old features and old default_dispvm (leftover of qubes-issues#11372) | bug confirmed, patch rejected (live thrashing), tracker only | bug:low | docs/uncovered-territories-coverage-2026-12-12.md (table 3, proof none) (partial) |
| EXP-U8 EXP-U8-03 | qubes-core-admin-client: local qvm-backup-restore (--verify-only) extracts unauthenticated outer-tar symlinks and FIFOs, allowing arbitrary file overwrite via scrypt outp | confirmed live by verifier (sec:mid proposed); held as documented design (--paranoid-mode) | held | docs/uncovered-territories-coverage-2026-12-12.md (table 3, proof none); docs/not-sent-accounting-2026-12-12.md (partial) |
| EXP-U8 EXP-U8-05 | qubes-app-split-browser: compromised disposable browser can silently persist chrome://, javascript:, or file:// bookmarks loaded with SystemPrincipal in clean disposables | confirmed (harness); held pending live Firefox check | held (sec:mid proposed) | docs/uncovered-territories-coverage-2026-12-12.md (table 3, proof none) (partial) |
| EXP-U12 EXP-U12-04 | initialize_home follows user symlinks as root during UID/GID migration and Nautilus extensions fail on percent-encoded recent:// URIs | judged on source only, not re-run | bug:low (tracker only) | docs/uncovered-territories-coverage-2026-12-12.md (table 3 says 'Not published', proof none) (partial) |

Notes: Verdicts and reasons are already public; only evidence is missing. EXP-U8-03: the verifier confirmed it live and proposed sec:mid, the submission lane held it as documented design (--paranoid-mode); show both, with the claim bar in mind. EXP-U8-05: harness only; keep 'no security impact demonstrated' unless a live Firefox check is done. EXP-U6-01 never went through a verifier. EXP-U12-04 was judged on source only. EXP-U8-ver had one log that did not match its run (table 3): publish only reruns.

## FINDINGS-UPSTREAM-DELTA (3)

Conditional: if the queued comment items for qubes-core-admin#810, qubes-core-vchan-xen#48 and qubes-issues#11352 are held and their proof folders are still not in the tracker, publish those proofs and verdicts as a notes page.

Page: `docs/audits/upstream-delta-2026-12-14.md`. Sources: `R/UPSTREAM-DELTA-REVIEW-20261214`, `R/UPSTREAM-DELTA-REVIEW-20261214-ver`, `R/EXP-11352-ORDER`.

| Finding | What | Verdict | Kind:priority | Now in the tracker |
|---|---|---|---|---|
| UPSTREAM-DELTA-REVIEW-20261214 UDR-01 | qubes-core-admin#810: guest-requested reboot hits undefined _check_reboot_counter(), plus sibling slips (qmemman save_mem/release_unclaimed_mem, default_allowed_reboots e | confirmed (live 3-arm) | bug:mid | missing (proof-for-publish/QubesOS__qubes-core-admin__810-reboot-followup not in tracker) (queued) |
| UPSTREAM-DELTA-REVIEW-20261214 UDR-02 | qubes-core-vchan-xen#48: ring-index TOCTOU in the blocking wrappers bypasses the @releaseDomain death watch | confirmed (live 3-arm, real qrexec-daemon) | bug:low | missing (proof-for-publish/QubesOS__qubes-core-vchan-xen__48-blocking-toctou not in tracker) (queued) |
| EXP-11352-ORDER 11352-ORDER-A | Answer for qubes-issues#11352: dom0 guarantees no start/stop order between a qube and sys-firewall; forwarding order inside the firewall qube is what keeps traffic in | confirmed (lane's own live runs) | comment owed to a user | missing (proof-for-publish/QubesOS__qubes-issues__11352__start-up-and-shutdown not in tracker) (queued) |

Notes: Skip any item whose proof folder (QubesOS__qubes-core-admin__810-reboot-followup, QubesOS__qubes-core-vchan-xen__48-blocking-toctou, QubesOS__qubes-issues__11352__start-up-and-shutdown) is already in tracker proofs/ when the lane starts. Both UDR items are non-security (bug:mid, bug:low); queue items UPSTREAM-DELTA-REVIEW-20261214-ver-*-comment.json and CT-20261214-QubesOS-qubes-issues-11352.json.

## Not counted as gaps

- U18-01 to U18-07 are in `proofs/QubesOS__qubes-core-admin__pci-live-detach` but had no separate verifier lane; the CSV says so.
- SEC-SEND rows S01 to S49 are a submission ledger, not findings of their own; each points to an advisory or proof that exists.
- Issue-fix lanes (IF*), review sweeps (R1 to R3), submission kits (L1a to L3c, M-mail-forges) and e2e lanes for already-published advisories were not re-listed per item: they fix user-reported issues or package findings that already have advisories, and submissions.md lists their public items. L1c's one new item (CTAP2 multi-credential) is in advisory 41's status note.
