# Hold fix for RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377 (16 Dec 2026, claude-opus-5-5)

Hold (verbatim): the proof page the body linked (proofs/QubesOS__qubes-issues__11377-steps at e6bda37) was the text and run of lane RESUBMIT-ISSUES-qi-4, which left no transcript. The hold asked for the README to be written again in this session, ideally after re-running the steps.

## Why the proof was made again

That page came from a lane with no transcript, so neither its README nor its run can be tied to a model. This session re-ran the issue's four steps exactly as written. The run was on bare-metal Qubes OS 4.3.2 (KSM off, stock qubes-core-qrexec 4.3.15), 16 Dec 07:22Z, with no setup line. This session also wrote the runner, the checks, the cleanup and the README. None of the earlier lane's files is reused. The old folder is kept in `archive-holdfix/` in the lane dir and is no longer in proof-for-publish.

The result matches the 14 Dec run. The short call gives `arglen=5`, `exit=0`. The long call gives `Request refused`, `exit=126`. Step 4 fails with `connect /var/run/qubes/qrexec.caller: No such file or directory` (exit status 125). The daemon log ends with `Error while vchan recv params4(service_name), exiting`. The restart workaround then prints `ok`.

The new run differs on one point. Two forked `qrexec-daemon` processes for caller (parent PID 1, started before the call) were still listed after the daemon exited. The socket was gone, so they don't serve it. The body's old sentence "No qrexec-daemon process remains for caller." is therefore no longer supported, and it is removed.

A first run a few minutes earlier (07:20Z) gave the same output. Its process check used a `pgrep` pattern that matched itself, so it was rerun with `ps`. Only the second run is published. The first run's logs stay in the lane dir, `run11377/first-run/`.

## What changed in the body, and why there is no new council round

- In the fold, the two quoted log lines are replaced by the same lines from the new run, with their timestamps and PIDs.
- The sentence "No qrexec-daemon process remains for caller." is deleted. This is removal only.
- The proof line now lists checks.log instead of after.log and links PROOF_URL (the new folder).

Every other sentence is the round-3 text word for word. No claim in the prose changed.

`council.py` refused round 4: `COUNCIL-ROUND-CAP ... councils stop after round 3`. It runs another round only with a GRANT-ROUND-4 file that the orchestrator writes. So the plan round on PLAN-holdfix.md did not run, and no prose round ran on this edit.

A prose_writer.py draft from FACTS-holdfix.md is in body.holdfix-draft.md (WRITER-OUT model=claude-opus-5-5). It is not used, because it is new prose that no council round has cut. If the orchestrator wants it, it can write GRANT-ROUND-4 and GRANT-ROUND-5 in COUNCIL/RESUBMIT-V3-ISSUES-qi-10-qubes-issues-11377/ for a plan round and a prose round.
