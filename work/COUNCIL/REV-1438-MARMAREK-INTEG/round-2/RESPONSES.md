# Responses, round 2 (patch), REV-1438-MARMAREK-INTEG

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (actual gpt-6.3-astra), 4 blocking and 8 non-blocking points. `git diff --shortstat origin/main`: before 3 files, 357 insertions (c9635c41); after 3 files, 367 insertions (551675ef). The growth is the four fixes below: the parsed refs, the skip only on exit status 1, the piped stderr of both sides, and the uncap only while vm1 runs. Each is a (a) fix in the code that owns it, with no new branch beyond what the point asked for.

## Blocking

1. Unchecked output of vm1 in a root command in vm2. Fixed (a): the test parses the line as comma-separated integers (`str(int(ref))` for each) and builds the command from those, so anything else raises `ValueError` before vm2 runs a command.
2. Every nonzero exit became a skip. Fixed (a): only exit status 1 of `test -e` skips, and anything else is raised, the same pattern as the neighbouring reboot test (`if e.returncode != 129: raise`).
3. Cleanup failure in the calibration run. Cause established, outside the patch: the harness's `remove_vms()` runs `"whonix" in self.app.default_netvm.name`, and this test host has no default net qube (`qubes-prefs default_netvm` is empty), so `cleanup_app()` raises `AttributeError` before it removes the qubes. The drain timeout and the leak assertion follow from that. The same line is in v4.3.53 (line 1177) and main (line 1195), and it is reached by every SystemTestCase test. A baseline run of an unchanged misc test on the unguarded harness shows the same error, see the proof. The run kit's tree carries a one-line guard there (`getattr(self.app.default_netvm, "name", "")`), documented as a property of this host. With it, the failure path was clean in the 180 s run on 6.18.66-2 (0 domains, 0 libvirt definitions, 0 volumes, 0 qrexec-client processes left). The success path is shown in the 7.3.9-104 runs. The harness line itself is (c): a separate follow-up, not folded into this PR, since openQA hosts always have a default net qube.
4. The overlap interval included sending the unmap command. Fixed (a): the helper computes the unmap delay and sends the command first, then takes `start` right before the dealloc ioctl, so [start, stop] is the free call alone, which is what "the timer ran during N frees" says.

## Non-blocking

1. Placement and fixtures: kept as the critic says.
2. Helper and packaging: kept.
3. Cleanup and diagnostics: fixed. The cap is removed only while vm1 runs, so a qube that died (a panic on warn_limit=1) can't hide the original failure behind a libvirt error. Both sides' stderr is piped and is the message of the exit-code assertion.
4. Tracing prerequisites: the check is now on `/sys/kernel/tracing/events/timer`, the directory with both events the helper enables. A missing `gnttab_handle_deferred` symbol makes the helper exit with that message, which the stderr now shows. The test fails then, and doesn't skip, because a Linux qube without that symbol has no grant table to test.
5. S1/T1 lead: taken ("The kernel can warn when a qube frees a grant that another qube still maps.").
6. S6/W7: taken, split into "If that empties the list, the counter reads -1 and the kernel warns. This panics qubes with kernel.warn_limit=1."
7. W4/T7 "often deschedules": taken in substance. The body says the cap is there "so that Xen can deschedule it between listing a grant and counting it", and the code comment says "can". It states the purpose, not a frequency.
8. T6 the tests-data sentence: deleted.
9. Verification: mypy has the same 3 errors on base and head (`qubes/vm/dispvm.py:803`, `qubes/ext/pci.py:46`, `qubes/tools/qubesd.py:33`), all in files this change doesn't touch, with mypy 2.5.0 from pip, not CI's Fedora package. The pytest collection errors came from the venv lacking `distutils` and `asyncore` on Python 3.12. CI installs setuptools and python3-pyasyncore for those, and the rerun with them is in the proof.

## Choice (run length)

Not taken: the critic would keep 60 s. The measured rate on this machine for 6.18.66-2 is 24 warnings in 481 timer runs (reproducer proof 14 in 271, this lane 1 in 52 and 9 in 158). At that rate a 60 s run (about 52 timer runs) misses the warning about once in 14 runs, so it isn't the reliable test marmarek asked about ("Is it reproducible easily enough to have reliable test?"). 7.3.9-1 measured 36 in 270. A longer run adds no code and no qube, unlike parallel qubes, which matches the critic's #999 point. So the load runs 180 s (about 156 timer runs), and the texts state the measured counts, not a predicted rate.
