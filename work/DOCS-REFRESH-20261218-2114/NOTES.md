# DOCS-REFRESH-20261218-2114: notes

skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-18T21:16Z. No context compaction so far.

Model of this session: anthropic/claude-fable-5-1 (PI_MODEL=claude-fable-5-1, provider anthropic; family.note 21:14:59Z: the writer gate moved the lane from Fable 5.2 to Fable 5.1).

Host check: aws2 `qubes-lab-aws2`, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636.

Base: `1adebf4653083dd294b47f198cc93cfae180ac92` (20:48:47 UTC), the lab checkout's HEAD and its `origin/main`.

Window: since 2026-12-18T15:13Z. The previous refresh (DOCS-REFRESH-20261218-1513, published as `d149e8a11` at 16:14 UTC) carried facts up to about 15:40 UTC.

## Sources of every new fact (checked 18 December, 21:15 to 21:35 UTC)

| Fact | Source, check time (UTC) |
|---|---|
| The Tor Browser freeze audit is public: `14cabb9b3` (18:58:47) added docs/audits/tor-browser-preloaded-freeze-2026-12-18.md and the proof folders proofs/whonix__tor-browser__preloaded-disposable-freeze/ and proofs/whonix__tor-browser__preloaded-disposable-freeze-amd-zen5/; no README entry, no proof-index row, no link from any other page | `git log --since 15:13 --name-status`; grep for the folder names in the tracker |
| Its facts: a Qubes-Whonix user reported on 10 December in the Whonix forum and on 18 December in the Qubes forum thread; Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix-Workstation disposable; 116 browser starts on one bare-metal Qubes OS 4.3.2 machine with the reporter's versions and 20 on a second (AMD Zen 5), none frozen; cause and responsible project unknown, nothing went upstream; the page publishes the test record and a capture kit (Tor Browser's own profiler, started by signals, no ptrace, which Whonix blocks); three side issues stay as tracker notes (two proposed `bug:low`, one already tracked as qubes-issues#11264); not a security issue | the audit page and the two proof READMEs in the tracker at the base |
| FORUM-TB-FREEZE-20261218 STATUS: the forum reply is final (the user posts it; agents have no forum credentials); FINDINGS-FORUM-TB-FREEZE-20261218 and FORUM-TB-FREEZE-20261218-ver: done | STATUS files, 17:38 to 19:19 |
| Kicksecure/privleap#11 closed as completed at 21:13:39Z by faycalbaklouti with comment 7853519661: on arraybolt3/trixie, `64790b14` stops an action from inheriting the previous action's StreamStdin and `b147e2b7` makes a second StreamStdin key in one action an error; neither is on master (f78dcfdd, 4 Dec); ArrayBolt3 said at 20:46:22Z he lacks close rights | JUDGE-QUEUE/done/CLOSE-PRIVLEAP11-20261218.md (21:13), the item JSON, the lane's facts.md and NOTES.md; anonymous API `GET /repos/Kicksecure/privleap/issues/11` at 21:2x: state closed, state_reason completed, closed_at 2026-12-18T21:13:39Z, closed_by faycalbaklouti, 5 comments |
| DemiMarie on QubesOS/qubes-app-linux-split-ssh#3 at 20:17:02Z: "I would switch to Python for this." (comment 7852198441); the PR stays open | GITHUB-SNAPSHOT taken 20:30:01Z |
| besendorf on QubesOS/qubes-issues#11425 at 16:37:12Z: "see https://github.com/QubesOS/openqa-tests-qubesos/pull/69#issuecomment-7802092354"; that comment (17 Dec 09:54) says xorg-server 26.1.0-1 still provided the old ABI version strings so pacman accepted it, that Qubes needs to update the ABI dependencies and rebuild gui-agent-linux, and that he would report it to Arch | snapshot 20:30; anonymous API for the openqa-tests comment at 21:2x. No change to the fix state of #11425 (#282 still open), so no page changes |
| No merge or closure of our items between 15:17 and 20:30: the snapshot held 239 open items at both times and no new item was opened (no done note except the privleap closure) | INDEX.json taken_at and count; JUDGE-QUEUE/done since 15:13 |
| Maintainer comments since 05:57 on the findings of UPSTREAM-STATUS.md: only DemiMarie's on split-ssh#3 (20:17); labels on #11423 and #11424 don't count there. Other updated items (#1438, #1045 to #1051, #11425) aren't security findings | snap.py since 05:57 over the 20:30 snapshot |
| Every item that advisory 62's upstream table and advisory 33's upstream table call open was still open at 20:30 (present in the snapshot); the items they call closed or merged are absent; no maintainer comment since 17 December on them except DemiMarie's on split-ssh#3 and her 17 December one on qubes-builder-gentoo#15, which advisory 62 already carries | check3.sh over the snapshot |
| R4.3 dom0 `current` (fc41) still has xen-hypervisor 4.19.6-7, qubes-gui-daemon 4.3.20, kernel 6.18.64-1, kernel-latest 7.3.5-1, kernel-612 6.12.118-1, qubes-db 4.3.3, qubes-core-dom0 4.3.53; `current-testing` has Xen 4.19.6-8 and -9 and qubes-db 4.3.4; none of 6.18.66-2, 7.3.7-2, 6.12.120-2 in `current` | yum.qubes-os.org listings, 21:21 |
| qubes-secpack `main` = `32b11ee0` (QSB-132); newest XSA on xenbits is XSA-552 | `git ls-remote`, xenbits.xen.org/xsa/, 21:21 |
| No EXP-* or *-ver lane STATUS changed since 15:13 except FORUM-TB-FREEZE-20261218-ver (done); no held/ note | find -newermt |

## Checks

- Base comparison (`base/` worktree at the base commit): no changed file gains a render or style finding. README.md 0 failures and 4 warnings on both; proofs/README.md 53 failures on both (all "nested lab" rows, two Whonix version strings read as IP addresses, and the table-width render error, as the previous refresh's follow-up 1 says) and its one render error on both; UPSTREAM-STATUS.md 0 failures, 1 warning on both after the opening sentence was split and the disclosure sentence kept to 35 words and 5 clauses (the checker's S6 limits); advisory 33 0 failures, 18 warnings on both; advisory 62 0 failures, 39 warnings on both.
- Push gate `verification/maintainer-triage/check_index.py`: PASS on the base (89 linked issues, 7703 local links) and with the patch (89, 7705: the two new index rows). `pytest -q test_index.py`: 14 passed.
- Renders: full pages before and after for all 5 files (desktop and phone, light and dark, folds open), and close-ups of every changed spot in light and dark at both widths (`renders/changed-spots/`). I looked at the README paragraph (desktop and phone), the two index rows (desktop and phone; the index table scrolls sideways on a phone as it did before), advisory 62's privleap row (desktop and phone), UPSTREAM-STATUS.md's opening paragraph (phone) and split-ssh row (desktop), and advisory 33's upstream table (desktop). The README and advisory 62 close-ups were taken again after the round-1 and round-2 cuts.
- Council: prose rounds 1, 2 and 3 clean (GPT 6.3 Astra, cut and reader); answers in each round's RESPONSES.md. docs.patch (sha256 `65a7d5d9d2f3805f525bb7e8b37971f067715b68ac8380fb8cead5470f408b00`) is byte for byte the round-3 input and equals `git diff` of the clone.
- Apply check at 21:5x UTC: the lab tracker's HEAD and `origin/main` were `48d543765` (three commits after the base: the submissions list of 21:17 UTC, which already shows privleap#11 as completed, a data mirror and an ops sync; none touches the 5 files). `git apply --check` passes there.
- err.log of the lane holds a thread-wake notice and a missing-skill notice from the harness; neither affects the work.
