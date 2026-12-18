# Writing issues for QubesOS/qubes-issues, from the project's own history

This guide shows how issues that Qubes maintainers act on are written, measured on the tracker itself. It is meant as `references/issues-qubes.md` of the `qubes-description-quality` skill. Exact replacement text for D3 and D4 is in `PROPOSED-CHANGES.md`.

Basis: the 2,000 most recently updated qubes-issues issues (collected 14 Dec 2026), the issue templates (qubes-issues `ff7ec65`, 14 Dec 2026) and the [issue tracking](https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html) page. The norms come from 1,391 issues by human reporters and 477 by the core team, as listed on [qubes-os.org/team](https://www.qubes-os.org/team/). Our own 78 issues and 54 visibly AI-drafted issues by others are counterexamples only. Bots are excluded. Unless stated otherwise, numbers are for bug reports created since the current Markdown template (20 Mar 2025). Definitions and raw counts are in `data/README.md`.

## 1. Rules (each backed by a section below)

1. File one problem that a maintainer can reproduce. Check the docs and the commit that introduced the behaviour first. 93 of 471 closed human issues since 2023 were closed as not planned, and 72 as duplicates (s. 5, 6).
2. Title: one plain sentence, under 70 characters before the `[kind:priority]` tag. The thing the user sees or runs is the subject, then what goes wrong, then when. Don't add a `component:` prefix: maintainers set the `C:` label (s. 3).
3. Qubes OS release: `R4.3`, plus the one package version the bug lives in. Maintainers ask for that version when it's missing (s. 4, 6).
4. Brief summary: at most 3 sentences and 50 words (aim for 35), saying what the user sees. No guessed causes (s. 4).
5. Steps: numbered, one action each. Start from something the reader can create (template, qube type) and give commands verbatim (s. 4).
6. Expected: one observable sentence. If it claims a design rule, link the doc or the release that behaved that way (s. 4, 7).
7. Actual: one or two sentences (30 words) plus up to 6 verbatim output lines in a code block (s. 4).
8. Additional information: optional, at most 60 words. It holds a workaround, related issues, a cause pointer, the PR link and the one folded trace when the issue claims a live result. Use only the six template headings (s. 4).
9. Security: state the cross-qube effect in plain words, with the attacker as the subject of the sentence. Name the precondition and what was shown. Don't predict a QSB. Denial of service, self-inflicted effects and privileged-by-design operations are not `sec` (s. 7).
10. After filing, answer what a maintainer asks, exactly and in a comment. Asks left unanswered stall the issue (s. 6).

## 2. What gets acted on

Human issues created 2023 to Nov 2026, grouped by outcome (`data/outcome-groups-human-2023-2026.csv`):

| Outcome | n | Visible words (median) | All 6 headings | Code block | Team reply within 72 h |
|---|---|---|---|---|---|
| Fixed within 30 days | 97 | 129 | 64% | 46% | 54% |
| Fixed later | 208 | 134 | 37% | 39% | 38% |
| Open, answered | 381 | 147 | 37% | 28% | 60% |
| Closed as not planned | 84 | 136 | 32% | 31% | 62% |
| Open, no team comment for 60+ days | 252 | 146 | 35% | 29% | 0% |

Within the current-template era (496 human bug reports, `data/outcome-by-feature-human-bugs.csv`), most surface features barely change the outcome:

| Feature | With | Without |
|---|---|---|
| A command or code block shown: fixed | 42% | 28% |
| A screenshot: still silent after 60 days | 36% | 19% |
| Over 300 visible words: team reply within 72 h | 53% | 43% |
| Over 300 visible words: fixed | 34% | 33% |
| All six headings: fixed | 33% | 37% |

So length doesn't buy fixes, and template compliance alone doesn't either: 83% of human bug reports already keep all six headings. What separates fixed issues is a reproduction a maintainer can run and the verbatim output it produces. Fast-fixed issues are also slightly shorter in every heading (s. 4). Overall, 44% of human issues get a team reply within 72 hours (median 12 hours when one comes), and 20% get no team comment for 60 days or more.

Our cohort is the outlier. We opened 78 of the 105 issues created between 29 Nov and 14 Dec 2026, with a median of 418 visible words against 144 for human reporters and 93 for the team. They are too young for fix rates, but the maintainers' replies already show what went wrong (s. 8). AI assistance as such isn't the problem. One contributor's AI-assisted series (Oct–Nov 2026) had a median of 167 visible words and plain symptom titles. 20 of its 25 issues were closed by merged PRs, with a median of 14 days.

## 3. Titles (`data/titles.json`)

| Cohort (since 2023) | n | Median length | `component:` prefix | when/after/if clause | Quoted error |
|---|---|---|---|---|---|
| Human reporters | 1,140 | 63 chars, 9 words | 10% | 40% | 21% |
| Core team | 358 | 60.5 chars, 8 words | 14% | 39% | 16% |
| AI-drafted, others | 54 | 80.5 chars | 28% | 37% | 31% |
| Ours | 78 | 89.5 chars, 12 words | 58% | 44% | 6% |

Half of the team's prefixed titles (32 of 65) are infrastructure reports such as `builderv2:` and `[Build ...] openQA test fails in ...`. The rest name a tool or feature the user sees (`Global Config:`, `Preloaded disposables:`). Among human bug reports, a symptom title and a topic title have the same fix rate (29%). Fix-phrased titles are almost absent (2 of 1,140), as the docs ask: a bug title "should state the bug", not the fix. Forms that work:

- Thing, symptom, condition: "Qube Manager crashes when it is running while updating qubes" ([#10568](https://github.com/QubesOS/qubes-issues/issues/10568)), "Firewall editor can not click ok if protocol is any and port field is non-empty" ([#11160](https://github.com/QubesOS/qubes-issues/issues/11160)).
- Command, then the wrong result: "`qvm-template install` does not catch error when VM fails to start" ([#10184](https://github.com/QubesOS/qubes-issues/issues/10184)).
- A short quoted error: "Several qubes fail to start: Unknown PCI header type '127' for device" ([#10885](https://github.com/QubesOS/qubes-issues/issues/10885)).
- Team style: "Canceling updates doesn't prevent starting next template updates" ([#10900](https://github.com/QubesOS/qubes-issues/issues/10900)), "qui-domains icons don't scale with DPI" ([#11265](https://github.com/QubesOS/qubes-issues/issues/11265)).

Forms that fail: a bare project name ([#10782](https://github.com/QubesOS/qubes-issues/issues/10782), where the reporter was asked for a summary instead), a help request ([#11030](https://github.com/QubesOS/qubes-issues/issues/11030)), and a list of defects (our [#11327](https://github.com/QubesOS/qubes-issues/issues/11327), 158 characters, self-closed). A function, variable or file name appears in 31% of our titles and 31% of AI-drafted ones, against 8% of human and 14% of team titles (the team's are mostly admin API names). Human reporters name the window, menu, command or qube the user deals with.

## 4. The template headings (`data/heading-fill.json`)

Bug reports since 20 Mar 2025 with at least four official headings. Values are median words, with the 75th percentile in brackets:

| Heading | Human (486) | Team (152) | Ours (77) | Human, fixed within 30 days | Human, silent 60+ days |
|---|---|---|---|---|---|
| Qubes OS release | 4; 74% just `4.3`/`R4.3`, 4% a package version | 4 | 13 | 4 | 4 |
| Brief summary | 36 (64) | 22 (39) | 76 (114) | 33 (50) | 40 (74) |
| Steps to reproduce | 24 (40) | 15 (21) | 38 (58) | 22 (35) | 24 (40) |
| Expected behavior | 9 (17) | 7 (11) | 19 (23) | 6 (14) | 10 (20) |
| Actual behavior | 11 (25), code in 17% | 7 (15), code in 32% | 27 (49) | 8 (21), code in 27% | 13 (26), code in 17% |
| Additional information | 33 (64), empty in 22% | 26 (39), empty in 51% | 130 (222), code in 78% | 32 (69) | 28 (52) |
| Whole visible text | 144 (225) | 93 (156) | 418 (490) | 133 | 146 |

Good issues fill the headings like this. The release line is short. The summary is one or two sentences about what the user sees. Expected is a short phrase (three words in [#11298](https://github.com/QubesOS/qubes-issues/issues/11298)). Actual is a sentence plus the verbatim error. The team leaves Additional information empty half the time. 9% of human reports have more than the six headings, most often an extra `Workaround`; 26% of ours do, with headings such as `pre-fix` or `patch & trace`.

What maintainers ask for when a heading is weak:

- Steps that start from a state the reader can't reach: "can you please document each single step, from creating the qube" ([#11042](https://github.com/QubesOS/qubes-issues/issues/11042)).
- Expected and Actual left as `_No response_`: "You have not provided some important details." ([#11015](https://github.com/QubesOS/qubes-issues/issues/11015)).
- A release line without the package: "What version of the qubes-core-dom0 package you have?" ([#11086](https://github.com/QubesOS/qubes-issues/issues/11086)).
- A guess mixed into the summary: "Can you please rephrase this?" ([#10803](https://github.com/QubesOS/qubes-issues/issues/10803)).
- Hardware reports: "Can you include `lspci -v` output?" ([#10847](https://github.com/QubesOS/qubes-issues/issues/10847)), or a retest with kernel-latest ([#11170](https://github.com/QubesOS/qubes-issues/issues/11170)).

The Minor bug template (`bug-report-minor.md`, added 12 Dec 2026) has the same six headings and sets `P: minor`. Since 14 Dec both bug templates also add `needs diagnosis`. There is no human history for the minor template yet. Maintainers set `P: minor` on 20 of the 21 `[bug:low]` issues we filed before that template existed, and on none of our other issues, so they do label from the title tag.

## 5. Labels and priority (`data/priority-labels.json`)

New bug reports get `P: default`, and 92% of human and 91% of team issues keep it. The docs admit it: "`default` ends up staying on many issues" ([version scheme](https://doc.qubes-os.org/en/latest/developer/releases/version-scheme.html#bug-priorities)). Of human issues since 2023, 5% are `P: major`, 1% critical, 0.4% blocker and 2% `P: minor`. Apart from the template defaults, every label is set by maintainers. Of human issues since March 2025, 92% have a `C:` component and 64% an `affects-4.x` label. The triage state shows as `needs diagnosis` (30%), then `diagnosed` (28%), then `pr submitted` (24%). Closures as not planned get an `R:` label and an automated explanation. Since 2023, human issues got `R: duplicate` 80 times, `not applicable` 39, `self-closed` 37, `declined` 19, `upstream issue` 15 and `cannot reproduce` 2.

`P: major` or higher comes with these labels: `regression` 36%, `security` 20%, `privacy` 17%, `hardware support` and `C: updates` 14% each, `C: installer` 11%. The baseline is 6%. Maintainers say why they move priority:

- Up: users keep bringing it up ([#10611](https://github.com/QubesOS/qubes-issues/issues/10611)), Qubes-certified hardware is affected ([#10885](https://github.com/QubesOS/qubes-issues/issues/10885)), "domU should not be able to starve dom0 out of memory" ([#10473](https://github.com/QubesOS/qubes-issues/issues/10473)), non-technical users can't recover ([#7721](https://github.com/QubesOS/qubes-issues/issues/7721)), or it's a possible release blocker ([#8459](https://github.com/QubesOS/qubes-issues/issues/8459)).
- Down: others can't reproduce it ([#10318](https://github.com/QubesOS/qubes-issues/issues/10318)), nobody else still sees it ([#9603](https://github.com/QubesOS/qubes-issues/issues/9603)), the bug isn't in Qubes code ([#8415](https://github.com/QubesOS/qubes-issues/issues/8415)), the warnings are harmless ([#10353](https://github.com/QubesOS/qubes-issues/issues/10353)), or the security-critical part is already done ([#10512](https://github.com/QubesOS/qubes-issues/issues/10512)).

So a `[bug:high]` (P: major) tag needs one of those signals: a regression, many users, no recovery, certified hardware, data loss, or a qube harming dom0. Most bugs are `[bug:mid]`.

## 6. Maintainers' triage replies (`data/triage-asks.json`)

574 of 872 human issues since 2023 (bug reports and untyped) got a team reply. The first reply has a median of 32 words (IQR 18–63) and comes mostly from marmarek (234), ben-grande (217), andrewdavidwong (71), unman (29) and marmarta (18). 80% of first replies ask the reporter for nothing: they diagnose, link a duplicate or PR, or close. When they do ask, it's for logs (51), reproduction details (42), the qube or its settings (31), hardware data (19), package versions (10), or a test of a fix (6). Typical asks: "Which template? What is the version of qubes-core-agent package?" ([#10711](https://github.com/QubesOS/qubes-issues/issues/10711)), "Can you test on Xfce? So we can narrow things down." ([#10924](https://github.com/QubesOS/qubes-issues/issues/10924)), "Please retest on R4.3." ([#8993](https://github.com/QubesOS/qubes-issues/issues/8993)).

A not-a-bug answer comes in one short sentence plus the reason, often with a link to the commit or the doc: "This is by design" ([#9227](https://github.com/QubesOS/qubes-issues/issues/9227)), "it is expected behavior" ([#8508](https://github.com/QubesOS/qubes-issues/issues/8508)), "That's not a supported hardware" ([#10337](https://github.com/QubesOS/qubes-issues/issues/10337)), "Not a Qubes issue" ([#8275](https://github.com/QubesOS/qubes-issues/issues/8275)), "This issue is about user support" ([#9489](https://github.com/QubesOS/qubes-issues/issues/9489)), "There is no issue here" ([#10834](https://github.com/QubesOS/qubes-issues/issues/10834)). An issue whose Expected asserts a rule nobody documented gets the same treatment (our [#11414](https://github.com/QubesOS/qubes-issues/issues/11414), s. 8).

## 7. Security-related issues

61 issues carry `security`: 36 by human reporters, 17 by the team and 8 by us. 20 of them are `P: major`, 1 critical and 1 blocker. Security reports written by people (reporters and team) put the effect in one plain sentence, usually without the word "attacker":

- "it is possible to qvm-copy to a prohibited qube" ([#8227](https://github.com/QubesOS/qubes-issues/issues/8227), P: critical).
- The screensaver "reveals the contents of the screen behind the XScreenSaver dialog" ([#8225](https://github.com/QubesOS/qubes-issues/issues/8225), P: major).
- "my password will end up in whatever previously active domU window I had open" ([#10720](https://github.com/QubesOS/qubes-issues/issues/10720), P: blocker, later QSB-111).

Maintainers place the impact in a sentence or two: "community templates are not covered by security support, so there will be no QSB for this one" ([#11350](https://github.com/QubesOS/qubes-issues/issues/11350)). Breaking dom0 UI is "a bug (but out of scope for QSB)" ([#10906](https://github.com/QubesOS/qubes-issues/issues/10906)). Another report is "about privacy, not really security" ([#9332](https://github.com/QubesOS/qubes-issues/issues/9332)), and another "more like just a bug (at worst, a potential DoS)" ([#6152](https://github.com/QubesOS/qubes-issues/issues/6152)). When the grounds are missing, they ask "what security issue is" ([#9044](https://github.com/QubesOS/qubes-issues/issues/9044)).

They pushed back when the attacker needed a privilege the design already grants. Examples: a qube's own root breaking its own vchan ([#10833](https://github.com/QubesOS/qubes-issues/issues/10833), closed within 3 hours), "Assigning devices is inherently privileged operation" ([#11323](https://github.com/QubesOS/qubes-issues/issues/11323)), an `ask` prompt that lists every target the policy allows ([#11367](https://github.com/QubesOS/qubes-issues/issues/11367)), and boot entries "very much intentional for unattended installation from trusted installation image" ([#11406](https://github.com/QubesOS/qubes-issues/issues/11406)). Denial of service is reported with a `DoS:` title prefix (6 issues). 3 of the 5 human ones carry `security`, and [#10473](https://github.com/QubesOS/qubes-issues/issues/10473) was raised to P: major, but none of the six mentions a QSB.

## 8. Examples

Five human-written issues that worked:

| Issue | Why it worked | Result | Quote |
|---|---|---|---|
| [#11298](https://github.com/QubesOS/qubes-issues/issues/11298) | 81 words, 6 click-level steps, a three-word Expected, verbatim traceback | Team reply in 2.4 h, fixed in 14 days | "When a disposable qube is killed the traceback for an uncaught QubesVMNotFoundError is displayed." |
| [#11113](https://github.com/QubesOS/qubes-issues/issues/11113) | 6 GUI steps naming each menu, one-sentence Expected and Actual, says who is hurt | Reply in 0.4 h, fixed in 2.6 days | "Applying the salt state to create a sys-usb also turns on preloaded qubes." |
| [#11107](https://github.com/QubesOS/qubes-issues/issues/11107) | Summary names the cause, 3 steps, local diff in Additional information | Fixed in 4.7 days without a single comment | "If you set it to `disabled` (the correct spelling with d), the flag will be ignored." |
| [#10819](https://github.com/QubesOS/qubes-issues/issues/10819) | Trigger (kernel update), steps from template to `qvm-start`, decisive dmesg line, workaround | Reply in 0.3 h pointing to a PR, fixed in 7.4 days | "The VM gets stuck during boot, on starting `qubes-early-vm-config.service`, and eventually times out." |
| [#11250](https://github.com/QubesOS/qubes-issues/issues/11250) | Security effect in one sentence, 4 steps, the unverified step marked as untested | `security` label, fixed in 31 days | "Block devices which have been attached to dom0 and are released afterwards can be attached to a domU." |

Five that went badly:

| Issue | What went wrong | Result | Quote |
|---|---|---|---|
| [#10833](https://github.com/QubesOS/qubes-issues/issues/10833) | Claim from code reading; the attacker is the qube's own root, and the design already covers it | Not applicable within 3 hours | "is not an issue at all." |
| [#11046](https://github.com/QubesOS/qubes-issues/issues/11046) | The commit that added the behaviour explains why | Not applicable next day | "It may not be intuitive, but it's very much intentional, if you check commit that added it" |
| [#11112](https://github.com/QubesOS/qubes-issues/issues/11112) | No reliable reproduction; a maintainer had to ask how the device even appears | Open 3 months | "I'm not sure exactly what circumstances lead to this error" |
| [#11030](https://github.com/QubesOS/qubes-issues/issues/11030) | A 689-word request for installation help | Not applicable within 5 hours | "this issue tracker (qubes-issues) is not intended to serve as a help desk or tech support center" |
| [#10782](https://github.com/QubesOS/qubes-issues/issues/10782) | Title is a name, not a summary; the request belongs to Whonix | Upstream issue, same day | "Please make the title a summary of this issue." |

Our own counterexamples, with the maintainer's words:

- [#11365](https://github.com/QubesOS/qubes-issues/issues/11365): wrong target and the wrong term for a manually set IP: "I think this is not the right target, and is poorly worded."
- [#11414](https://github.com/QubesOS/qubes-issues/issues/11414): Expected asserted a design rule: "I'd say currently it works as intended."
- [#11331](https://github.com/QubesOS/qubes-issues/issues/11331): two problems in one issue: "Please open separate issues for separate problems."
- [#11320](https://github.com/QubesOS/qubes-issues/issues/11320): right symptom, wrong cause: "is correct, but the reasoning is wrong."
- [#11402](https://github.com/QubesOS/qubes-issues/issues/11402): a code-analysis report while users' own reports wait: "There are many backup issues opened by other users. Could you also please check that?"
- [#11327](https://github.com/QubesOS/qubes-issues/issues/11327): seven defects in one 158-character title; self-closed.

## 9. Limits of this data

The sample is the 2,000 most recently updated issues, so long-dormant issues are under-represented. Comments are capped at 20 per issue, and label timing isn't available, so "acted on" here means a first team reply and closure as completed (issues close when the fix is merged). All effects are associations, not causes. The core team is the 12 current and 3 former members on the team page. Community contributors such as DemiMarie and alimirjamali count as human reporters. The AI-drafted cohort is issues whose text says an AI drafted it, plus two authors whose other issues share that disclosure or style, plus one AI-agent bounty pitch.
