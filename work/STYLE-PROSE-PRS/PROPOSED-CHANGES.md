# Proposed changes to `qubes-description-quality` (D2, D5, D6)

The data in `PRS.md` (6473 PRs, 146 repositories) contradicts three things in the installed skill. First, its baseline: "merged QubesOS PRs have a median of 190 visible words" is the median of our own eight merged PRs (103 to 507 words, `FEEDBACK-ANALYSIS.md` section 2), not the project's. The project's norm is a median of 15 words for non-empty bodies (p75 34, p90 66). Second, its budgets don't fit the project: the target of 150 words is above the p90 of every human group (at most 111), and the limit of 250 is above the p90 of other contributors' AI-assisted PRs (214). Third, it is silent on the commit message, which is where Qubes developers put the explanation. The text below replaces sections D2, D5 and D6 and the second paragraph of section 0. Each rule is followed by its evidence. The user's decisions of 14 Dec stay as they are: full traces folded in PR bodies (one fold per run, outside the budget), the `[kind:priority]` title suffix, and no co-author trailer.

Two items need the user's decision before they go in (section E).

## A. Section 0, second paragraph (replace)

~~~markdown
Project numbers [PRS]: merged PRs by Qubes maintainers and regular contributors have a median of 15 visible words when the body isn't empty (p75 34, p90 66); 23% have no body, 0% use folds, 1% use headings, and 41% just repeat the commit message. Other contributors' merged AI-assisted PRs run 89/152/214 words. Ours run 491/544/594, with folds in 80% and headings in 54%. Maintainers called our text hard to read, and AI descriptions in general "very verbose"; nobody asked for more detail.
~~~

Evidence: `PRS.md` 2.1 and 7; [core-admin#905](https://github.com/QubesOS/qubes-core-admin/pull/905), [core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006).

## B. D2, pull request descriptions (replace the whole section)

~~~markdown
## 2. Pull request descriptions (D2)

- **D2.1 Shape.** Plain paragraphs, no headings. A short list only when the PR makes several separate changes or leaves open questions, never with bold labels. [PRS]
  1. What breaks: the user-visible problem, who hits it, when. Sentence 1 names no file, function or variable, unless it is the interface the user or caller sees (a command, an RPC service, a property).
  2. Security grounds (only for a `sec` item), right after paragraph 1, in at most two sentences (D4.1).
  3. Cause and fix: the cause in one sentence, what the change does in behaviour terms, and why this design when a maintainer would ask. With a single commit this is the commit body.
  4. Verification: one sentence saying where it ran, the before and after result, and the one case not tested, if any; then the proof link.
  5. Closing lines: `Fixes QubesOS/qubes-issues#N` when the PR closes the issue, a bare `QubesOS/qubes-issues#N` line when it only relates to it, then the disclosure line, last, on projects that require it.
- **D2.2 Budgets (hard limits).** A repository's budget is its own accepted length (the author-balanced p75 and p90 of non-empty merged bodies by maintainers and regular contributors) plus 30 words for the two lines only we add, the verification sentence and the disclosure, with a floor of 60/100 and a cap of 150/200. The table is in `references/prs-qubes.md`; elsewhere use target 70, limit 100. A `sec` item may add 50 words for its grounds. Parts: what breaks at most 2 sentences, cause and fix at most 3, verification 1 (2 when a limitation changes the merge decision). Folds and screenshots don't count.
- **D2.3 Facts a PR must carry,** each in at most one clause: the user-visible behaviour change beyond the fix, if there is one; the one case a reviewer would assume was tested but wasn't; the issue reference; the proof link. Name a stable release only when the fix should be backported and you checked that it applies.
- **D2.4 Over budget means the PR or the point is wrong.** Split the PR (`qubes-code-quality` C1.5) or find the point; never raise the budget. One exception: a large or opinionated change lists what it does, one line per change, which may be copied from the commit messages.
- **D2.5 Never in the visible text:** headings such as Summary, Changes or Testing. A recap of the commit message when the PR has one commit. Version strings beyond the release and the changed package. Host, lab, kernel or Xen versions and KSM state, unless the claim is about timing or memory. Numbers from other runs. Lists of untested items. "Merges cleanly with #a, #b, #c". Trade-off lists. How the bug was found. The PR's own history. A restated diff. More than 6 lines of tool output. Lab qube names and lane IDs, in folds too (name test qubes by role in private labs, `qubes-code-quality` C4.4; map shared-host names to role names in public excerpts and record the mapping in the proof README).
- **D2.6 Folds.** The full traces stay in the PR body (user decision, 14 Dec; AGENTS.md 6a): one collapsed `<details>` block each for the before run, the after run and the regression check, plus unit or CI output, with the exact commands and their complete output; links to the raw logs come in addition. Each `<summary>` says what that fold proves. No Qubes developer uses folds, so the visible text must stand alone: a reader who opens none still learns what broke, why this fix, and the result.
- **D2.7 GUI changes.** One full-screen before/after screenshot pair, visually checked, with one line under each saying what it shows. The project's own GUI PRs rarely carry images because openQA takes them, but maintainers require them from us. Video only for a sequence stills can't show (AGENTS.md media rules).
- **D2.8 Commit messages.** The commit message is where Qubes developers explain a change; the PR adds the verification sentence and the disclosure. Subject: what the change does, imperative, no final period, about 35-50 characters and at most 60, with a `component:` prefix only when the repository's log uses one, and readable without the linked issue. Body: the why in 1-4 lines (median 15 words, p90 54), wrapped at 72. Last line: `Fixes QubesOS/qubes-issues#N` or `Fixes: <issue URL>` to close the issue, a bare `QubesOS/qubes-issues#N` line to refer to it, never a bare `#N` for another repository. No tool trailers.
- **D2.9 Revisions.** The description always describes the branch as it is now: no "Changes in v2", no "EDIT:". Amend and force-push; no "address review" commits on the branch when you ask for another look. The reply says what changed (D5.2). Edit the description in place and run D6 again after every edit.
~~~

Evidence:

| Rule | What the data shows | Where |
|---|---|---|
| D2.1 no headings, lists only for separate parts | Headings in 1% of norm bodies (AI-assisted 14%, ours 54%); lists in 7%, for several changes or open items | `PRS.md` 2.1, 2.3; [core-admin#884](https://github.com/QubesOS/qubes-core-admin/pull/884) |
| D2.1 sentence 1 | 84% of norm first sentences name no code identifier; the rest name the interface (`admin.vm.Stats` in [core-admin#915](https://github.com/QubesOS/qubes-core-admin/pull/915)) | `PRS.md` 2.3; `data/pr_features.csv` |
| D2.1 verification in one sentence | 4% of norm bodies mention testing; the form is one sentence ("Untested", "which I did test") | `PRS.md` 2.3; [gui-daemon#138](https://github.com/QubesOS/qubes-gui-daemon/pull/138) |
| D2.2 budgets | Non-empty norm bodies 15/34/66; regular contributors 23/55/96; other AI-assisted 89/152/214; ours 491/544/594 | `PRS.md` 2.1, 2.2; table below |
| D2.2 budgets are reachable | A 68-word AI-assisted description was praised as "perfectly concise" | [manager#470](https://github.com/QubesOS/qubes-manager/pull/470) |
| D2.3 backport clause only when relevant | 4% of norm bodies mention a backport or release branch | `data/pr_features.csv` |
| D2.4 exception for large changes | Marta asked for "a full list of what this actually does" on a large PR | [desktop-linux-manager#291](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/291) |
| D2.6 visible text stands alone | Folds in 0% of norm bodies, 80% of ours | `PRS.md` 2.1 |
| D2.7 screenshots | 15 of 755 merged GUI-repository PRs have images; Marta requires them from us | [desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366), [desktop-linux-manager#362](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362) |
| D2.8 commit messages | Maintainer subjects 37 characters at the median (p90 57); bodies 15/31/54 words; 41% of PR bodies repeat the commit body; maintainers ask for the why in the commit | `PRS.md` 3, 4; [desktop-linux-manager#329](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/329), [desktop-linux-manager#205](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/205), [core-admin#910](https://github.com/QubesOS/qubes-core-admin/pull/910), [qubesos.github.io#273](https://github.com/QubesOS/qubesos.github.io/pull/273) |
| D2.1, D2.8 issue line form | In norm commits, `Fixes ...` lines 779, bare `QubesOS/qubes-issues#N` lines 816; andrewdavidwong corrects forms that can't close the issue | `PRS.md` 2.5; [core-admin#825](https://github.com/QubesOS/qubes-core-admin/pull/825), [desktop-linux-manager#200](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/200) |
| D2.9 amend and force-push | Review fix-up commits survive in 6 of 4778 merged PRs; 146 maintainer comments ask to squash or split | `PRS.md` 4, 5; [linux-utils#152](https://github.com/QubesOS/qubes-linux-utils/pull/152) |

### Per-repository budgets for the visible text

Visible words, outside folds, code blocks and link targets. Target is what to aim for; limit is the hard stop of D6 check 1. The basis column shows how many norm PRs set it and their raw p75/p90. Repositories not listed (90 with fewer than 15 non-empty norm bodies, and 16 with no PRs at all) use the overall value, 70/100. A `sec` item adds up to 50 words.

| Repository | Target | Limit | Basis: norm PRs (non-empty), balanced p75/p90 |
|---|---|---|---|
| openqa-tests-qubesos | 90 | 160 | 35 PRs, raw p75/p90 52/125 |
| qubes-anaconda | 80 | 200 | 29 PRs, raw p75/p90 47/98 |
| qubes-anaconda-addon | 70 | 100 | 23 PRs, raw p75/p90 34/51 |
| qubes-ansible | 90 | 180 | 42 PRs, raw p75/p90 60/142 |
| qubes-antievilmaid | 80 | 100 | 23 PRs, raw p75/p90 38/69 |
| qubes-app-linux-input-proxy | 80 | 110 | 34 PRs, raw p75/p90 47/75 |
| qubes-app-linux-pdf-converter | 120 | 140 | 51 PRs, raw p75/p90 88/107 |
| qubes-app-linux-split-gpg | 80 | 100 | 84 PRs, raw p75/p90 41/61 |
| qubes-app-linux-split-gpg2 | 60 | 100 | 31 PRs, raw p75/p90 30/45 |
| qubes-app-linux-usb-proxy | 70 | 110 | 43 PRs, raw p75/p90 34/75 |
| qubes-app-shutdown-idle | 60 | 100 | 19 PRs, raw p75/p90 12/20 |
| qubes-app-u2f | 60 | 100 | 15 PRs, raw p75/p90 11/18 |
| qubes-artwork | 60 | 100 | 28 PRs, raw p75/p90 14/42 |
| qubes-builder | 60 | 100 | 89 PRs, raw p75/p90 30/50 |
| qubes-builder-archlinux | 70 | 100 | 45 PRs, raw p75/p90 33/49 |
| qubes-builder-debian | 60 | 100 | 58 PRs, raw p75/p90 21/37 |
| qubes-builder-rpm | 70 | 100 | 99 PRs, raw p75/p90 33/60 |
| qubes-builderv2 | 80 | 100 | 137 PRs, raw p75/p90 45/65 |
| qubes-builderv2-github | 70 | 100 | 20 PRs, raw p75/p90 36/48 |
| qubes-core-admin | 90 | 180 | 49 PRs, raw p75/p90 59/116 |
| qubes-core-admin-addon-whonix | 90 | 120 | 22 PRs, raw p75/p90 53/85 |
| qubes-core-admin-client | 80 | 130 | 85 PRs, raw p75/p90 45/88 |
| qubes-core-admin-linux | 70 | 100 | 136 PRs, raw p75/p90 37/61 |
| qubes-core-agent-linux | 90 | 120 | 123 PRs, raw p75/p90 59/85 |
| qubes-core-libvirt | 60 | 100 | 29 PRs, raw p75/p90 25/41 |
| qubes-core-qrexec | 80 | 120 | 138 PRs, raw p75/p90 50/90 |
| qubes-core-qubesdb | 60 | 100 | 43 PRs, raw p75/p90 24/51 |
| qubes-core-vchan-xen | 60 | 100 | 24 PRs, raw p75/p90 20/35 |
| qubes-desktop-linux-awesome | 100 | 130 | 15 PRs, raw p75/p90 58/89 |
| qubes-desktop-linux-common | 60 | 100 | 58 PRs, raw p75/p90 26/36 |
| qubes-desktop-linux-i3 | 60 | 100 | 28 PRs, raw p75/p90 27/44 |
| qubes-desktop-linux-i3-settings-qubes | 60 | 100 | 21 PRs, raw p75/p90 20/64 |
| qubes-desktop-linux-kde | 60 | 100 | 15 PRs, raw p75/p90 10/17 |
| qubes-desktop-linux-manager | 70 | 100 | 127 PRs, raw p75/p90 32/52 |
| qubes-desktop-linux-menu | 70 | 130 | 48 PRs, raw p75/p90 36/50 |
| qubes-desktop-linux-xfce4 | 60 | 110 | 23 PRs, raw p75/p90 27/67 |
| qubes-dist-upgrade | 60 | 100 | 21 PRs, raw p75/p90 24/49 |
| qubes-doc | 60 | 100 | 59 PRs, raw p75/p90 28/54 |
| qubes-gui-agent-linux | 70 | 130 | 125 PRs, raw p75/p90 38/93 |
| qubes-gui-common | 60 | 100 | 15 PRs, raw p75/p90 14/19 |
| qubes-gui-daemon | 90 | 130 | 121 PRs, raw p75/p90 49/98 |
| qubes-linux-utils | 80 | 130 | 97 PRs, raw p75/p90 43/88 |
| qubes-manager | 60 | 100 | 146 PRs, raw p75/p90 29/56 |
| qubes-meta-packages | 60 | 100 | 53 PRs, raw p75/p90 22/44 |
| qubes-mgmt-salt | 90 | 120 | 33 PRs, raw p75/p90 53/82 |
| qubes-mgmt-salt-dom0-qvm | 70 | 150 | 24 PRs, raw p75/p90 34/100 |
| qubes-mgmt-salt-dom0-update | 60 | 100 | 23 PRs, raw p75/p90 26/42 |
| qubes-mgmt-salt-dom0-virtual-machines | 60 | 100 | 70 PRs, raw p75/p90 28/47 |
| qubes-posts | 60 | 100 | 73 PRs, raw p75/p90 9/26 |
| qubes-qubes-release | 60 | 100 | 20 PRs, raw p75/p90 21/30 |
| qubes-rpm-oxide | 130 | 140 | 16 PRs, raw p75/p90 101/112 |
| qubes-secpack | 60 | 100 | 28 PRs, raw p75/p90 16/39 |
| qubes-video-companion | 70 | 130 | 24 PRs, raw p75/p90 39/93 |
| qubes-vmm-xen | 60 | 100 | 116 PRs, raw p75/p90 27/46 |
| qubes-vmm-xen-stubdom-linux | 80 | 110 | 51 PRs, raw p75/p90 38/54 |
| qubesos.github.io | 60 | 100 | 90 PRs, raw p75/p90 28/61 |

## C. D5, replies, review answers, cover letters (replace the whole section)

~~~markdown
## 5. Replies, review answers, cover letters (D5)

- **D5.1 Replies.** Put the answer first, in the review thread it belongs to, one reply per comment, never one combined post. A thread reply is at most 30 words, a top-level reply at most 60. At most one reference (link or permalinked line), no recap of the thread, no thanks paragraph. End with `Written with AI assistance.` on projects that require disclosure (`qubes-maintainer-review` 0b.1). Wait at least an hour after a long human post ([#11350]) and 24 h after a code review (`qubes-code-quality` C6.2). For criticism of AI use, give the one reply AGENTS.md describes, once.
- **D5.2 Revision replies.** One sentence: what changed and where, with the commit hash when it helps ("Updated comments to explain that the pointer and length will remain valid, but the data will not."). "Done" is a full answer to a small request. When one push answers several comments, answer each in its own thread.
- **D5.3 Disagreeing.** One reason with the evidence for it, then follow the maintainer's decision.
- **D5.4 Answers to questions.** Give the reference first, then one sentence ("Could you provide a reference to documentation for this?" [R19] gets the link), then the required disclosure line.
- **D5.5 No unsolicited reviews and no bumps.** Don't post review comments on other people's PRs. Don't bump our own PRs: maintainers defer low-priority ones on purpose.
- **D5.6 Mailing-list cover letters.** At most 200 words above `---`: problem, impact, fix, how it was tested, and why there is no Signed-off-by (`qubes-code-quality` C7). The per-version change log goes below `---`.
~~~

Evidence:

| Rule | What the data shows | Where |
|---|---|---|
| D5.1 in the thread | Ben: "The way you replied in a single post, outside of the review thread, makes it difficult to find" | [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338) |
| D5.1 30 and 60 words | Regular contributors' thread replies 19/37/64 words, top-level 28/60/107; replies maintainers answered well: median 13; ours 76/139/194 | `PRS.md` 5 |
| D5.1 timing | Regular contributors reply a median 7 h after the maintainer (71% within a day); no complaint about slow replies in the data, so our 24 h rule costs nothing | `PRS.md` 5 |
| D5.2 one sentence, commit hash | The three model replies are 11 to 17 words; 11% of replies name a commit or push | [core-qrexec#154](https://github.com/QubesOS/qubes-core-qrexec/pull/154), [desktop-linux-i3-settings-qubes#4](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/4) |
| D5.3 one reason, then follow | "Nautilus adds (2), and Thunar adds (copy 1)." then approval | [core-admin-client#410](https://github.com/QubesOS/qubes-core-admin-client/pull/410) |
| D5.5 no unsolicited reviews | Our review on another contributor's PR: "it's really hard to read" (marmarek), withdrawn | [core-vchan-xen#48](https://github.com/QubesOS/qubes-core-vchan-xen/pull/48) |
| D5.5 no bumps | Marek defers low-priority PRs from a high-volume AI-assisted contributor on purpose | [msg06016](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html) |

## D. D6, the hard filter (replace the whole section)

~~~~markdown
## 6. The hard filter (D6): run it last, every time

Count visible words (outside `<details>` blocks, fenced code, HTML comments and URL destinations):

```
python3 - body.md <<'PY'
import re, sys
t = open(sys.argv[1]).read()
t = re.sub(r'<!--.*?-->', '', t, flags=re.S)
t = re.sub(r'<details\b[^>]*>.*?</details>', '', t, flags=re.S | re.I)
t = re.sub(r'```.*?```', '', t, flags=re.S)
t = re.sub(r'\]\([^)]+\)', ']', t)
t = re.sub(r'https?://\S+', 'URL', t)
print(len(re.findall(r"\b\w[\w'-]*\b", t)))
PY
```

Every applicable answer must be yes (mark PR-, commit- or issue-only rows n/a on replies). Fix and run the list again after any change. Never post with a known "no".

| # | Check |
|---|---|
| 1 | Visible words within the limit: the repository's PR budget (`references/prs-qubes.md`, 70/100 elsewhere, +50 for `sec` grounds), issue 300, thread reply 30, top-level reply 60, cover letter 200; each part within D2.2 or D3.4 |
| 2 | Sentence 1 (of the Brief summary for issues; n/a for replies) states the user-visible problem and names no file, function or variable except a user-facing interface (D2.1) |
| 3 | Each visible sentence has one reason (S, C, W, T, L, R); sentences without one are gone (D1.2) |
| 4 | No sentence restates the diff or the commit message a second time (D1.5, D2.5) |
| 5 | Verification is one sentence (two with a merge-relevant limitation) naming where it ran, the result and the one untested case (D2.1, D2.3) |
| 6 | One example: 6 output lines, or a 3-row table, or one screenshot pair (D1.3, D2.7) |
| 7 | PR body: no headings, a list only for several separate changes or open questions, no bold-label bullets (unless an external repo's template requires them); an issue uses only its template's headings (D2.1, D3.2) |
| 8 | Full traces folded, one fold per run (1 fold on an issue with a live claim), each summary saying what it proves, raw logs linked; the visible text stands without opening any fold (D2.6, D3.4) |
| 9 | No internal vocabulary anywhere, folds included: lab or host names, lab qube names and lane IDs, "nested lab" unless the result depends on it, KSM unless timing or memory, lanes, judges, model names, audit IDs, our tool names (D2.5) |
| 9a | Every number and claim in the visible text appears on the page it links |
| 10 | No filler hedges or puffery (should, might, appears, robust, comprehensive, ensure) without a reason (D1.5) |
| 11 | A `sec` item has the grounds in at most two sentences with every slot backed by evidence; a `bug` item makes no security claim (D4.1) |
| 12 | Title and closing lines: symptom title (`<= 70` characters before the suffix, Qubes terms, `[<kind>:<priority>]` suffix, the right qubes-issues template), `Fixes QubesOS/qubes-issues#N` or `Fixes: <URL>` only when it closes the issue and a bare `QubesOS/qubes-issues#N` line otherwise, a release named only for a needed backport, and the disclosure line last where required (D2.1, D2.3, D3.2, D3.3, D5) |
| 13 | Commit messages: subject at most 60 characters, imperative, no period, readable alone; body says why in 1-4 lines; issue line last; no tool trailers; no review fix-up commits left on the branch (D2.8, D2.9) |
| 14 | Replies: answer first, in the thread they answer, saying what changed; no review comments on other people's PRs (D5.1, D5.2, D5.5) |
| 15 | Repository tone check done against three recent merged PRs in the same repository (D1.6), and no maintainer-quoted text rewritten (D2.9, D3.8) |
| 16 | 30-second test: from the visible text alone a reader can say what breaks, why this fix (if a PR), and how it was verified (section 0) |
~~~~

Evidence: check 1 from D2.2 and D5.1; check 5 from D2.1; check 7 from the headings and lists rates; check 13 from `PRS.md` 3 and the review requests in `PRS.md` 4; check 14 from [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338) and [core-vchan-xen#48](https://github.com/QubesOS/qubes-core-vchan-xen/pull/48). The HTML-comment line was added to the counter because PR templates hide text in comments that doesn't render.

## E. Decisions for the user

1. **Disclosure wording.** Marek asked for "just a sentence saying it was used, preferably with info what was done with AI and what manually" ([desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)), and other contributors' merged disclosures say what the AI did. Our standing line is `Written with AI assistance.` (AGENTS.md rule 7). Proposal: keep that sentence as the start of the last line and add one honest clause on what the AI did, for example `Written with AI assistance: the analysis, patch, tests and this text were produced by an AI agent.` This changes a standing rule, so it needs the user's yes.
2. **The release clause.** The installed D2.1 asks every PR to say whether 4.3 is affected and the change cherry-picks. Only 4% of the project's PRs mention a release branch; maintainers decide backports. Proposal (in D2.3 above): name a release only when the fix should be backported. This also touches `qubes-maintainer-review` 0b.8.

## F. Smaller follow-ups outside D2, D5 and D6

- D4.1: keep the four slots of the security-grounds sentence but cap it at two sentences and 50 words; maintainers write it in one sentence (`PRS.md` 6).
- `references/examples.md`: models 1 and 2 are over the new budget for qubes-core-admin only if their verification paragraph stays at three sentences; cut it to one and drop the release clause unless a backport is wanted. Model 5 (revision reply) fits D5.2.
- `qubes-code-quality` C5.1 (commit messages) should carry the D2.8 numbers, so both skills say the same.
- Save `PRS.md` as `references/prs-qubes.md` with the budget table above.
