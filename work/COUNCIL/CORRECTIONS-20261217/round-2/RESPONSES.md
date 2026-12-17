# CORRECTIONS-20261217 round 2: responses (author: anthropic/claude-opus-5-5)

Result of the round: clean (the reader restated the lead). Every cut and every reader point is answered below. One reader point needed new words in page 67, so round 3 runs on the final docs.patch.

Scope rule for this lane (brief of 17 Dec): change only the lines the facts made wrong. A cut that rewrites an existing line this lane doesn't otherwise touch is rejected as out of scope, even when it is shorter.

## Cuts (critic: openai/gpt-6.3-astra)

1. "Open pull request [Whonix/onion-grater#16](...) fixes it without the profile option in the patch above." Rejected: the subject has no article and reads as a fragment, and "fixes it" brings back the merged-or-proposed question the round 1 reader asked. The row keeps "Its fix is the open pull request [...]. Unlike the patch above, that fix has no profile option."
2. Shorter prototype clause in the page 67 Fix row. Rejected: existing text, accurate, out of scope; "it drops retries" is also less exact than the page's wording.
3. "Next to the existing extent check, reject reads or writes that exceed their data buffer at the current sector size." Accepted.
4. "The scanned ranges contained only bytes the test had written." Accepted: it keeps the qualifier.
5. "The test build would still accept a new sector size on reconnect, such as after suspend and resume." Accepted.
6. Shorter last sentence of the page 67 Fix section (why the prototype isn't proposed). Rejected: existing text, accurate, out of scope.
7. "The pull request is `sec:low`, the Salt twin `sec:mid`." Accepted.
8. "Two live runs on bare-metal Qubes OS 4.3.2." Rejected: it drops the unit tests from the row that says how the finding was proven, and the page had them there before.
9. "Each patch passed its live run and unit tests." Rejected for the reason of round 1, point 10: the row has to say that the revised patch, the one submitted, passed the run after the real paranoid restore.
10. Merged first-run sentences in the page 87 Impact section. Rejected: existing text (this lane only added "first"), out of scope.
11. "Through the root shell service, `id -u` returned `0` in the target." Rejected: it drops the agent. The point of the sentence is that the restored qube's own service ran a command as root in the target.
12. "Neither run used an Ansible Vault password file." Accepted.
13. Rewrite of "Any other class under such a name, ..." in "Am I affected?". Rejected: existing text, out of scope.
14. Rewrite of "qubesd refuses a taken name, ..." in "Fix state". Rejected: existing text, out of scope.
15. "The extra check is redundant in dom0 because ...". Rejected: "in dom0" reads as every call of the helper, which always runs in dom0, while the reasoning holds for plays started from dom0. "On the dom0 path" keeps that.
16. Rewrite of "Rejecting restored names that start with `disp-mgmt-` ..." in "Fix state". Rejected: existing text, out of scope.

## Reader (openai/gpt-6.3-astra)

- Answer 5, "Why does advisory 87 retain MEDIUM in its filename when the PR is sec:low?": the text no longer states a rank (round 1). Renaming the file is for the documentation lanes, which keep links and the index valid; it is a follow-up in SUMMARY.md.
- Answer 5, "whether the Windows report proposes exactly the three tested changes or the stronger lifetime restriction, since the opening sentence of the Fix section suggests the former": changed. The Fix section now opens "The reference change has three parts:", and the paragraph about reconnects says "The upstream report proposes the same three parts, but with a first part that keeps both sizes for the frontend's lifetime to prevent this." This matches the mail (archive msg00083), whose first change keeps the sizes "from the first connect for the lifetime of the frontend".
- Answer 6, sentences to skip: the two Salt sentences on page 87 are existing text with the facts about the twin report and the hidden restored qube; they stay. "In both runs the planted qube was an `AppVM` based on the test template." stays: it tells the reader which class the check above flags. The two Models used lines are the model disclosure and stay.
- Answer 7: tracker pages have no Testing and verification fold; the proof links are in the pages.
