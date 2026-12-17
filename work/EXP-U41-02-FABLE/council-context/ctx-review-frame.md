# How to read round 16 (closing re-review)

These are the same five texts as in round 15: an RFC patch series for the Linux igb driver (cover letter and two patches),
the private report that goes with it to the igb maintainers and the kernel security team, and the public proof page both
mails link. Round 15 (cut and reader test, GPT 6.3 Astra) was clean. ctx-round15-responses.md answers each of its cuts and
reader points. ctx-review-frame-r15.md explains the hold fix of 17 Dec that round 15 judged (gates a to d of ctx-hold.txt).

Changes since round 15:
- Recipients. At dev-queue 78bbcc7d51cb, MAINTAINERS lists Jacob Keller as a third igb maintainer (added on 10 Dec), and
  Alexander Lobakin and Maciej Fijalkowski as reviewers. get_maintainer.pl now gives them (ctx-checks.txt). So the series has
  them in To and Cc, and the report goes to the three maintainers.
- The report's reason for copying security@kernel.org was "two or fewer maintainers", which is no longer true. It is now "a
  first report", the first case listed under "Copying the security team" in security-bugs.rst (ctx-kernel-process.txt).
- The cuts of round 15 that touched new text were taken. Those that only reworded text judged in rounds 7 to 14 were not.
- The cover letter lost one build sentence and one pointer sentence. The report lost two sentences and gained one: with both
  patches the guest still gets copies of the frames for the PF address on the emulated 82576.

This is the closing round. The author will change the texts after it only for a factual error.

Fixed facts that are not up for review here:
- The placeholders <PROOF_URL> (cover letter, report) and <MESSAGE-ID> (report) stay until the mails are sent.
- The commits carry no Signed-off-by, because AI agents must not add one (coding-assistants.rst). The user decided on 17 Dec
  that agents send the mails, so the texts say plainly that no person reviewed them.
- Model names appear only on disclosure lines. The patch notes use "Models used:" lines, because checkpatch.pl in this tree
  reports every Assisted-by: line as a non-standard signature with an unrecognized email address.
- The reproducer stays public: the orchestrator decided so, and published history is not rewritten.
- "Written with AI assistance." ends each mail and each note.
