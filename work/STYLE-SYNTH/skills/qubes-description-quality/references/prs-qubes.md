# Pull requests, commits and review replies: how Qubes OS writes them

This guide describes what the Qubes OS project itself writes and accepts. It is measured on 6473 pull requests from 146 QubesOS repositories (up to the 200 most recently updated per repository, collected on 14 Dec 2026), with 11035 of their commits, 8664 maintainer comments on other people's PRs and 4255 author replies. It is the reference for `qubes-description-quality` D2 and D5 (method and limits in section 9). Sizes and counts here say where the project's own texts sit. They are reference data for judging a draft in linguistic terms (SKILL.md D0), never a pass or fail line (the user, 14 Dec 2026).

The norm set is the 4630 merged PRs of maintainers and regular contributors that carry no AI disclosure. Maintainers (22 accounts) merged a PR in the data or have member access; regular contributors (127) have at least two merged PRs. Bots, our account, hippalectryon-0 and AI-assisted PRs are kept out of the norm and compared in section 7. Visible words are the words outside folds, code blocks and link targets, as the skill's D6 filter counts them.

## 1. What the data says

1. Most descriptions are a few sentences. Non-empty norm bodies have a median of 15 visible words, p75 34, p90 66, and 23% of bodies are empty. Headings appear in 1%, lists in 7%, folds in 0%.
2. The commit message carries the explanation. 41% of PR bodies repeat the first commit's body, 64% of PRs are one commit, and maintainers ask for the reason in the commit message, not only in the PR.
3. Test results are rarely written down: 4% of norm bodies mention testing, because CI and openQA run on every PR. When contributors mention it, it is one sentence, often saying what was not tested.
4. Issues are closed by a line: `Fixes QubesOS/qubes-issues#N` or `Fixes: <issue URL>`, last in the commit message, first or last in the PR body. A bare `QubesOS/qubes-issues#N` line refers to an issue without closing it.
5. Security relevance is one sentence that names who controls the input. Maintainers say just as plainly when something is not a security issue.
6. Review replies are a sentence or two in the thread they answer, saying what changed. Authors amend and force-push: merged PRs kept review fix-up commits in 6 of 4778 cases.
7. AI disclosure is one sentence. Marek asked for "just a sentence saying it was used, preferably with info what was done with AI and what manually" ([desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)).
8. Length doesn't decide whether a human contributor's PR is merged (78-80% of closed PRs in every length band), but long AI-written text is what maintainers called hard to read (section 7).

## 2. PR descriptions

### 2.1 Length and structure by group

| Group | PRs | Empty % | Visible words, non-empty med/p75/p90 | Headings % | Lists % | Folds % | Mentions testing % | Issue ref % | Days to merge, median |
|---|---|---|---|---|---|---|---|---|---|
| Norm set: maintainers and regular contributors, merged | 4630 | 23 | 15/34/66 | 1 | 7 | 0 | 4 | 40 | 5 |
| Maintainers, merged | 3600 | 26 | 13/29/54 | 0 | 5 | 0 | 3 | 41 | 5 |
| Regular contributors, merged | 1030 | 13 | 23/55/96 | 3 | 12 | 0 | 10 | 38 | 7 |
| Norm set PRs that reference a qubes-issues ticket | 1867 | 0 | 13/35/69 | 1 | 8 | 0 | 4 | 100 | 6 |
| Occasional contributors, merged | 148 | 3 | 30/62/111 | 6 | 12 | 1 | 10 | 31 | 8 |
| Occasional contributors, closed without merge | 109 | 11 | 25/69/122 | 9 | 11 | 1 | 14 | 19 | - |
| Other contributors' AI-assisted PRs, merged | 255 | 0 | 89/152/214 | 14 | 35 | 0 | 40 | 68 | 10 |
| of which hippalectryon-0 | 188 | 0 | 90/148/207 | 7 | 32 | 0 | 39 | 63 | 9 |
| of which other accounts that disclosed AI use | 52 | 0 | 89/151/296 | 42 | 44 | 0 | 33 | 75 | 11 |
| of which accounts flagged for undisclosed AI use | 15 | 0 | 69/170/181 | 7 | 33 | 0 | 80 | 100 | 16 |
| Ours, all | 137 | 0 | 491/544/594 | 54 | 45 | 80 | 97 | 53 | 1 |
| Ours, merged | 8 | 0 | 184/345/504 | 12 | 62 | 12 | 62 | 62 | 1 |

Other contributors' AI-assisted PRs are about 6 times the norm length at the median, and ours about 33 times. Our 8 merged PRs had a median of 184 words.

### 2.2 By repository

Repositories with at least 15 non-empty norm bodies; `tools/repo_style.json` has all 146 and `tools/style_check.py` prints the row of the repository it checks. "Top author %" is the share of the norm PRs written by one person. The reference size is the repository's author-balanced p75 and p90 plus 30 words for the lines only we add (the verification sentence, the model line and the disclosure), at least 60/100 and at most 150/200; repositories not listed use 70/100. A draft past the second number gets a second D0 pass, not a cut for its own sake.

| Repository | Norm merged | Top author % | Empty % | Visible words, non-empty med/p75/p90 | Lists % | Issue ref % | Body = commit % | Reference typical/long |
|---|---|---|---|---|---|---|---|---|
| qubes-builderv2 | 174 | 47 | 21 | 20/45/65 | 6 | 36 | 49 | 80/100 |
| qubes-builder | 164 | 52 | 46 | 13/30/50 | 3 | 20 | 24 | 60/100 |
| qubes-manager | 160 | 35 | 9 | 15/29/56 | 8 | 68 | 59 | 60/100 |
| qubes-core-qrexec | 155 | 33 | 11 | 23/50/90 | 10 | 47 | 54 | 80/120 |
| qubes-vmm-xen | 152 | 57 | 24 | 14/27/46 | 6 | 38 | 47 | 60/100 |
| qubesos.github.io | 147 | 27 | 39 | 10/28/61 | 9 | 19 | 31 | 60/100 |
| qubes-core-admin-linux | 145 | 32 | 6 | 19/37/61 | 6 | 55 | 57 | 70/100 |
| qubes-gui-agent-linux | 143 | 27 | 13 | 18/38/93 | 5 | 53 | 50 | 70/130 |
| qubes-builder-rpm | 141 | 58 | 30 | 11/33/60 | 2 | 29 | 40 | 70/100 |
| qubes-desktop-linux-manager | 138 | 30 | 8 | 16/32/52 | 9 | 64 | 51 | 70/100 |
| qubes-gui-daemon | 132 | 34 | 8 | 24/49/98 | 8 | 48 | 46 | 90/130 |
| qubes-core-agent-linux | 129 | 39 | 5 | 33/59/85 | 14 | 59 | 58 | 90/120 |
| qubes-posts | 120 | 72 | 39 | 4/9/26 | 2 | 32 | 22 | 60/100 |
| qubes-linux-utils | 118 | 21 | 18 | 21/43/88 | 3 | 35 | 43 | 80/130 |
| qubes-app-linux-split-gpg | 101 | 34 | 17 | 22/41/61 | 3 | 32 | 48 | 80/100 |
| qubes-core-admin-client | 95 | 57 | 11 | 23/45/88 | 7 | 62 | 58 | 80/130 |
| qubes-doc | 89 | 33 | 34 | 14/28/54 | 12 | 17 | 26 | 60/100 |
| qubes-secpack | 89 | 78 | 69 | 6/16/39 | 2 | 18 | 15 | 60/100 |
| qubes-mgmt-salt-dom0-virtual-machines | 84 | 57 | 17 | 12/28/47 | 5 | 67 | 62 | 60/100 |
| qubes-builder-debian | 82 | 29 | 29 | 6/21/37 | 6 | 51 | 33 | 60/100 |
| qubes-meta-packages | 76 | 49 | 30 | 6/22/44 | 3 | 39 | 39 | 60/100 |
| qubes-desktop-linux-common | 66 | 24 | 12 | 11/26/36 | 5 | 45 | 53 | 60/100 |
| qubes-vmm-xen-stubdom-linux | 65 | 35 | 22 | 17/38/54 | 5 | 45 | 46 | 80/110 |
| qubes-app-linux-pdf-converter | 58 | 36 | 12 | 49/88/107 | 34 | 38 | 28 | 120/140 |
| qubes-core-qubesdb | 58 | 28 | 26 | 11/24/51 | 7 | 33 | 38 | 60/100 |
| qubes-builder-archlinux | 56 | 21 | 20 | 20/33/49 | 7 | 23 | 34 | 70/100 |
| qubes-desktop-linux-menu | 55 | 65 | 13 | 17/36/50 | 24 | 53 | 53 | 70/130 |
| qubes-core-admin | 53 | 34 | 8 | 37/59/116 | 13 | 51 | 55 | 90/180 |
| qubes-ansible | 49 | 49 | 14 | 31/60/142 | 18 | 35 | 22 | 90/180 |
| qubes-app-linux-usb-proxy | 49 | 39 | 12 | 20/34/75 | 8 | 55 | 43 | 70/110 |
| openqa-tests-qubesos | 47 | 32 | 26 | 19/52/125 | 13 | 13 | 34 | 90/160 |
| qubes-mgmt-salt | 43 | 37 | 23 | 29/53/82 | 7 | 51 | 51 | 90/120 |
| qubes-core-libvirt | 42 | 33 | 31 | 9/25/41 | 10 | 36 | 36 | 60/100 |
| qubes-app-linux-input-proxy | 40 | 40 | 15 | 30/47/75 | 5 | 42 | 50 | 80/110 |
| qubes-artwork | 40 | 42 | 30 | 8/14/42 | 0 | 40 | 42 | 60/100 |
| qubes-app-linux-split-gpg2 | 38 | 45 | 18 | 23/30/45 | 8 | 34 | 39 | 60/100 |
| qubes-core-vchan-xen | 36 | 36 | 33 | 7/20/35 | 8 | 31 | 36 | 60/100 |
| qubes-mgmt-salt-dom0-qvm | 35 | 43 | 31 | 19/34/100 | 3 | 40 | 34 | 70/150 |
| qubes-anaconda | 34 | 44 | 15 | 22/47/98 | 6 | 71 | 56 | 80/200 |
| qubes-builderv2-github | 34 | 56 | 41 | 18/36/48 | 0 | 18 | 32 | 70/100 |
| qubes-desktop-linux-i3 | 34 | 41 | 18 | 16/27/44 | 21 | 26 | 35 | 60/100 |
| qubes-antievilmaid | 32 | 38 | 28 | 16/38/69 | 6 | 16 | 28 | 80/100 |
| qubes-mgmt-salt-dom0-update | 31 | 45 | 26 | 14/26/42 | 3 | 58 | 55 | 60/100 |
| qubes-qubes-release | 31 | 48 | 35 | 5/21/30 | 6 | 42 | 42 | 60/100 |
| qubes-core-admin-addon-whonix | 28 | 25 | 21 | 26/53/85 | 14 | 46 | 36 | 90/120 |
| qubes-desktop-linux-xfce4 | 27 | 37 | 15 | 11/27/67 | 0 | 67 | 48 | 60/110 |
| qubes-anaconda-addon | 25 | 48 | 8 | 17/34/51 | 24 | 72 | 52 | 70/100 |
| qubes-app-shutdown-idle | 25 | 40 | 24 | 9/12/20 | 0 | 40 | 52 | 60/100 |
| qubes-video-companion | 25 | 32 | 4 | 19/39/93 | 4 | 52 | 52 | 70/130 |
| qubes-desktop-linux-i3-settings-qubes | 24 | 38 | 12 | 9/20/64 | 17 | 46 | 46 | 60/100 |
| qubes-dist-upgrade | 24 | 62 | 12 | 14/24/49 | 0 | 46 | 29 | 60/100 |
| qubes-app-u2f | 19 | 53 | 21 | 4/11/18 | 0 | 37 | 32 | 60/100 |
| qubes-gui-common | 19 | 42 | 21 | 9/14/19 | 0 | 32 | 32 | 60/100 |
| qubes-desktop-linux-awesome | 18 | 44 | 17 | 9/58/89 | 11 | 33 | 17 | 100/130 |
| qubes-desktop-linux-kde | 17 | 35 | 12 | 4/10/17 | 0 | 53 | 29 | 60/100 |
| qubes-rpm-oxide | 16 | 75 | 0 | 35/101/112 | 19 | 25 | 50 | 130/140 |

### 2.3 What a body contains

A typical maintainer body is the commit message's reason, often verbatim, then an issue line, and for cross-repository work `Requires:` or `For:` lines with PR links ([core-admin#810](https://github.com/QubesOS/qubes-core-admin/pull/810)). Lists appear when a PR makes several separate changes ("Improve it in several ways: 1. ... 2. ... 3.", [core-admin#884](https://github.com/QubesOS/qubes-core-admin/pull/884)) or leaves open questions ([core-admin#840](https://github.com/QubesOS/qubes-core-admin/pull/840)). Headings are almost absent: 1% in the norm set against 14% in other contributors' AI-assisted PRs and 54% in ours.

How norm bodies show testing: none 96%, sentence 3%, says-untested 1%, inline-output 0%, linked 0%. A one-sentence note is the form when there is one: "Untested" ([core-admin#1028](https://github.com/QubesOS/qubes-core-admin/pull/1028)), "Untested but hopefully obviously correct" ([core-admin-linux#207](https://github.com/QubesOS/qubes-core-admin-linux/pull/207)), or what was tested instead ([gui-daemon#138](https://github.com/QubesOS/qubes-gui-daemon/pull/138)). openQA results arrive as a bot comment on the PR and maintainers discuss those.

### 2.4 How maintainers react to long descriptions

| Visible words | Human contributors: merged % of closed (n) | Days to merge, median | Other AI-assisted: merged % (n) | Ours: merged % (n) |
|---|---|---|---|---|
| 0 | 78 (175) | 3 | - | - |
| 1-50 | 79 (957) | 8 | 97 (75) | - |
| 51-100 | 80 (236) | 7 | 87 (79) | - |
| 101-200 | 79 (94) | 10 | 94 (90) | 100 (4) |
| >200 | 79 (33) | 15 | 100 (28) | 27 (15) |

For human contributors the merge rate is flat across lengths; longer bodies go with bigger changes and slower merges. None of the 44 maintainer comments about length on human PRs asks to shorten the PR description; they are about code, UI text, documentation and pylint's line length. Marta thanked one contributor "for the detailed and well-made PR and commit description" ([desktop-linux-manager#295](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/295), 250 words with screenshots) and asked a maintainer for "a full list of what this actually does" on a large, opinionated PR ([desktop-linux-manager#291](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/291)). The complaints are about AI text (section 7). Ours: 27% of our closed PRs over 200 words were merged (15 closed, 117 open), against 100% of the 4 closed ones between 101 and 200 words.

### 2.5 Issue references and screenshots

In norm bodies the issue line is first in 879 PRs and at the end in 935. Forms in PR bodies: `QubesOS/qubes-issues#N` alone on a line 584, `Fixes QubesOS/qubes-issues#N` 475, issue URL alone on a line 154, inside a sentence 129, `Fixes: <issue URL>` 126, `Fixes <issue URL>` 87. In commit messages: `QubesOS/qubes-issues#N` alone on a line 816, `Fixes QubesOS/qubes-issues#N` 572, `Fixes: <issue URL>` 133, `For: <issue URL>` 81, inside a sentence 55, issue URL alone on a line 54. The bare line is how Marek refers to an issue without closing it. Andrew corrects the form when it can't close the issue: "You must add `QubesOS/qubes-issues` in front of `#10911` because it's a different repo" ([core-admin#825](https://github.com/QubesOS/qubes-core-admin/pull/825)).

Screenshots are rare even in GUI repositories: 15 of 755 merged PRs carry an image, because openQA takes screenshots of every run. They are still required from us: Marta asked us to "test them on an actual Qubes OS machine" and to put a screenshot in GUI PRs ([desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366)), and Marek checked a real system when the CI screenshot looked right ([desktop-linux-manager#339](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/339)).

## 3. Commit messages

| Group | Commits | Subject chars med/p90 | `component:` prefix % | No body % | Body words, non-empty med/p75/p90 | Issue line % | Signed-off-by % |
|---|---|---|---|---|---|---|---|
| Maintainers (merged PRs) | 6546 | 37/57 | 32 | 43 | 15/31/54 | 23 | 2 |
| Regular contributors (merged PRs) | 1587 | 42/62 | 25 | 44 | 16/35/65 | 13 | 5 |
| Occasional contributors (merged PRs) | 233 | 39/64 | 21 | 48 | 18/34/71 | 5 | 6 |
| Other contributors' AI-disclosed PRs (merged) | 370 | 48/66 | 53 | 31 | 49/83/104 | 27 | 7 |
| Ours (all) | 152 | 54/62 | 81 | 0 | 104/144/211 | 62 | 0 |

Subjects say what the change does, in the imperative, without a final period (0% end with one). 32% of maintainer subjects start with a component prefix, the repository's own: `tests:`, `travis:`, `ci:`, `spec:`, `rpm:`, `debian:`, `.qubesbuilder:`, `q-dev:`. 43% of maintainer commits have no body; when there is one it is 1-4 lines of why, median 15 words. The issue line comes last. Signed-off-by appears in 2% (mostly kernel and Xen patches taken from upstream) and tool trailers almost never. Ben's model message for a first-time contributor ([core-admin#883](https://github.com/QubesOS/qubes-core-admin/pull/883)):

```
Accept lower case bool strings on utils.parse_bool

Method "qubes.property.bool" also accept these values.

Fixes: https://github.com/QubesOS/qubes-issues/issues/11045
```

He also asked for "a commit title that survives on itself" without the linked page ([qubesos.github.io#273](https://github.com/QubesOS/qubesos.github.io/pull/273)).

## 4. What maintainers ask for in reviews

8664 comments by maintainers on other people's PRs, 3061 of them on PRs by human contributors. 9% are bot commands or signed approvals. A comment has a median of 18 words (p90 65); review-thread comments 15. 3% contain a GitHub suggestion. The counts come from keyword rules on the comment text without quotes, code and links, and a comment can count in two rows. They are upper bounds: the fourth column says how many of ten random matches were real requests of that kind. Every example was read in full.

| Request | Comments (PRs) | On human contributors' PRs | Real requests in a sample of 10 | Examples |
|---|---|---|---|---|
| Fix CI and linters before asking for review | 328 (249) | 106 | 8 of 10 | ben-grande, [desktop-linux-manager#300](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/300): "Please wait for the CI to pass ... to request a review"; marmarek, [desktop-linux-manager#239](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/239): "I don't want to merge a PR that fails pylint" |
| Simplify, drop duplication, reuse what exists | 319 (254) | 117 | 5 of 10 | marmarek, [core-admin#871](https://github.com/QubesOS/qubes-core-admin/pull/871): "the code generally feels very verbose"; marmarta, [desktop-linux-menu#71](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/71): "Please reduce the random overengineering"; marmarek, [openqa-tests-qubesos#3](https://github.com/QubesOS/openqa-tests-qubesos/pull/3): "This is redundant to `setup_environ()`" |
| Explain why, in the code or the commit | 233 (172) | 78 | 9 of 10 | marmarta, [desktop-linux-manager#262](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/262): "why is this added?"; marmarek, [core-admin#876](https://github.com/QubesOS/qubes-core-admin/pull/876): "This could use a comment explaining what case it handles"; marmarta, [desktop-linux-menu#71](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/71): "explain why True/False so that future maintainer doesn't have to check docs every time" |
| Fix the commit message: the why, accuracy, the Fixes line | 134 (123) | 60 | 9 of 10 | marmarta, [desktop-linux-manager#329](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/329): "please add like a line explaining why this is needed to the commit message"; marmarek, [desktop-linux-manager#205](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/205): "title should be about what the change does, and Fixes tag should be at the end"; marmarek, [core-admin#910](https://github.com/QubesOS/qubes-core-admin/pull/910): "please fill in the commit message (not only PR description)" |
| Handle an edge case or failure path | 184 (145) | 70 | 5 of 10 | ben-grande, [core-admin#876](https://github.com/QubesOS/qubes-core-admin/pull/876): "What happens if a second shutdown is called on `domain-pre-shutdown`? Can you write a test"; marmarek, [core-admin#867](https://github.com/QubesOS/qubes-core-admin/pull/867): "I'm not sure what happens if cancel is done during the above" |
| Squash fix-ups, split unrelated changes | 146 (134) | 67 | 8 of 10 | marmarek, [linux-utils#152](https://github.com/QubesOS/qubes-linux-utils/pull/152): "please squash the commits together (avoid broken state in the git history)"; marmarek, [core-admin#810](https://github.com/QubesOS/qubes-core-admin/pull/810): "Can you split this change into separate commit? It's a bit of code churn"; ben-grande, [core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006): "one for the tests before your change" |
| Packaging, dependencies, versions | 81 (61) | 38 | 5 of 10 | marmarek, [linux-utils#75](https://github.com/QubesOS/qubes-linux-utils/pull/75): "please don't bump version in a PR" |
| Out of scope: another commit or another PR | 52 (50) | 21 | 4 of 10 | ben-grande, [core-admin#905](https://github.com/QubesOS/qubes-core-admin/pull/905): "unrelated change, if valid, should be a separate commit"; marmarek, [desktop-linux-manager#308](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/308): "but that's for another PR" |
| Add a real unit test | 36 (35) | 11 | 7 of 10 | marmarta, [desktop-linux-manager#262](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/262): "This function should be covered by tests."; marmarta, [desktop-linux-manager#330](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/330): "This test just repeats the logic of the function." |
| Test it on Qubes; screenshots for GUI changes | 97 (83) | 32 | 7 of 10 | marmarta, [desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366): "please test them on an actual Qubes OS machine. For GUI pull requests, put a screenshot"; ben-grande, [desktop-linux-manager#303](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/303): "Have you tested this PR locally?"; marmarek, [desktop-linux-manager#339](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/339): "screenshot from CI looks okay, but on real system it's still misaligned" |
| Write the text for us and disclose AI | 86 (73) | 33 | 7 of 10 | ben-grande, [core-admin#905](https://github.com/QubesOS/qubes-core-admin/pull/905): "reading descriptions feels like a burden, due to repetitiveness"; marmarta, [desktop-linux-manager#340](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/340): "the commit message / PR description is not written for us"; marmarek, [desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338): "just a sentence saying it was used, preferably with info what was done with AI and what manually" |

Two more that matter for us: Ben asked an author to answer in the review threads, because "The way you replied in a single post, outside of the review thread, makes it difficult to find" the answers ([desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)), and Marek asked to state a needed version bump in the PR text instead of changing the file ([linux-utils#75](https://github.com/QubesOS/qubes-linux-utils/pull/75)).

## 5. Replies and revisions by PR authors

| Group | Replies | Words med/p75/p90 | In review threads med/p75/p90 | Hours after the maintainer med/p75/p90 | Within 24 h % |
|---|---|---|---|---|---|
| Maintainers replying on their own PRs | 2059 | 17/32/62 | 14/28/50 | 6/33/172 | 72 |
| Regular contributors | 1493 | 24/52/90 | 19/37/64 | 7/36/170 | 71 |
| Occasional contributors | 330 | 26/60/139 | 13/28/52 | 16/76/184 | 58 |
| Other contributors' AI-disclosed PRs | 324 | 22/47/78 | 13/33/54 | 6/24/114 | 76 |
| Ours | 38 | 76/139/194 | 73/93/108 | 14/21/43 | 87 |

Hours are measured from the maintainer comment just before the reply; push times aren't in the data, but the reply usually announces the push. The replies that maintainers answered with an approval, a positive comment or a merge, or that closed the thread, have a median of 13 words (p75 28).

- They open with the answer: "Done", "Fixed", or one sentence of what changed and where. 11% name a commit hash or the push. Examples in section 8.
- They answer in the thread, one reply per comment, not in one combined post.
- They amend and force-push. Maintainers asked to squash in 146 comments, and merged PRs almost never keep "review fixes" commits.
- A disagreement is one reason with evidence, then the author follows the maintainer's call.
- Bumps after two or three silent weeks are one line ("@marmarek Ping, anything left I need to do on this?", [openqa-tests-qubesos#52](https://github.com/QubesOS/openqa-tests-qubesos/pull/52)).

Our replies run 76 words at the median, against 24 for regular contributors.

## 6. Security-relevant PRs

101 norm PRs mention a QSB, XSA, CVE, attacker, untrusted input or "not a security issue". Their bodies have a median of 27 visible words (p90 133). 50% state the security point in the PR body; the rest only in the commit message. 8% say outright that the bug is not a security issue. QSB fixes themselves are not explained in PRs; the bulletin in qubes-secpack carries the impact.

The patterns, each in one sentence:

- Who controls the input: "The remote filename is attacker-controlled, so it needs to be sanitized before displaying it." ([linux-utils#65](https://github.com/QubesOS/qubes-linux-utils/pull/65), commit message)
- What the attacker gains: "This made it possible for the malicious VM to hide the border in some cases" ([gui-daemon#189](https://github.com/QubesOS/qubes-gui-daemon/pull/189), commit message; the PR body only says "See commit messages" and links the issue)
- Why it is not a security issue: "It isn't a security issue, since 'domid' xenstore entry comes from a trusted dom0" ([core-vchan-xen#34](https://github.com/QubesOS/qubes-core-vchan-xen/pull/34)); "Since the source is dom0, this is not a security fix." ([desktop-linux-manager#361](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/361)); "it isn't considered security issue, only functional issue" ([core-agent-linux#667](https://github.com/QubesOS/qubes-core-agent-linux/pull/667)).
- How exploitable: "almost certainly not exploitable in practice" ([app-linux-split-gpg#69](https://github.com/QubesOS/qubes-app-linux-split-gpg/pull/69)); "no reasonable way I know of for an attacker to trigger this failure" ([core-qrexec#192](https://github.com/QubesOS/qubes-core-qrexec/pull/192)).
- The cost of a trade-off: "Note this does weaken in-VM isolation a bit" ([linux-utils#138](https://github.com/QubesOS/qubes-linux-utils/pull/138)).

## 7. AI-assisted PRs from other contributors

255 merged PRs from other contributors disclose AI use or come from accounts maintainers flagged for undisclosed use. Their non-empty bodies run 89/152/214 words against 15/34/66 for the norm; headings 14% against 1%, lists 35% against 7%, testing mentioned in 40% against 4%. Their commit bodies run 49/83/104 words against 15/31/54 for maintainers. They are merged when the change is right: hippalectryon-0 has 188 merged PRs at a median of 90 words, and Marek wrote "Most are nice, you clearly reviewed what LLM produced before submitting" ([qubes-devel msg06016](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)).

What maintainers said about AI-written text:

- Ben: AI "tends to generate very verbose descriptions, even on changes that are very simple" ([core-admin#905](https://github.com/QubesOS/qubes-core-admin/pull/905)).
- Ben, on our PR: "Could you please write the PR description and commit messages instead of making AI do it?" ([core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006)).
- Marta: "the commit message / PR description is not written for us" ([desktop-linux-manager#340](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/340)); "we need explanations, not long-winded glyphs signifying nothing" ([desktop-linux-manager#338](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338)).
- Marek, on our unsolicited review of someone else's PR: "it's really hard to read" ([core-vchan-xen#48](https://github.com/QubesOS/qubes-core-vchan-xen/pull/48)).

Short AI-assisted text is welcome: on a 68-word description Marta wrote "this is AI assisted, but perfectly concise and doesn't look like an XIX-century novelist wrote it" ([manager#470](https://github.com/QubesOS/qubes-manager/pull/470)).

Disclosure lines: other contributors put them last, in one sentence, and the merged ones say what the AI did and what the person did, for example "AI assistance was used to investigate the issue, develop the patch, and prepare this pull request" ([builderv2#254](https://github.com/QubesOS/qubes-builderv2/pull/254)). Marek's own form is two words, "Disclaimer: LLM-assisted" ([linux-utils#154](https://github.com/QubesOS/qubes-linux-utils/pull/154)).

## 8. Examples to imitate

Pull request descriptions:

1. [core-admin-client#439](https://github.com/QubesOS/qubes-core-admin-client/pull/439) (marmarek, merged in 2 days). Normal behaviour, the case that breaks it, why the fix is the right one, the fix, `Fixes` line. Why this design: "it doesn't make much sense to force everybody to add both to the policy".
2. [desktop-linux-menu#51](https://github.com/QubesOS/qubes-desktop-linux-menu/pull/51) (DemiMarie). The input, the parser's documented limit, and why there is no security problem: "The worst that can happen is the creation of ill-formed markup that that GLib rejects."
3. [desktop-linux-manager#295](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/295) (ffe4, first-time contributor). Problem, cause, fix, the alternative in one sentence, an honest test note, and a before/after screenshot pair with three lines each. Marta: "thank you for the detailed and well-made PR and commit description!"
4. [core-admin-linux#178](https://github.com/QubesOS/qubes-core-admin-linux/pull/178) (Ofenhed). The user's problem, the mechanism in a two-item list, what the PR changes, and the compatibility promise: "this will retain the exact previous behavior unless the user adds `omit_dracutmodules+=" qubes-pciback "`".
5. [gui-daemon#138](https://github.com/QubesOS/qubes-gui-daemon/pull/138) (DemiMarie, 61 words). Effect, likely reason, test scope in one sentence: "it is equivalent to always passing -b as a command-line argument, which I did test".

Review replies (each followed by an approval):

1. [core-qrexec#154](https://github.com/QubesOS/qubes-core-qrexec/pull/154) (DemiMarie), after a change request, the whole reply: "Updated comments to explain that the _pointer_ and _length_ will remain valid, but the _data_ will not."
2. [desktop-linux-i3-settings-qubes#4](https://github.com/QubesOS/qubes-desktop-linux-i3-settings-qubes/pull/4) (anadahz), after a design discussion: "Ok in 494cab1 I set `pactl` as the default volume control", with the opt-out kept as a comment.
3. [core-admin-client#410](https://github.com/QubesOS/qubes-core-admin-client/pull/410) (rustybird), answering a design point with evidence and then accepting it: "Nautilus adds `(2)`, and Thunar adds `(copy 1)`."

## 9. Method and limits

- Source: the 200 most recently updated PRs of each repository (fewer where a repository has fewer), with the body, the first five commits, reviews, review threads and comments, and each author's association. Merge state and dates are GitHub's.
- Roles come from the data: maintainers merged a PR or hold MEMBER, OWNER or COLLABORATOR association anywhere in the data; ben-grande is added because his organisation membership is private. Regular contributors have two or more merged PRs without AI disclosure. Deleted accounts ("ghost") are kept out of both.
- AI-assisted: an AI disclosure in the body or commits, an AI account, or an account a maintainer told that AI use looked undisclosed.
- Visible words: the D6 counter with HTML comments removed (templates hide text in comments).
- Review groups: keyword rules on the comment without quoted lines, code and URLs. Ten random comments per group were read and judged; the table shows how many were real requests of that kind, so the counts are upper bounds.
- Reply speed is the time between a maintainer comment and the author's next reply, a stand-in for revision speed, because push times aren't collected.
- 16 of the 162 repositories in the inventory have no PRs; every other one is included.
