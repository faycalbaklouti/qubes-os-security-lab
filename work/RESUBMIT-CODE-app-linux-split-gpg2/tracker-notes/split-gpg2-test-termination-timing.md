# split-gpg2: `test_003_agent_kill` depends on a 2-second wait

Status: tracker note only (test reliability, non-security). Not part of QubesOS/qubes-app-linux-split-gpg2#43.

`splitgpg2/test_termination.py` `TC_Termination.expect_termination()` waits a fixed 2 seconds (`self.service.wait(2)`) for `qubes.Gpg2.service` to exit after gpg-agent is stopped. On a heavily loaded host (load average 33 on 32 cores, 15 Dec) one run of the full suite in a Debian 12 container failed `test_003_agent_kill` with `DidNotTerminate: splitgpg2 service did not terminate`. Repeated 30 times right afterwards it passed 30 of 30 on `main` and 30 of 30 with the #43 revision, so it is timing luck, not a code change.

A fix would wait for the service's exit with a timeout long enough for a loaded CI runner, or wait on the event that ends it. Not written.

The failing run's log was overwritten by the next run of the same script. The failure line and the 30-run repetition are recorded in the lane notes (NOTES.md, session 3). Found by Claude Opus 5.5, 15 Dec 2026.
