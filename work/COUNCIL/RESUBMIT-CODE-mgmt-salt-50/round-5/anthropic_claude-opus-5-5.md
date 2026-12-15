BLOCKING: none

NON-BLOCKING:
- P1 mixes past and present tense for the old behaviour (S4): "could get a root shell in a target qube the next time qubesctl ran for that target" | Use the present, as the repository's own bodies do for a problem (QubesOS/qubes-mgmt-salt#47, "Salt 3008 doesn't print ..."): "A qube restored from an untrusted backup gets a root shell in a target qube the next time qubesctl runs for that target. qubesctl uses any qube named ..." Also change "It gave" to "It gives".
- P3 has a heavy subject (S2, eight words): "A DispVM that an earlier run left behind now makes the next run for its target fail." | "The next run for a target now fails if an earlier run left its DispVM behind."
- P3 claims more than the code does (T7): "so remove it in the cleanup when setup or start fails." The code removes the DispVM only when `kill()` reports it never started. When a start fails after the domain exists, qubesd removes the DispVM itself (the TESTS.md `qrexec_timeout` row). | "so the cleanup removes it when kill() reports that it never started."
- P4 names the wrong action (W2/S3): "Raising it would replace the SystemExit". The cleanup doesn't raise the error, it only lets it propagate. | "Letting it propagate would replace the SystemExit, and qubesctl would hang until it is killed."
- The evidence that the guard ran on 2875bb75 is an inference: `SystemExit: 130` came 8.3 s after the call, against 1.0 s on main, and the c4bdb40c chain took 8.0 s. No log line shows the `QubesVMNotHaltedError` branch being taken. This closes round 4's blocking point, because the outcome that matters (exit 130, only `SystemExit`, no rule left) was observed on the shipped tree. | In the PR proof (FACTS.md), state it as an inference with its reason: "the 8.3 s delay matches the removal waiting for the start, as in the c4bdb40c probe". Don't add it to the commit message.
- The inner comment "# qubesd completed a start that was interrupted here" is ambiguous (W7): "here" can mean this line or qubesctl. All three round-4 critics raised it. Changing it means a new tree and a new shape review, so it isn't worth a re-proof on its own. | Change it only if the tree is rebuilt for another reason: "# the interrupted start completed; leave the DispVM running".
- The commit body is about four times the repository's p90 for body length (qubes-mgmt-salt.md section 5; PRS.md section 3). Length is information only. Each paragraph carries one fact a maintainer would ask about: the hole, the new failure mode, the cleanup, and the bare `pass`. | No cut needed. Keep the PR body to the commit body plus one verification sentence and the folds, as D2.1 allows for a one-commit PR.

Notes on the decisions, all agreed:
- **Creation outside `try`, nothing reused, dead `is_running()` check dropped.** This matches Marek's `RestoreInDisposableVM` ([dispvm.py#L368-L376](https://github.com/QubesOS/qubes-core-admin-client/blob/9bd168a0688eb48ff711a45994b393adcb1d9945/qubesadmin/backup/dispvm.py#L368-L376)) and C2.4.
- **The four property writes moved inside `try`.** A failure in them is now cleaned up. Revoking rules that were never added is harmless, because `qrexec_policy()` ignores the `ValueError`.
- **The `except` split into two handlers.** The two exceptions need different handling, and each handler stays narrow, as Marek asked in QubesOS/qubes-mgmt-salt#39.
- **The `QubesVMNotHaltedError` guard.** It fixes a failure reproduced on the built package (C3.8 outcome b). It keeps main's result for a Ctrl-C during the start, which QubesOS/qubes-mgmt-salt#48 exists to make clean.
- **Left out.** QubesOS/qubes-issues#10243 and the 21-character name clash stay out (C1.6, C3.3), and the documented `disp-mgmt-<target>` name is kept.
- **Trade-off.** A leftover DispVM now needs `qvm-kill` or `qvm-remove`, where main reused it. Maintainers would take that cost to keep a stable, documented name with no lookup. No maintainer statement weighs it directly.

The commit message claims only what TESTS.md and LIVE-FINDING.md show:
- The root file and pillar in the restored qube on main, and neither with the fix.
- The "already exists" refusal, with the existing qube left as it was.
- `qvm-kill` and `qvm-remove` for the leftover states.
- The hang, shown on c4bdb40c.
- 4.3 only, read from the source.

style-check: 0 failures, 0 warnings, and three low-level infos (W7 on line 6, S3 on lines 11 and 24), which are fine as written.

CHOICE: Keep option 1 (always create, keep the name) with guard G1. G1 follows the maintainer's own idiom for a fresh DispVM in `RestoreInDisposableVM`. It handles only the failure reproduced on the installed package and keeps main's result after a Ctrl-C. G2 adds a second `kill()` that would need its own handler. G3 leaves a halted DispVM after an out-of-memory start failure, which would block the next run. G0 leaves qubesctl hanging on 4.3.

VERDICT: ready after the non-blocking changes
