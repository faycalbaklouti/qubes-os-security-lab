Yes, #47 fixes every case from #45 and #46 that I have. I ran everything on f1f4c823.

- `dune runtest`: all 8 tests pass. Against main's ring.ml, the test binary loops until a 120 s timeout kills it, so the new tests catch the bug.
- The 2^32 wraparound program from #45: 4294977400 requests and 4294977400 responses, all in order, exit 0.
- qubes-mirage-firewall 1c582c8 with the ring pinned to #47, on Qubes OS 4.3.2:
  - A client qube sets req_prod behind req_cons on the firewall's TX ring. On main, the firewall dies with "allocation failure during minor GC". With #47 it keeps running, and another client still passes ping, DNS, UDP and HTTP.
  - The net qube sets rsp_prod to 0xfffffff0 on the firewall's RX ring. On main, the firewall crashes the same way. With #47 it keeps running.

  In both cases the firewall's CPU time stayed at 0.1 s over ten seconds, so it isn't spinning.

On consuming nothing vs raising, here is only what the runs showed. Neither approach crashed the firewall. With #47 the firewall printed nothing on its console, and the hostile peer's ring just stopped. With #46, the same two attacks logged a `Failure` that named the ring and the bad index ([#46 proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/238befc8d91f79741fbe705bbc307f693b392936/proofs/mirage__shared-memory-ring__46/README.md)). That log line is the only difference I saw.

One separate thing: lwt_test calls `run_test_tt`, which doesn't set the exit code, so a failing case doesn't fail `dune runtest`. Against #46's ring.ml the tests report 4 errors and 2 failures, and the run still exits 0. Those failures are expected, because the tests check that nothing is consumed. #46 had a separate commit for the exit code.

I didn't fault-inject the block rings or build with 32-bit OCaml. All logs are here: PROOF_URL
