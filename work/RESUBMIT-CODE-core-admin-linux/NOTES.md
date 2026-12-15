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
