BLOCKING: none

NON-BLOCKING:
- S4 tense mix in the setup paragraph: "The test policy had the rules of this file … except that its last deny has only `work` as source." The rest of the sentence and the paragraph describe a past run in the past tense. | Replace with: "…except that its last deny had only `work` as source."
- W9 term drift for one thing. The title says "the relay SSH service". The body says "the SSH transport service on the relay", "the SSH transport script on the relay" and "the SSH transport". The reader can't tell whether these are different objects. | Title: "Security: a remote-work qube can bypass RemoteVM policy via the relay's SSH transport [sec:low]". In paragraph 1, keep "SSH transport service" for the qrexec service and "SSH transport script" only where the script itself is meant. This is already the case, so only the title needs the change.
- T7 scope in the title: "bypass RemoteVM policy" can read as the remote host's policy too. The body's last sentence of paragraph 1 says that policy still applies. | Optionally use "bypass the local RemoteVM policy". Otherwise leave it, because the body states the limit in its opening paragraph.
- T2 placement: "The comment on line 70 refers to any other source and would need rewording." This sentence stands alone after the documents sentence, so it reads as an afterthought. | Merge it into the documents sentence: "So would the comment on line 70, which refers to any other source, and the two documents that cite line 68, […] and […]." Or keep the current order. The "So would" link that the author wanted to keep is preserved either way.
- D1.5 repetition: paragraph 1 ("two direct calls reached the SSH transport script on the relay") and paragraph 4 ("In runs 1 and 3 both direct calls reached the stub") report the same result. The first is needed for the D4.1 "what was shown" slot. | Optional: drop "In runs 1 and 3 both direct calls reached the stub." and start the next sentence with "In run 2, without the direct allow rules…". The folds and "The test ran three times." still carry runs 1 and 3. If the sentence stays, nothing breaks.
- Title length: 81 characters before the tag, against the roughly 70 that D3.3 and ISSUES.md s.3 give as the human median. This repository's own titles weren't measured in the norms files. | Information only. Shorten if the wording change above allows it.
- style-check WARN on the title prefix: the qubes-issues rule (D3.3) is about QubesOS/qubes-issues, where maintainers set `C:` labels. slchris/qubes-air has no such labels, and the author reports that all 12 of its issues use a topic prefix, with the outside security reports #2 to #5 using `Security:`. | Keep the prefix. Record the WARN explanation in the lane note as planned.

Decisions and whether the maintainers would agree:
- **Channel and order.** A public issue first, a PR later. The PR comes later because no Fable-written patch has passed the three-run test yet. This matches the earlier outside reports #2 to #6 here, and the repository has no private reporting channel. Maintainers would likely prefer a PR (ISSUES.md s.2; ben: "making a PR for every issue opened"). Since no tested patch exists, the issue is the right item now.
- **Opening paragraph.** It starts with the attacker and the effect, then what the attacker controls, the policy decision, the file's own trust statement, the precondition and scope, and what was shown with its limit. This follows the D4.1 grounds-first order and the QSB Impact form (SECURITY-WRITING.md s.2 and s.4).
- **One command and six output lines visible.** The full runs and test policies are in three folds, with the proof link and the sibling link before the folds. This meets D1.3, D2.6 and D3.7.
- **Cause.** One paragraph with permalinks to qrexec at the tag that was tested. Agreed.
- **Fix direction.** The issue states the fix direction in prose without a diff and ends with one direct question tied to the repository's own open decision. This meets T4/S5. The maintainers would agree, because the question uses their own security-controls document.
- **Disclosure.** The `Models used:` line and `Written with AI assistance.` come last. The S6 WARN on that line is the required disclosure format and is accepted.

Trade-offs:
- **Issue now or a PR later.** Maintainers would choose the PR, but no tested patch exists, so the issue goes out now. Queue the patch lane.
- **Paragraphs or `##` headings.** This repository's maintainer uses headings for his own work plans and plain paragraphs in PR texts. An outside report in paragraphs is the right side.
- **Visible length (649 words) or completeness.** The four limits (test policy, stub, install path, remote policy) change how severe a maintainer judges this to be, so they stay visible. Only the one repeated result sentence is optional to cut.
- **Topic prefix or the qubes-issues no-prefix rule.** This repository's own convention wins.

CHOICE: Keep the `Security:` topic prefix, because it follows this repository's own issue titles (#2 to #5). Keep issue-first with one direct question about the SSH transport, because no tested patch exists yet. The question also points to the decision the maintainer's own security-controls document leaves open.

VERDICT: ready after the non-blocking changes
