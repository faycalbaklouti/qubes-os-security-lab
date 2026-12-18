BLOCKING: none

NON-BLOCKING:
- Smallest change | One integration test must free grants while another qube maps them, confirm the reclaim timer ran during a free, and check for the accounting warning. The diff does only that and packages the helper.
- State ownership | `ReclaimTimer.parse()` owns expiry and handler timestamps (`tests-data/free-mapped-grants:144-162`). `grant_side()` schedules the frees and counts overlaps (`:198-228`). `Peer.send()` and `Peer.wait()` own command sequencing (`:172-183`); `map_side()` acts on each command and acknowledges it (`:241-263`). The test owns the CPU cap (`qubes/tests/integ/misc.py:204-205,225-228`) and checks the result (`:229-247`). No second implementation computes the expiry or counts overlaps.
- Existing helpers | The test uses the existing default-template fixture, `make_vm_name()`, `create_remote_file()`, `run()`, `run_for_stdio()` and `SystemTestCase` cleanup. I searched the base for `gntalloc`, `gntdev`, `setSchedulerParameters`, `sched-credit`, `trace_pipe`, `timer_expire_entry` and `gnttab_handle_deferred`. No existing helper implements this workload.
- Deletions | None. The overlap assertion at `qubes/tests/integ/misc.py:236` prevents a passing run that never exercised the timing condition. The warning check at `:240-247` tests the regression itself. No test exercises only a guard.
- Scope | The CPU cap, tracing and grant limit affect only the test qubes. `rpm_spec/core-dom0.spec.in:567` packages the helper that `Makefile:207` already installs. No production operators, defaults, public behavior or existing tests change.
- Verification | All three reconstructed files match the patch's blob IDs. The staged CI copies of the test and helper differ from the final patch, so their results alone cannot establish coverage of this exact tree. I did not run the live test.

CHOICE: n/a
VERDICT: ship
