REPLACE "I ran everything on f1f4c823." WITH "I tested f1f4c823." because the results follow immediately.
REPLACE "Against main's ring.ml, the test binary loops until a 120 s timeout kills it, so the new tests catch the bug." WITH "Against main's ring.ml, the new tests catch the bug: the binary loops until the 120 s timeout." because the timeout shows how the tests catch it.
REPLACE "The 2^32 wraparound program from #45:" WITH "#45's 2^32 wraparound program:" because the shorter attribution is clear.
REPLACE "On consuming nothing vs raising, here is only what the runs showed. Neither approach crashed the firewall." WITH "In these runs, the firewall stayed up whether it consumed nothing or raised an exception." because one sentence answers the maintainer's question and limits the claim to the observed runs.
REPLACE "With #47 the firewall printed nothing on its console, and the hostile peer's ring just stopped." WITH "With #47 the firewall's console stayed silent and the hostile peer's ring stopped." because both observations fit in fewer words.
REPLACE "a `Failure` that named the ring and the bad index" WITH "a `Failure` naming the ring and the bad index" because the relative clause adds no detail.
DELETE "One separate thing: " because the paragraph break already marks the change of subject.
REPLACE "Against #46's ring.ml the tests report 4 errors and 2 failures, and the run still exits 0." WITH "Against #46's ring.ml, `dune runtest` exits 0 despite 4 errors and 2 failures." because this puts the misleading exit code first.
REPLACE "Those failures are expected, because the tests check that nothing is consumed." WITH "The failures are expected: the tests require that nothing be consumed." because the shorter sentence keeps the reason.
