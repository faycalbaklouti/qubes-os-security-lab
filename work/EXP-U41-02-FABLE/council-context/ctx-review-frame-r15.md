# How to read round 15

This round is a writing and correctness review of an RFC patch series for the Linux igb driver, of the private report
that goes with it to the igb maintainers and the kernel security team, and of the public proof page that both mails
link. The series fixes the unicast MAC filters that SR-IOV VFs ask the PF for: filters that stay after a VF reset, and
a receive address entry that moves from one pool to another.

Round 13 judged the earlier versions clean (GPT 6.3 Astra and Gemini 4 Neon). A mail judge then held both mails on
four points, and the orchestrator decided how to resolve them (ctx-hold.txt). These files are the fix:

(a) Disclosure. The cover letter, both notes below --- and the report now say near the top that AI agents found the
bugs, wrote the patches, the test scripts and the texts, and ran the tests, that models of other families reviewed
them, and that no person has reviewed or tested the series. Each asks a maintainer to review it and take it over. The
models are named on Assisted-by: lines in the cover letter and the report, and on "Models used:" lines in the patch
notes. The pseudonym sentence is gone: the reason for the missing Signed-off-by is now the rule of
coding-assistants.rst that an AI agent can't certify the DCO.
(b) Reproducer. A reproducer has been public in our tracker since 15 Dec, and the orchestrator decided it stays
public. The texts no longer call it private. The cover letter and the report link the advisory and that reproducer,
and the report says once that security-bugs.rst asks reporters not to publish one. The proof page now carries the
three test scripts (section "Test scripts").
(c) The cover letter is named series/0000-cover-letter.txt, because the tool that publishes the proof page fills the
link only in .md and .txt files.
(d) Base. net-queue dev-queue was rebased, and 41ffdc2844dc is no longer on it. The two commits were moved onto the
new head 78bbcc7d51cb with the same diffs and messages (ctx-rebase.txt). Shape round 14 (GPT 6.3 Astra) said ship for
the new tree. The texts now say that the tests ran on kernels built from 41ffdc2844dc, that git am applies both
patches unchanged to 78bbcc7d51cb, and that the igb driver there differs only in one memcpy() length of the AF_XDP
zero-copy code. The W=1 builds, checkpatch, get_maintainer and git am ran again on the new head (ctx-checks.txt).
The runtime tests did not run again.

The other paragraphs of the four mail files are those that round 13 judged. In the proof page the third paragraph,
"What ran", "Builds and checks", "Test scripts", the Files table and the Models used line changed.

Please judge the five files the way the igb and netdev maintainers would, and the kernel security team for the
report, with the kernel's process documents in ctx-kernel-process.txt. Check that (a) to (d) are resolved, that each
new sentence is true against ctx-results.txt, ctx-rebase.txt and ctx-checks.txt, and that the changes added no new
error. This is a closing round: raise as blocking only what a maintainer or the security team would reject the mails
for, or a factual error. Wording preferences will be answered but not applied, since each change needs another round.

Answer in one reply that contains the four sections PROMPT.md asks for. A reply that only plans the review counts as
no review.

Fixed facts that are not up for review here:
- The placeholders <PROOF_URL> (cover letter, report) and <MESSAGE-ID> (report) stay until the mails are sent: the
  proof page gets its permalink only when it is published, and the Message-ID exists only once the series is out.
- The commits carry no Signed-off-by, because AI agents must not add one (coding-assistants.rst). The user decided
  on 17 Dec that agents send the mails, so the texts say plainly that no person reviewed them.
- Model names appear only on disclosure lines (our mechanical check). The patch notes use "Models used:" lines,
  because checkpatch.pl in this tree reports every Assisted-by: line as a non-standard signature with an unrecognized
  email address; with them it reports only the missing Signed-off-by (ctx-checks.txt).
- The reproducer stays public: the orchestrator decided so, and published history is not rewritten.
- "Written with AI assistance." ends each mail and each note.
