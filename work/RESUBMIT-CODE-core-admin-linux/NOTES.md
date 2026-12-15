# RESUBMIT-CODE-core-admin-linux lane notes

host aws2 boot_id f5499e3c-8777-430a-b19c-e05bdad32330; lab host aws boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725
model: Claude Fable 5.2 (lane configured as writer)

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-14T21:42:51Z
guide read: qubes-core-admin-linux (references/repos/qubes-core-admin-linux.md, families/agent-dom0.md) 2026-12-14T21:42:51Z
also read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6) 2026-12-14T21:42:51Z

## Session 01a2795f (resume 5), model Claude Opus 5.5 (writer gate fell back from Fable 5.2/5.1 on provider 503s)

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T11:08:53Z
guide read: qubes-core-admin-linux (references/repos/qubes-core-admin-linux.md 0e0b8e30, families/agent-dom0.md) 2026-12-15T11:08:53Z
also read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6) 2026-12-15T11:08:53Z
earlier attempts 1-4 all ended with "20 assistant turns in a row ended in an error" (503 bedrock provider unavailable); nothing was built, no lab or VM was started by them.


2026-12-15T11:55Z #250 live run, first attempt discarded: setup.sh wrote the hook to /usr/local/lib/python3.14/site-packages, which doesn't exist in the fedora-44-xfce clones, so setup exited 1; my monitor still ran t250r.sh, which then ran without the hook. Its output is set aside on perf2bm in /var/tmp/rcal250/attempt0-nohook/ and is not used. Setup fixed (mkdir -p the purelib dir, check that the hook loads) and rerun.
2026-12-15T12:00Z #250 live run, attempt 2 set aside (perf2bm /var/tmp/rcal250/attempt2-no-halt-wait/): qubes-vm-update returns while the template it started is still shutting down (state Transient, on main and on the PR alike), and t250r.sh started the next run at once, so whichever template was still halting failed with "done error" in both arms. The old proof's script had sleep 8 between runs. t250r.sh now waits (bounded, 180 s) until both templates are Halted before each run and prints the state when qubes-vm-update returned.
2026-12-15T12:08Z #250 live run, attempt 3 stopped and set aside (perf2bm /var/tmp/rcal250/attempt3-crash-left-running/): main's terminal run crashed in tqdm (ValueError: cannot convert float NaN to integer, as in the old proof), which leaves both templates running because qubes-vm-update dies before its shutdown step; the harness only waited for Halted, so the PR arm would have started on running templates. waithalt now shuts down a template left in Running and then waits for Halted. Attempt 4 reruns the whole sequence.
Correction 12:10Z: the cleanup for attempt 3 failed (pkill -f "bash t250r.sh" also matched the ssh shell running it, exit 255), so attempt 3's partial logs were not moved; attempt 4 overwrote them. attempt 4 starts by shutting both templates down, so its start state is clean.

## Session 01a279e6 (resume 6), model Claude Opus 5.5 (writer gate: Fable unavailable at start, family.note 13:30:56Z)

host aws2 boot_id f5499e3c-8777-430a-b19c-e05bdad32330
skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894 2026-12-15T13:33:59Z
guide read: qubes-core-admin-linux (references/repos/qubes-core-admin-linux.md 0e0b8e30, families/agent-dom0.md) 2026-12-15T13:33:59Z
also read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6) 2026-12-15T13:33:59Z
resume check 2026-12-15T13:33:59Z: perf2bm (boot_id 2b9452b8) has no LOCK holder and no package change from this lane; the #250 attempt-4 run finished at 12:09:16Z (/var/tmp/rcal250/logs); throwaway templates test-upd-odd and test-upd-normal still exist, Halted, NOTE END not yet logged. Council round 2 came back blocking for both PRs (254: 5 points, 250: 3 points) and has no RESPONSES.md yet.

2026-12-15T14:52Z work since the resume check
- #254: round 2 blocking points answered (council round-2/RESPONSES.md). Rewrite c902ed3 (tree fe2f62f3) on f2120f6.
  Shortstat against f2120f6: 267+/2- before, 272+/4- after (comment lines, the stdin= line, one test assertion;
  no new branch). Lab rcal254 (private, aws3, boot_id cc7727f5) ran stock/main/PR head/revision/main again with the
  published harness (e2e-v3.sh = e2e-v2.sh + J5); J5 needed a second pass (runj5.sh) because an rpm -qa glob found no
  gpg-pubkey on rpm 4.20. Results: PR-254/proof/RESULTS.md.
- #250: second commit dropped (its issue reference is wrong, see DECISION.md); a6a034e (tree 997702d4) on main.
  Shortstat against 2532b67: 162+/53- (4 files) before, 49+/9- (2 files) after. Live run on perf2bm (boot_id
  2b9452b8): PR-250/proof/logs/t250c1*.log.
- Duplication counts (C3.7): #250 `FormatedLine(self.qube.name, "err", line)`: 2 on main, 2 on head. #254
  keyring removal in qubes-dom0-update: 0 on base, 3 on head (start of run: a killed run's leftover; EXIT trap:
  abnormal exits; under the lock after the download: normal end), each a different exit; `rpmkeys --dbpath` with
  the temporary database: 2 places (import, -K) plus rpmcanon's `--dbpath=`, one database.
- WARN sentences. #254 commit-msg S11 (5x): the warnings hit dnf option names (`--dump-repo-config`,
  `--releasever`, `--allowerasing`), not dashes. #254 shape `size` 94 non-test lines: marmarek's three-part
  design needs the export helper (50), the receiver check (28+/4-), the export and removal in qubes-dom0-update (12)
  and the spec lines (3). #250 commit-msg S11: the option name `--just-print-progress`. #250 shape `same-stmt`
  FormatedLine: 3 places on main and on the head; the commit doesn't add one.
- CI on aws3 (work/logs/ci-run-r3.log): main 45 passed; #254 revision 59, its merge with 2532b67 59, base+test 14
  failed; #250 commit 47, main+test 2 failed; lint and mypy clean on every tree.

2026-12-15T15:22Z proofs and labs
- Proof folders (written by Claude Opus 5.5): proof-for-publish/QubesOS__qubes-core-admin-linux__254-keyring-rpmcanon/
  and proof-for-publish/QubesOS__qubes-core-admin-linux__250-progress-values/. Lab identifiers scrubbed (build host
  name, host names in script comments); the one IP left is dnf's own output for the public mirror
  mirrors.edge.kernel.org. #254 logs renamed without the e2e- prefix (the checker reads e2e-* as lab qube names).
- style-check --kind issue: #254 README 0 failures, 2 warnings: W11 on the dom0 package list (versions the reader must
  match, kept) and S6 on the fixed-form models line. #250 README 0 failures, 0 warnings.
- Lab rcal254 on aws3 removed at 15:17Z (teardown.log on aws3 /srv/e2e/runs/rcal254/; capacity after: 4/5 labs).
- perf2bm: throwaway templates test-upd-odd and test-upd-normal still there until #250's council round 3 ends.
- Council rounds 3 for both PRs started 14:45Z/14:50Z; council.py waits for a critic slot (48 critics running on aws2,
  limit 42 for RESUBMIT items).
