# DOCS-REFRESH-20261218-0912: lane notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-code-quality 2026-12-18 09:16 UTC. No context compaction happened.

Model of every turn: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`, `PI_PROVIDER=anthropic`); family.note: Fable unavailable at lane start, the writer gate chose anthropic/claude-opus-5-5.

Base: tracker `main` at `ebd9a280f4c7c5957cfc42412d299e8fb23f167d` (18 Dec 09:11:49 UTC, the lab checkout's HEAD when cloned at 09:14 UTC).

Refresh window: since 2026-12-17T10:32Z, the last refresh record in docs_loop.state. That refresh never ran (no lane dir exists, and the docs-loop notes record that the refreshes marked on 16 and 17 December never started). The two finished docs patches that covered 17 December, DOCS-README-STATUS-20261217 and DOCS-UPSTREAM-STATUS-20261217-1430, sit in no queue and were never published. Their hunks that still apply were re-checked against the sources below and carried; their stale hunks were rewritten.

## Sources of every new fact (checked 18 December 2026, 09:15 to 10:10 UTC)

| Fact | Source |
|---|---|
| QSB-131 (2026-12-15, XSA-552, Xen 4.19.6-9, restart dom0, reseal AEM) and QSB-132 (2026-12-17, "Override-redirect window state confusion for minimized windows", qubes-gui-daemon 4.3.21 in dom0, restart the user session, no Credits section, reference [6] is qubes-issues#11351); "All supported Qubes OS releases are affected" in both | shallow clone of QubesOS/qubes-secpack, HEAD `32b11ee0` "QSB-132: sign" (17 Dec 14:59 +01:00) |
| R4.3 dom0 repositories at 09:26 UTC: `current` has xen-hypervisor 4.19.6-7, qubes-gui-daemon/qubes-gui-dom0 4.3.20, kernel 6.18.64-1, kernel-latest 7.3.5-1, kernel-612 6.12.118-1, qubes-db 4.3.3; `current-testing` has Xen 4.19.6-8 and -9, GUI 4.3.21, kernels 6.18.66-2/6.18.68-1, 7.3.7-2/7.3.9-1, 6.12.120-2/6.12.122-1, qubes-db 4.3.4; `security-testing` has Xen 4.19.6-8 and -9, GUI 4.3.21, kernels 6.18.66-2, 7.3.7-2, 6.12.120-2 | yum.qubes-os.org r4.3/{current,current-testing,security-testing}/host/fc41/rpm/ listings |
| qubes-gpg-split 2.0.89 in the Fedora 44 `current` repository (2.0.88 and 2.0.89 in current-testing); qubes-core-dom0 current 4.3.53, current-testing 4.3.55 (unchanged) | yum.qubes-os.org r4.3/*/vm/fc44 and host/fc41 listings, 09:52 UTC |
| Our items: #11422, #11423, #11424, zfs#5, fwupd#11617, split-gpg#125, kernel#1438, core-admin#1044 to #1047, openqa#71 opened; gui-daemon#193 and dlm#363 merged; #11351 and #11397 closed; #11369 retitled feat:low | docs/submissions.md of 06:02 UTC against d4b09749c (17 Dec 09:04 UTC) |
| No comment, review or label by anyone else since 10:32Z on our open items except marmarek on kernel#1438 (15:29 and 07:15: "Test in the repo better"), ben-grande on #1044 (21:15), unman on #11365 (12:27) and ehanoc on gui-daemon#195 (10:49) | GitHub snapshot of 08:54:16 UTC (234 items), scanned with work/snap.py |
| marmarek closed #11404 on 16 Dec 12:10:02 UTC ("Solved differently: ...#254"); on #254 at 14:35 UTC: "I consider backporting this commit to R4.3 too at some point (but needs to stay in main for a little longer for better testing first)" | GitHub API issues/11404 timeline and comments, issues/254 comments |
| fepitre merged builderv2#275 and #276 on 16 Dec 14:54:59 UTC; our #273 and #274 closed unmerged | GitHub API pulls/275, pulls/276; submissions.md |
| #11406, #11407, anaconda#43, core-admin-linux#255 open; #11408 closed as completed, anaconda-addon#30 merged, labels only devel-host-cur-test; #11391 closed as completed | snapshot; submissions.md labels |
| #1029 retitled "tests: change netvm of a running HVM"; vmm-xen#231 and stubdom-linux#78 opened 16 Dec, no activity since 22:39/22:30 UTC; #1044 draft | snapshot INDEX.json; advisories/UPSTREAM-STATUS.md (checked to 05:57 UTC) |
| The 13 reports of 17 December (five community issues, the #6768 comment, four Xen security mails, the SecureDrop mail, the SeaBIOS mail, the igb RFC) and the later ones (#11422 to #11424, split-gpg#125, fwupd#11617, zfs#5, the netback report and follow-up, the grant-table cache-flush report of 18 Dec 05:28) | JUDGE-QUEUE/done records of 17 and 18 December; advisories/UPSTREAM-STATUS.md |
| Community issues qubes-mcp#2 to #4, salt-config#98, qubes-air#123 have no activity since they were opened; qubes-mcp and qubes-air have no commits since October; salt-config's newest commit (17 Dec) bumps pinned tools | snapshot; GitHub API commits |
| qubes-bsd-guests#1 has 0 comments, updated 16 Dec 04:51 UTC; drop 2.2 commit `59a7bd8d3d` (17 Dec 23:16 UTC): README still "8.0, errata up to 035", the image recipe has no `syspatch` line, the tester guide leaves `syspatch` to the user | GitHub API; raw files at that commit |
| linuxboot/heads#1600 open, opened by JonathonHall-Purism on 1 Feb 2024 | GitHub API |
| AMD Zen 5 results: signal with the default lazy switching in PVH and HVM qubes, none with `spec-ctrl=eager-fpu=1`; no load slower beyond the spread between boots, two faster; KSM off | proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu and -eager-fpu-cost, advisory 77 paragraph 2 |
| EXP-U36 runs on 4.3.2 and R4.4 and the 06 (c) rerun | proofs/QubesOS__EXP-U36-live-verdict and -06c |
| zfs#5 runs: with the fix `zpool import` listed and imported none of the qubes' pools | proofs/QubesOS__qubes-zfs__zpool-import-qube-volumes |
| split-gpg#125 refuses `--trusted-key` in backend and client, leaves the wrapper unchanged, so sops encryption through the wrapper fails; the older patch changes the wrapper | proofs/QubesOS__qubes-app-linux-split-gpg__disallow-trusted-key and __trusted-key |
| xen-devel grant-table report archived as msg01346 (HTTP 200) | lists.xenproject.org |

## Checks

- style-check `--kind issue --repo faycalbaklouti/qubes-os-security-lab` on all 42 files: 0 failures on every file; no new warning against each file's base (README 5 to 4; WORKAROUNDS keeps its W11 warning on the repository sentence, whose date changed from 17 to 18 December).
- render_md.py `--check`: 0 errors on all 42 files; no new warning against each base.
- Push gate `verification/maintainer-triage/check_index.py`: PASS, 88 linked issues; `pytest -q test_index.py` 14 passed.
- Render-tool quirk, not a page problem: the local renderer drops the last line (`rpm -q kernel kernel-latest`) of the `console` block in README step 1, on the base and on this patch alike. The Markdown source has the line.
