# Facts for the reply on mirage/shared-memory-ring#47

Whom it answers: palainp, who opened #47 on 16 Dec 2026 and wrote "@faycalbaklouti, would you mind to try out this PR and try to reproduce your issues?". He also wrote that with #47 "we do not consume anything if a malicious other end tries to manipulate the shared counters while #46 raises an exception. I currently don't really know what would be the best solution."

What we ran, all on #47 head f1f4c823 (PR as of 16 Dec 08:4x UTC):
1. `dune runtest` as CI runs it: exit 0, all 8 lwt_test cases pass ("Ran: 8 tests", "OK").
   - The same 8 tests against main's lib/ring.ml: the test binary loops until a 120 s timeout kills it (so the new tests catch the bug).
   - Side observation: against #46's lib/ring.ml the tests print "FAILED: Cases: 8 Tried: 8 Errors: 4 Failures: 2" but `dune runtest` still exits 0, because lwt_test calls `run_test_tt`, which doesn't set the exit code. So a failing case doesn't fail CI. (#46 had a separate commit for this.) The failures themselves are expected: those tests check that nothing is consumed, and #46 raises instead.
2. The 2^32 wraparound program from the comment on #45, built against #47's lib/ring.ml: "OK: 4294977400 requests and 4294977400 responses in 21474887 rounds, all in order", exit 0.
3. The live runs from #46, on bare-metal Qubes OS 4.3.2, qubes-mirage-firewall 1c582c8 built with shared-memory-ring pinned to #47 (the build log shows the vendored ring.ml is #47's file), compared with main:
   - Client qube writes req_prod=1 behind req_cons=3 on the firewall's TX ring. main: "Fatal error: allocation failure during minor GC", firewall gone, innocent client's ping/DNS/UDP/HTTP fail. #47: firewall keeps running, same domain ID (4265) before and after, its CPU time is 0.1 s and still 0.1 s ten seconds later; the innocent client passes ping 2/2, DNS, UDP and HTTP after the attack.
   - Net qube writes rsp_prod=0xfffffff0 on the firewall's RX ring. main: same fatal error, domain crashed. #47: firewall still running (state -b----), CPU time 0.1 s and still 0.1 s ten seconds later.
   So every case of #45 and #46 we have is fixed with #47.

On his open question (consume nothing vs raise), only what the runs showed:
- With #47 the firewall printed nothing at all about the bad index on its console, and it didn't spin (CPU time flat over 10 s). The hostile peer's ring just stopped.
- With #46, the same two attacks (earlier run, #46 proof page) logged a `Failure(...)` naming the ring and the impossible index, and the firewall also kept running.
- Neither crashed. The visible difference in these runs is only whether the firewall logs something.
- No design argument beyond that.

Not covered: block rings (blkfront/blkback) weren't fault-injected; 32-bit OCaml not compiled.

Links:
- Proof page with all logs for this retest: PROOF_URL
- #46 proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/mirage__shared-memory-ring__46/README.md

Ending (added by us, not the writer): `Written with AI assistance (<steps and models>).`
