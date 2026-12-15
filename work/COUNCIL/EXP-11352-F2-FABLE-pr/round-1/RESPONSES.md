# PR text, round 1: responses (author of the revision: Claude Opus 5.5, 2026-12-15 ~15:50 UTC)

Result was `incomplete` (only GPT 6.3 Astra valid, 7 blocking points; both Gemini critics returned empty answers). The visible text was written again from the final diff and the proof, the folds were rebuilt from the verbatim files of the run of the final tree, and round 2 judges the result.

## openai/gpt-6.3-astra, blocking

1. "software in the qube reaches destinations its firewall rules forbid" claims more than was observed (packets that reached the upstream qube). Fixed: "software in the qube can send packets past the firewall of its net qube to addresses that its current rules block", and the table says it counts packets "which left the net qube".
2. "the firewall fully protects against such unintentional leaks" misquotes the documentation, and "the old rules are ones the user once set for that address" is wrong for a new qube with a deleted qube's address. Fixed: the exact words "can fully protect against" with the link; the second clause is gone, and the priority sentence now gives the two limits that hold in every case ("it needs that earlier state, and the old rules apply only until qubes-firewall has loaded the current ones").
3. "qubes-firewall needs seconds" and "the window lasts seconds" generalize delayed DNS replies; the visible table picks four cases and hides the unresolved one. Fixed: "The test DNS server answered hostname lookups after a set delay of 2.5 to 10 s, to show how long the old rules stay in force." The table has three rows: one representative case, the deleted-qube case and the unresolved case (the busy-service limitation); the control is a sentence; the other cases are folded, and one sentence says they gave the same result. What the numbers measure is said before the table.
4. "Nothing passed a net qube that had never seen the address" would also hold for a disconnected client. Fixed with the suggested wording ("allowed traffic passed and no blocked packets arrived").
5. The title doesn't match the unprefixed commit subject. Accepted: "Block a qube's address in the netvm it leaves [sec:low]" (repository guide sections 5 and 6: unprefixed capitalized subjects; qubes-description-quality D2.1: a one-commit PR's title is the commit subject plus the tag).
6. The unit and CI fold held a prepared summary, and the regression fold had no stock output. Fixed: one fold per run with verbatim files, each under its path in the proof folder: for each package, the case output (`counts.txt`, `events.log`) and the swap log; the `results.txt` of every regression list on every package that ran it; the counts of the fast-lookup, IPv6 and Debian runs on both packages; the complete pytest output of the unit run on `main` with the new tests and on this commit, the summary of the reverted run and of the eleven mutants; the CI commands, their exit codes and the last lines of each output, marked as a local run of the commands in `.gitlab-ci.yml`, not the project's CI. The baseline failures stay listed, with the comparison to `main`.
7. The proof README overclaims ("fixed by a change in qubesd", "With the fix none got through", "All of these passed ... with the stock package before it"). Fixed in the README: its first paragraph names the unresolved case, the fast-lookup comparison is apart from the list of checks that passed, and "can fully protect" is quoted.

## openai/gpt-6.3-astra, non-blocking

- Lead with the effect. Accepted: sentence 1 says what the net qube does after a qube starts or comes back.
- Split the condition from the examples. Accepted ("The net qube must still hold less strict rules for the address. In a default installation, that's the case after ...").
- Compress the repeated "qubesd publishes". Accepted: the second and third mention use "qubesd" and "It".
- State the general limitation first. Accepted: "The old rules still apply if a qube connects with the address before qubes-firewall has processed the drop-all rules, as in the last row."
- Give the release and hardware once. Accepted: the grounds say where it was reproduced, and the verification sentence says "The test ran three times on that system".
- "#1011 ... needs a rebase" is not established by overlapping subject matter. Checked: `git merge-tree` of this commit and #1011's head a64b06fa reports "CONFLICT (content): Merge conflict in qubes/vm/mix/net.py". Kept as a fact: "#1011 changes the same lines of `qubes/vm/mix/net.py`, so whichever is merged second needs a rebase."
- Legend wording in the folds. Accepted: one legend in the first fold, in separate sentences.
- The S6 warning on the model line. Kept: the line is required as one sentence.
- The proof README's IPv6 rows and the check's qualification. Accepted in the README.

CHOICE "B with 2": matches PLAN.md.
