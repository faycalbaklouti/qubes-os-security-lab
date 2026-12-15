# How to read round 13

This round is a writing and code-correctness review of an RFC patch series for the Linux igb Ethernet driver, and of
the separate private mail that carries its test scripts. The series fixes the bookkeeping of the unicast MAC filters
that SR-IOV virtual functions (VFs) ask the physical function (PF) for: filters that stay after a VF reset, and a
receive address entry that moves from one pool to another.

Rounds 7 and 9 to 12 judged earlier versions of these texts and found no blocking point; in round 12, Gemini 4 Neon and
Gemini 4 Carbon answered "ready" with no point at all. GPT 6.3 Astra found two errors in REPORT.txt, both fixed: the
scope sentence before "Affected version" now says what the tests showed, and under "Workaround until the fixes are in"
the recreation of the VFs now comes before setting their MACs, because creating the VFs again clears a MAC that the host
set. ctx-round12-responses.md answers all four of its points. The cover letter and both patches are byte for byte the
files that round 12 judged; only those two paragraphs of REPORT.txt changed. The code is unchanged: the shape round 8 judged the same tree
(b4085f3dfdf89999fdbc2fb1269a233d0e1f235a) and all three critics said ship.

Please judge the four mail files the way the igb and netdev maintainers would, with the kernel's own process documents
quoted in ctx-kernel-process.txt and the norms files. Check that the two changes listed in ctx-round12-responses.md are right
(ctx-after-series.c now has igb_vf_configure() and igb_enable_sriov(), and ctx-results.txt the base-run lines for the
recreation) and didn't introduce a new error, then check the whole text once more. This is the closing round: raise as blocking only what
a maintainer would reject the series for, or a factual error against ctx-results.txt or ctx-after-series.c. The author
will change the texts after this round only for a factual error; wording preferences will be answered but not applied,
since each change needs another round.

Answer in one reply that contains the four sections PROMPT.md asks for. A reply that only plans the review counts as no
review.

Fixed facts that are not up for review here:
- The placeholders <PROOF_URL> (cover letter, report) and <MESSAGE-ID> (report) stay until the mails are sent: the proof
  page gets its commit permalink only when it is published, and the Message-ID exists only once the series is out. The
  report's temporary section tells the sender how to fill both.
- The commits carry no Signed-off-by: the submitter is a pseudonym, and AI agents must not add one
  (coding-assistants.rst). The series is an RFC for that reason.
- The commit messages name no model: our own mechanical check keeps model names to disclosure lines, and an
  Assisted-by: trailer makes checkpatch.pl in this tree print a warning and an error per line (no tree, mainline
  included, lists Assisted-by in checkpatch.pl or Documentation/process). The cover letter and the report name every
  model and its steps on Assisted-by: lines, which don't enter git history, and each note below --- points to them.
- "Written with AI assistance." ends the cover letter, the report and each note below --- under our standing
  disclosure rule.
- The test scripts appended to the report are the ones that ran, except for one comment line in the header of
  igb_vf_filter_test.py, which now says that the series fixes the reset and owner groups.
