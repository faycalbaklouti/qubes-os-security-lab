# PR text, round 2: responses (author: Claude Opus 5.5, 2026-12-15 ~16:35 UTC)

Result was `blocking` (GPT 6.3 Astra 5 points, Gemini 4 Neon 3 points); Gemini 4 Carbon timed out. The visible text and the folds were written again; round 3 judges them. Body size after the judge fills TRACKER_SHA: 60,367 characters.

## openai/gpt-6.3-astra, blocking

1. "that's the case after the user tightens the rules of a halted qube ..." doesn't by itself mean the net qube kept less strict rules. Fixed: "This can happen with the default firewall if the old net qube stays running and still holds less strict rules for the address." and the cases follow as examples of that condition.
2. "Rules tightened behind another net qube gave the same result as the first row, with and without qubes-firewall busy" blurs F2-3 and L1. Fixed: "With the rules tightened behind another net qube, the fix also stopped them." and the limitation sentence says when it doesn't ("if a qube connects with the address before qubes-firewall has processed the drop-all rules, as in the last row").
3. Rules already left behind at installation, and failed writes. Fixed: "A write that fails because the net qube is shutting down too is only logged. Installing the fix doesn't clear rules already left behind."
4. The folds lacked commands and complete output, and the proof link went to the README only. Fixed: every fold starts with its commands (the first fold with the whole job invocation and `job.log`); every file shown links to its raw copy in the proof folder through the same placeholder (`TRACKER_SHA`, which the judge fills from `publish_and_push.py`); the three unit runs are complete; the mutants are a linked file, not a summary in the fold; the CI fold says it shows the exit codes and the ends of the logs and links the complete logs (`tests.log` alone is 348 KB, more than the body limit). The third arm shows its swap log and counts and links its event log, to keep the body well under 65,536 characters.
5. "They need a Qubes OS dom0 (storage pools)" is not shown. Fixed in the PR and the proof README: "The same 50 tests failed or errored on `main` in this container", with both ID lists linked and the `main` summary line quoted from its file.

## openai/gpt-6.3-astra, non-blocking

- Lead with what leaks. Accepted: "A qube can send packets that its current firewall rules block when it starts or comes back to a net qube that still has older rules for its address."
- "It doesn't have to be malicious ..." Accepted: "Even non-malicious software can do this with its own traffic, and the documentation says the Qubes firewall "can fully protect against" such unintentional leaks."
- Delete the "Low priority:" sentence. Accepted; the condition, the duration and the tag say it.
- "It already writes the same entries ..." and link the parse error. Accepted: "Released agents already accept those rules: qubesd writes the same for an empty rule list." and the parse error links `qubesagent/firewall.py` lines 122-123 at 573c5c05.
- Two relative clauses before the table. Fixed: "The table shows how many packets to blocked addresses reached the upstream qube, and the time from the first to the last:"
- "to show how long the old rules stay in force" and the fast-lookup counterpoint. Accepted: "I delayed DNS replies for `dsthost=` rules by 2.5 to 10 seconds for these tests." and "With 0.1 s DNS replies, neither package let blocked packets through in five runs."
- "The regression checks below passed" while S01 logs an exception. Accepted: "The network regression checks passed on both packages"; the S01 exception is stated in the regression fold with a link to its journal excerpt.
- Fold 5 intro. Accepted in substance, newly worded.
- "#1011 ... needs a rebase". Accepted: "#1011 conflicts with this commit in `qubes/vm/mix/net.py`."
- Shorten the patch attribution and check the review credits. Accepted: "patch by Claude Fable 5.2 and Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5"; Carbon gave valid reviews of this patch in rounds 13, 15 and 16, Opus in rounds 1 to 5 and 7 (earlier versions).

## ai-gateway/gemini/gemini-4-neon

- BLOCKING 1, the DNS delay framed as a measurement, the fast-lookup result left out, the move-back claim too broad. Fixed: the delay is stated as a test condition, the fast-lookup result is in the visible text, the move-back sentence is narrowed (GPT point 2), and the security grounds now name the precondition: "The old rules apply until qubes-firewall has loaded the current ones, which can take seconds when a DNS lookup for a `dsthost=` rule is slow or updates of other qubes come first."
- BLOCKING 2, the model lines of the PR and the proof README disagreed, and the patch credit narrated edits. Fixed: both now carry the same line.
- BLOCKING 3, the `main` summary line wasn't backed by a file, and the cause of the 50 failures wasn't shown. Fixed: `unit/ci/main-summary.txt` is quoted under its link, and the cause is no longer claimed (GPT point 5).
- Opening scope (a different qube with a deleted qube's address). Fixed: "when it starts or comes back to a net qube that still has older rules for its address" covers a new qube starting.
- Pronouns. Fixed: "I reproduced these cases"; "Released agents already accept those rules: qubesd writes ..."; the "Low priority" sentence is gone.
- Code fidelity: "moves to another net qube" misses netvm none; "the same manually set address"; "a qube without rules"; "the released agent"; tense on the last line; unit tests and linters with the fix. Fixed: "after the qube stops or leaves that net qube"; "has the same address (possible with a manually set IP)"; "an empty rule list"; "the released qubes-core-agent-networking 4.3.48"; "the two new tests failed without the fix and passed with it". The linters are in the CI fold; the visible text keeps one verification sentence (D2.1).
- State that 4.3 is affected and the commit applies to `release4.3`. Accepted and checked (`git merge-tree` of the commit onto `release4.3` d092db8b: clean): "4.3 is affected, and the commit applies cleanly to `release4.3`."
- Fold labels and intros. Accepted: swap-log blocks are labelled as the swap to each package; the IPv6 legend now says what `ok6` and `b6` count; the regression fold intro is a sentence, names its scripts, says the third arm ran only two lists and links the S01 excerpt; the fast-lookup fold names its scripts and states the stock outcome.
