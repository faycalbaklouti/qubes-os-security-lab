# What maintainers did with our submissions, and why

Our descriptions are two to three times longer than the ones that get merged, and they kept getting longer after maintainers said they were hard to read. Most maintainer pushback on code was about design and scope, not correctness: the wrong layer, a fix shaped around one issue, a change nobody asked for. Both skills are built from the patterns below.

## 1. Data and scope

Inputs: `QUALITY-FEEDBACK-20261214.json` (271 PRs and 113 issues by `faycalbaklouti`, with human comments, reviews and inline comments). The full public bodies of all 286 audit-era items came from five anonymous GitHub search calls on 14 Dec 2026.

98 of the 271 PRs are older unrelated work (`algebraSystem/FrontPoseidon`, `algebraSystems/mortgageDevOps`, 2023-2025, 96 of them merged). They inflate the headline "110 merged". All numbers below cover only the 173 audit-era PRs (77 repositories) and 113 issues (33 repositories) opened between 29 Nov and 14 Dec 2026.

| | Merged | Closed unmerged | Open | Total |
|---|---|---|---|---|
| PRs, all audit-era | 14 | 14 | 145 | 173 |
| PRs on QubesOS/* | 8 | 11 | 119 | 138 |

Of the 113 issues, 95 are open and 18 closed. On QubesOS/qubes-issues (78) the labels are `P: default` 42, `P: minor` 28, `P: major` 5, `security` 8. Closures: 9 completed, 6 withdrawn by us (`R: self-closed`), 2 by design (`R: not applicable`). 36 PRs and 16 issues have human feedback.

"Visible words" below means words outside `<details>` folds and code blocks, which is what a reviewer reads before deciding whether to open anything.

## 2. What got merged, and what the merged ones look like

Every merged PR was merged within 0-3 days. None waited in a queue. The merged QubesOS PRs share four traits: a problem a maintainer could see at once, a small deterministic fix, a short description, and no folds.

| PR | Days | Visible words | Folds | Why it went in quickly |
|---|---|---|---|---|
| [qubes-core-qubesdb#86](https://github.com/QubesOS/qubes-core-qubesdb/pull/86) | 1 | 103 | 0 | Clear uninitialized-bytes bug. One review round: use an initializer at the declaration. |
| [qubes-fwupd#12](https://github.com/QubesOS/qubes-fwupd/pull/12) | 0 | 119 | 0 | Small change with an obvious effect ("Yes." from marmarek). |
| [qubes-core-admin#1009](https://github.com/QubesOS/qubes-core-admin/pull/1009) | 1 | 146 | 0 | Documented value `False` enabled the option. Ten-value test, cherry-pick note. |
| [qubes-linux-utils#155](https://github.com/QubesOS/qubes-linux-utils/pull/155) | 2 | 180 | 0 | Small change with a counted effect. The reviewer found a harmless off-by-one and merged anyway. |
| [qubes-linux-kernel#1426](https://github.com/QubesOS/qubes-linux-kernel/pull/1426) | 0 | 201 | 0 | Official XSA patches, "checked to match the official patches". |
| [qubes-core-admin#1008](https://github.com/QubesOS/qubes-core-admin/pull/1008) | 0 | 293 | 0 | CI was red on every PR. The fix unblocked the maintainers themselves. |
| [qubes-core-admin#1005](https://github.com/QubesOS/qubes-core-admin/pull/1005) | 3 | 393 | 3 | Built on ben's own commit. He asked to keep it as is, with ours on top. |
| [qubes-linux-kernel#1422](https://github.com/QubesOS/qubes-linux-kernel/pull/1422) | 1 | 507 | 0 | A reinstall breaks `/boot`, a problem users hit. |

Outside QubesOS, crisp analyses on community repos went in the same day: [Rudd-O/qubes-shared-folders#29](https://github.com/Rudd-O/qubes-shared-folders/pull/29) ("Your clanker did an excellent analysis. I'm going to merge this."), [Rudd-O/qubes-pass#16](https://github.com/Rudd-O/qubes-pass/pull/16), and [mirage/qubes-mirage-firewall#241](https://github.com/mirage/qubes-mirage-firewall/pull/241), which palainp called "a real issue" while pointing to a better randomness helper.

The visible text of merged QubesOS PRs has a median of 190 words and 0 folds. Our 119 open QubesOS PRs have a median of 394 visible words (p75 482, max 853) and a median of 2 folds, totalling 10 KB per body (max 61 KB).

**The same project, another AI-assisted contributor.** ben asked on qubes-devel that other AI-assisted work be "similar to yours" ([msg06014](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06014.html)), and marmarek wrote that "Most are nice, you clearly reviewed what LLM produced" ([msg06016](http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html)). Six of that contributor's merged PRs, picked from recent commits: [core-admin#982](https://github.com/QubesOS/qubes-core-admin/pull/982) (218 words), [desktop-linux-manager#360](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/360) (111), [core-admin-linux#249](https://github.com/QubesOS/qubes-core-admin-linux/pull/249) (72), [qubes-manager#482](https://github.com/QubesOS/qubes-manager/pull/482) (135), [core-qubesdb#84](https://github.com/QubesOS/qubes-core-qubesdb/pull/84) (283), [gui-agent-windows#13](https://github.com/QubesOS/qubes-gui-agent-windows/pull/13) (312). That is a median of 177 words and no folds. Each has the same shape: one paragraph on what the user sees and why, one on what changed, then "Tested on R4.3.2:" with the before and after in two or three lines. Disclosure is one line. The `qubes-description-quality` budgets come from this shape.

## 3. Our descriptions got longer after the criticism

| PRs created | n | Median visible words | Median body size |
|---|---|---|---|
| 29 Nov - 3 Dec | 3 | 481 | 7.8 KB |
| 4 - 8 Dec | 13 | 373 | 7.2 KB |
| 9 - 10 Dec | 44 | 394 | 7.6 KB |
| 11 - 12 Dec | 94 | 334 | 10.5 KB |
| 13 - 14 Dec | 19 | 494 | 15.2 KB |

The first "hard to follow" comment came on 3 Dec ([qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331)), and the PR ones on 10 Dec ([core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006), [qubes-manager#484](https://github.com/QubesOS/qubes-manager/pull/484)). After them, visible text never fell near 190 words, and the folded material doubled. The cause is in our own rules. The 12 Dec rules require "full verbatim traces of every run" in every PR body, and the existing skills call their length targets "guidance, not hard caps". A model that is told to include everything and never cut does exactly that. Marek's comment of 14 Dec ("unfiltered LLM output") describes the result.

## 4. Criticism and rejections, grouped (36 PRs and 16 issues with human feedback)

### 4.1 Prose that reads as raw model output (6 threads)

| Item | What the human said |
|---|---|
| [core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006) | ben: "Could you please write the PR description and commit messages instead of making AI do it? It is pretty hard to read those things as it is." |
| [qubes-manager#484](https://github.com/QubesOS/qubes-manager/pull/484) | marmarta: "please do write as a person, the AI-written stuff is hard to read" |
| [desktop-linux-manager#362](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362) | marmarta: "I can talk with a chatbot myself, I'm deeply uninterested with arguing with the machine." |
| [qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331) | ryrona2: tickets "pretty hard to follow", with "lots of 'withdrawn' notes"; HW42: "Please open separate issues for separate problems." |
| [qubes-issues#11350](https://github.com/QubesOS/qubes-issues/issues/11350) | Antiz96: "the AI prose and wording choice" made the point hard to catch. h01ger noticed a reply "one minute after" a long post. |
| [qubes-issues#11365](https://github.com/QubesOS/qubes-issues/issues/11365) | unman: "not the right target, and is poorly worded" (and "static IP" was the wrong term) |

All six describe the same failure: the reader can't find the point, or the text answers questions nobody asked. None of them complains about missing detail.

### 4.2 Not wanted, or not ours to patch (9 PRs closed or deferred, 4 issues)

[vmm-xen#230](https://github.com/QubesOS/qubes-vmm-xen/pull/230) (log cap: "not wanted", "please do not open minor pull request, as you are basically doing denial of service on our review"), [vmm-xen#229](https://github.com/QubesOS/qubes-vmm-xen/pull/229) (xenstore live update unsupported, and XSA patches come with point releases), [vmm-xen#227](https://github.com/QubesOS/qubes-vmm-xen/pull/227) ("we will apply the official patch when available"), [linux-kernel#1427](https://github.com/QubesOS/qubes-linux-kernel/pull/1427) (a DoS-only XSA goes through stable, "The other one I'll apply myself"), [vmm-xen-windows-pvdrivers#9](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/9) (maintainers are upstreaming the batch series), [desktop-linux-manager#364](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/364) ("not worth it"), [desktop-linux-manager#363](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363) (deferred, because it "does not appear to be something that hit any real user"), [core-qrexec#258](https://github.com/QubesOS/qubes-core-qrexec/pull/258) (no gain on real hardware, closed by us), and [palainp/qubes-mirage-dnshole#13](https://github.com/palainp/qubes-mirage-dnshole/pull/13) (an unwanted behaviour change).

Issues that turned out to be by design: [qubes-issues#11367](https://github.com/QubesOS/qubes-issues/issues/11367) (the prompt lists every target the policy allows), [#11323](https://github.com/QubesOS/qubes-issues/issues/11323) (the sys-gui formula grants full admin by design), [#11365](https://github.com/QubesOS/qubes-issues/issues/11365) (a clone copying a manually set IP is intended) and partly [#11406](https://github.com/QubesOS/qubes-issues/issues/11406) (unattended install is intentional). The premise of [#11364](https://github.com/QubesOS/qubes-issues/issues/11364) was questioned by two users.

### 4.3 A maintainer wanted a different design or layer (12 PRs)

| Item | Maintainer's point |
|---|---|
| [core-admin-linux#254](https://github.com/QubesOS/qubes-core-admin-linux/pull/254) | marmarek: for "this and other qubes-dom0-update issues", one exported keyring of enabled repos, used by receive-updates and removed afterwards |
| [core-admin-linux#255](https://github.com/QubesOS/qubes-core-admin-linux/pull/255) | marmarek: "for the signed UKI build the no-hostonly mode should also be fully functional" |
| [core-admin#999](https://github.com/QubesOS/qubes-core-admin/pull/999) | marmarek: "iterates 3 times over the rules, and duplicates some of the code in `self.save()`". One `_expire_rules()` instead, and "excessive micro-optimization" elsewhere |
| [gui-agent-windows#16](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16) | omeg: "The check should be in `HandleKeypress()`" |
| [gui-agent-windows#15](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15) | omeg: use `NUM_PAGES` from the protocol header, use the capture dimensions, fix `SetVideoMode()` too |
| [core-agent-windows#21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21) | omeg: an extension blocklist "seems like a wrong approach". Use an explicit editor |
| [core-agent-windows#20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20) | omeg: use the repo's `win_perror()` |
| [core-agent-linux#703](https://github.com/QubesOS/qubes-core-agent-linux/pull/703) | marmarek: bind 0.0.0.0, wider IDs, configurable limits. valpackett: "a >2k line custom program", unused tokio features, byte-vector structs |
| [mirage/qubes-mirage-firewall#241](https://github.com/mirage/qubes-mirage-firewall/pull/241) | palainp: an existing upstream approach (Randomconv) avoids biasing low ports |
| [core-qubesdb#86](https://github.com/QubesOS/qubes-core-qubesdb/pull/86) | marmarek: "I'd prefer initializer at the declaration" |
| [ben-grande/qusal#148](https://github.com/ben-grande/qusal/pull/148) | ben: send the proxy filter to Debian and Fedora. The endpoint check doesn't help if sys-wireguard is compromised |
| [qubes-anaconda-addon#30](https://github.com/QubesOS/qubes-anaconda-addon/pull/30) | ryrona2: "Unnecessary extra level of parentheses" |

This is palainp's "bird's-eye view" point ([forum](https://forum.qubes-os.org/t/ongoing-public-mass-llm-security-analysis-of-qubes-os/44428/101)) in numbers. The fix answered the issue but not the way the project solves that class of problem.

### 4.4 Broke something or wasn't tested the way users run it (5 PRs)

[desktop-linux-manager#362](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362) broke the out-of-disk-space notifications, and there was "literally" a one-line fix. [desktop-linux-manager#366](https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366) drew "please test them on an actual Qubes OS machine", with screenshots for GUI changes. [palainp/qubes-mirage-dnshole#13](https://github.com/palainp/qubes-mirage-dnshole/pull/13) removed an unresolved TODO and changed filtering for ports other than 53. [linux-utils#155](https://github.com/QubesOS/qubes-linux-utils/pull/155) had a harmless off-by-one. On [fwupd#11575](https://github.com/fwupd/fwupd/pull/11575) the reviewer asked "is this going to cause a real 404?".

### 4.5 Process requests (7 items)

Split tests that pass on `main` into their own first commit ([core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006)). Keep the maintainer's commit as is and put ours on top ([core-admin#1005](https://github.com/QubesOS/qubes-core-admin/pull/1005)). One issue per problem ([qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331)). Check the existing user-reported backup issues first ([qubes-issues#11402](https://github.com/QubesOS/qubes-issues/issues/11402)). Open the PR, not just a patch in the issue ([securedrop-workstation#2070](https://github.com/freedomofpress/securedrop-workstation/issues/2070)). Back a claim with a reference ([reynir/qubes-mirage-ssh-agent#19](https://github.com/reynir/qubes-mirage-ssh-agent/issues/19): "Could you provide a reference to documentation for this?"). Check the wider signature chain ([qubes-issues#11391](https://github.com/QubesOS/qubes-issues/issues/11391)).

### 4.6 What earned praise

Every positive reply was about a real problem shown simply: [qubes-issues#11400](https://github.com/QubesOS/qubes-issues/issues/11400) (marmarek: "I recently hit this"), [palainp/qubes-mirage-dnshole#12](https://github.com/palainp/qubes-mirage-dnshole/issues/12) ("I'm all in favor of fixing point 1!"), [Kicksecure/privleap#11](https://github.com/Kicksecure/privleap/issues/11) ("Thank you for the report!", with part of it already fixed on a branch), [qubes-linux-kernel#1426](https://github.com/QubesOS/qubes-linux-kernel/pull/1426), [Rudd-O/qubes-shared-folders#29](https://github.com/Rudd-O/qubes-shared-folders/pull/29). None was praised for its length or for its number of traces.

## 5. Titles and the label suffix

155 of 173 PR titles and 98 of 113 issue titles end with the `[kind:priority]` suffix. On qubes-issues the suffix and the template agree: `:low` went with `P: minor` 28 times, `:mid` with `P: default` 28 times, and `:high` landed on `P: default` 3 times and `P: major` 2 times. One side effect: mirage/qubes-mirage-firewall squash-merged #241 with the PR title as the commit subject, so the tag is now in that project's history (`80bdb88 my_nat: use Mirage_crypto_rng instead of unseeded Random [bug:low] (#241)`). Qubes maintainers asked for the suffix. Other projects didn't.

## 6. Before and after: four real descriptions

Each "before" is the text as it reads on GitHub today (later edits included). Each "after" keeps only facts already in that text.

### 6.1 [qubes-core-admin#1029](https://github.com/QubesOS/qubes-core-admin/pull/1029), PR, 14 Dec (853 visible words, 4 folds, 38 KB)

Before: five paragraphs of mechanism (stubdomain vifs, libxl, the `default_netvm` loop, the earlier issue suggestion), a four-column table with three scenarios, four bulleted "Trade-offs and limits", and two testing paragraphs. Those give kernel, Xen and stubdomain versions, KSM state, four build variants and a seven-item "Not tested" list. It opens:

> Changing the net qube of a running HVM that has no Xen PV network driver doesn't move its traffic. Windows without the Qubes Windows Tools network driver is the common case. The qube keeps going out through the old net qube, even after netvm is set to none, while `qvm-prefs`, `qvm-ls` and Qube Manager show the new value. That matters when the change is meant to cut the qube off or to send it through another net qube, such as sys-whonix or a VPN qube. Software in the qube keeps using the old route while the user is shown the new one. In the nested 4.3.2 run below, the guest's packets kept arriving in the old net qube after both kinds of change. With this change qubesd refuses such a change until the qube is shut down.

After (225 words, counted the same way as "before"):

> Changing the net qube of a running HVM that uses its emulated network card, such as Windows without the Qubes Windows Tools network driver, doesn't move its traffic. The qube keeps using the old net qube, even after netvm is set to none, while `qvm-prefs` and Qube Manager show the new value. With this change qubesd refuses the change until the qube is shut down, as suggested in QubesOS/qubes-issues#10459.
>
> Security grounds: a user who moves a running qube to sys-whonix, a VPN qube or no network to cut it off is shown a route its traffic doesn't take.
>
> The emulated card uses a vif of the stubdomain, and a netvm change only moves the guest's own PV vif. So the check refuses only while the stubdomain still has a vif, and HVMs with PV network drivers still switch while running. A `default_netvm` change checks every affected qube before detaching any.
>
> Tested on Qubes OS 4.3.2 with a Fedora HVM that has only its emulated card. On stock, `qvm-prefs test-hvm netvm ''` exits 0 and 18 packets still reach the old net qube in the next 20 s. With this change it exits 1 and netvm is unchanged. PV qubes and PV-driver HVMs still switch. Not tested with a Windows guest. Record: (proof link)
>
> Related to QubesOS/qubes-issues#6829
>
> Written with AI assistance.

Cut, and kept behind the proof link: build variants, version strings, KSM, the third table row, the MiniOS and paused-qube limits, and the compromised-stubdomain note. The one-sentence "Not tested" keeps the case a reviewer would assume was covered, a Windows guest.

### 6.2 [qubes-core-admin#1006](https://github.com/QubesOS/qubes-core-admin/pull/1006), PR (585 visible words, 2 tables, 4 folds), the one ben asked to have rewritten

Before: a summary line, a mechanism paragraph, a "Changes" section with two long bullets, a "Verification" section with a results table and an earlier run's numbers, and a "Trade-offs" section. The trade-offs give a second three-row latency table, a footnote, a trace link, and a note about a watch that was "left out to keep this PR to one change".

After (173 words):

> qmemman rebalances memory on every `memory/meminfo` update, even when there is plenty of free memory. A small change in one qube then re-targets every running qube, about four times a second in the QubesOS/qubes-issues#11121 log. This limits such surplus-only rebalances to one every 5 seconds. Urgent rebalances, and requests for more memory, are not delayed.
>
> The first commit adds tests for the current behaviour. The second adds the limit and its tests. Memory freed by a shutdown can now wait up to 5 s before it is handed out, and a raised `maxmem` reaches a running qube with its next meminfo update (up to about 2.5 s in the test).
>
> Tested on bare-metal Qubes OS 4.3.2 with 13 qubes, three of them allocating and freeing 85 MiB every second:
>
> | per 240 s | main | this PR |
> |---|---|---|
> | rebalances | 1902, 1803 | 85, 22 |
> | `memory/target` writes | 21119, 20243 | 581, 168 |
>
> All 46 tests in `qubes.tests.qmemman` pass. Record: (proof link)
>
> Related to QubesOS/qubes-issues#11121
>
> Written with AI assistance.

The code side of the same PR has one finding the text hid. Commit 2 also changes `is_balance_req_significant()`, waits for `XSWatcher` registration and keeps `qmemman-avail-mem` current. If those are needed for the limit, the description says so in one clause. If not, they are separate commits or PRs (`qubes-code-quality` C1.5).

### 6.3 [qubes-manager#484](https://github.com/QubesOS/qubes-manager/pull/484), PR (401 visible words, 2 screenshots, a 4-column table, 2 folds), the one marmarta called hard to read

Before: the two opening paragraphs name eight identifiers (`umask(0o007)`, `time.monotonic()`, `appviewer.lock`, `.xevent` and others), followed by a three-step table, two screenshots, a testing paragraph listing package builds, and a paragraph on what was not re-run.

After (130 words, the two screenshots kept):

> Log Viewer's "Copy to global clipboard" writes only the text and `.source`, so `.metadata` and `.image` from an earlier copy stay behind. With the image clipboard from `main` (gui-daemon and gui-agent, protocol 1.9), the next paste then delivers an image copied earlier in a qube instead of the log text. Released 4.3 packages copy only text, so stock 4.3 isn't affected.
>
> The button now clears `.image` and writes `.metadata` the way the other dom0 copy paths do (QubesOS/qubes-desktop-linux-manager#361), and refuses text over the 256,000-byte clipboard limit.
>
> Tested on Qubes OS 4.3.2 with gui-daemon and gui-agent from `main`. Before, pasting into another qube gave the earlier image. With this change it gives the log text:
>
> (before and after screenshots)
>
> Written with AI assistance.

### 6.4 [qubes-issues#11331](https://github.com/QubesOS/qubes-issues/issues/11331), issue (466 visible words), the one ryrona2 called hard to follow

Before: an "editing diary" note at the top ("Split on 12 Dec: ..."), a summary that leads with a function name and a line number, three trace blocks in Additional information (live log, UBSan output, passing harness), and two log links.

After (213 words without the title):

> **Title:** qrexec-daemon: an unmatched MSG_SERVICE_CONNECT logs the wrong ident [bug:low]
>
> ### Qubes OS release
> Qubes OS 4.3.2 (qubes-core-qrexec-dom0 4.3.15). The code is the same on `main`.
>
> ### Brief summary
> When qrexec-daemon receives a `MSG_SERVICE_CONNECT` for an ident that no call is waiting for, it logs the ident of an unrelated call instead of the one it received. With all 256 pending-call slots in use, building that line reads one element past the array. Only dom0 processes can reach this socket, so it is a correctness bug, not a security issue.
>
> ### Steps to reproduce
> 1. Leave a few calls from a qube (here `work`) waiting at an `ask` prompt.
> 2. In dom0, run `python3 connect.py work` with the 7-line script below, which sends a connect for an ident nobody waits for. (The script block is unchanged from the original.)
> 3. `grep 'not requested or already handled' /var/log/qubes/qrexec.work.log`
>
> ### Expected behavior
> `Connection with ident L3UNMATCHED not requested or already handled`
>
> ### Actual behavior
> `Connection with ident SOCKET196 not requested or already handled`
>
> ### Additional information
> The log line uses the loop's slot instead of the received ident (`daemon/qrexec-daemon.c:611`). The out-of-bounds read needs all 256 slots, which a default dom0 can't reach (about 30 pending prompts). It was shown only under UBSan. Fix and test: QubesOS/qubes-core-qrexec#256.

## 7. What the skills take from this

| Finding | Rule |
|---|---|
| Merged descriptions: median 190 words, no folds; ours 394 words plus 10 KB | `qubes-description-quality` D2 budgets and D6 hard filter |
| Six threads with "hard to read" and none with "too little detail" | D1 (write the fact list, then cut), D6 |
| The "include everything" rules made descriptions longer | Skill patches: budgets become hard limits; full traces go to the proof folder, with at most two short folds |
| 12 PRs where the maintainer wanted another design or layer | `qubes-code-quality` C1.2, C1.3, C6.3 |
| 9 unwanted or out-of-scope PRs, 4 by-design issues | C0.2-C0.6, D3.1, D4.3 |
| 5 PRs that broke or skipped what users run | C1.4, C4.4 |
| 7 process requests | C3.5, C4.3, C6.5, D3.8 |
| The suffix leaked into another project's history | C5.1 |
