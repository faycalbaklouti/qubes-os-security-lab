---
name: qubes-code-quality
description: Use before writing, revising, reviewing or judging any patch, commit or pull request for Qubes OS (QubesOS/*) or a project in its ecosystem (Xen, Linux, Whonix/Kicksecure, Mirage, community Qubes tools). Starts with the repository's own guide (references/repos/<repo>.md, one per QubesOS repository, with its exact test and lint commands, the helpers to reuse and the test fixtures), then defines as checkable rules the change a Qubes maintainer would have written - whether to send it at all, the owner of the state, one place per idea (no duplicated logic), the repository's style, tests in its fixtures, commits, signing, the shape review on the exact tree, revisions, mailing-list patches - and a final check run with tools/style_check.py from qubes-description-quality. Use qubes-description-quality for the text and qubes-maintainer-review for posting mechanics.
---

# Qubes code quality: the change a maintainer would have written

## 0. Start here

- **C0.0 Read the repository's guide first.** Before writing any code in a repository, read `references/repos/<repo>.md` and its family guide (`references/families/<family>.md`); `references/repos.md` is the index. The guide's top table gives the exact test and lint commands, the helpers a change must reuse and the fixtures a test goes into. Write `guide read: <repo> <UTC time>` in the lane note. Where the guide and a general rule below differ on repository coding, test, lint, packaging or commit conventions, the guide wins: it was measured on that repository's own history. Standing user and workspace rules (disclosure, title suffix, folded traces, signing, no pseudonym `Signed-off-by`, operational stops) always apply. [SD]

Good code for Qubes OS is the change a maintainer would have written: it fixes the cause of a problem users hit (or a demonstrated security issue) in the code that owns that state, reuses what the repository already has, and changes nothing else. A test in the repository's own fixtures fails without it and passes with it, and the component works when built and installed the way it ships. Marek's words for the opposite: "AI-assisted is one thing, but unfiltered LLM output is another" [MM14]. Each rule ends with its source (section 10). AGENTS.md rules (proof, identity, posting, judges) still apply and are not repeated.

## 1. Should this change exist? (C0)

- **C0.1 Accountable author.** One sentence per hunk says why it is needed; a hunk without one is removed. If the lane can't explain a line, the patch doesn't go out. [QC] [LGC] [PY]
- **C0.2 User-reported problems first.** Non-security work goes to problems users reported (open, unassigned, no linked PR). A non-security bug found only by code analysis stays in the tracker; demonstrated security issues are exempt. Operational stops in AGENTS.md or the brief take precedence. [M06016]
- **C0.3 Reviewed PRs before new PRs.** An unanswered review on one of our PRs comes before any new submission. [B06014]
- **C0.4 Worth a maintainer's time.** Send only a real bug with clear user or security impact; no minor hardening, theoretical fixes, or gains users won't notice. A threat model that is "a very strong assumption, false in practice" gets declined ([builder #199]). Features and large changes go to qubes-devel or the forum first. [#230] [#363] [#364] [QC]
- **C0.5 Project AI-policy gate.** Read the target project's AI policy first. QEMU and LLVM require human-written text, Gentoo and NetBSD reject AI-generated content, and libvirt declines contributions "believed to include or derive from AI generated content" [LIBV]. For those, non-security work stays in the tracker; a verified security fix follows the AGENTS.md exception. [QEMU] [LLVM] [GEN] [NBSD]
- **C0.6 Not ours to patch.** No PRs that apply XSA or other upstream patches Qubes takes from point releases, add unsupported features, or carry a downstream workaround for something being upstreamed. Check the guide's status first: retired or frozen repositories (builder v1, R4.1-only packaging, packaging repositories without `.qubesbuilder` or with `.qubesbuilder` set to `{}`) get no PRs ("Legacy builder not relevant anymore", [builder #189]); active non-packaged repositories such as `qubes-builderv2`, `openqa-tests-qubesos` and `qubes-doc` have no `.qubesbuilder` by design. Issue-first projects (palainp's Mirage unikernels, anyone who asks) get the issue and a wait. [#227] [#229] [#9] [F101] [SD]

## 2. Understand before coding (C1)

- **C1.1 Reproduce on current upstream.** Fetch the default branch, record its SHA, and reproduce the observable on unmodified code. If it doesn't reproduce, stop and record why. [TOB]
- **C1.2 Name the owner first.** Before writing code, write a four-line note: (1) `Owner:` the function or object that holds the state the bug is about, in the trust domain where the input enters ("The check should be in `HandleKeypress()`", [#16]); (2) the existing helper, constant or fixture that already does part of the job (the guide's Reuse and Fixtures rows; `NUM_PAGES` [#15], `win_perror()` [#20]); (3) how sibling entry points handle the same state; (4) `Places this patch will change:` the list. If two of those places would compute, filter or schedule the same thing, the logic goes into the owner and the others call it. [DUP] [F101]
- **C1.3 Evidence for a maintainer's preference.** A review may cite a maintainer's past comment with its link. A preference with no link is the reviewer's own and goes through C3.8 like any finding; role-played reviews ("act as @name") produce no requirements. [DUP]
- **C1.4 The general fix that is still small.** When the same flaw sits at sibling call sites, fix it once where they meet ("For this and other qubes-dom0-update issues I would prefer another solution", [#254]). Never refactor beyond what the fix needs. [F101]
- **C1.5 Write the must-keep-working list first.** List what the touched code also serves: notifications [#362], every build mode [#255], other ports [#13], other callers, and the family's usual cases from the guide (Fedora, Debian, Arch and Whonix templates; minimal and standalone qubes; an old agent with a new daemon and the reverse during an update; what a qrexec policy line grants). Each item is checked before and after (C4.4). [TOB] [SD]
- **C1.6 One problem per PR, one logical change per commit.** If the description needs "also", it is two PRs. ("Never mix different changes into one commit!" [QSRC]) [LSP] [GSC]

## 3. Write it in the repository's style (C2)

- **C2.1 Copy the nearest idiom.** Naming, error handling, logging, string formatting and layout follow the closest code doing the same kind of thing in that file ("I don't see f-strings being used on this file.", [core-admin #790]). [QS]
- **C2.2 Run exactly what CI runs.** Use the guide's Test and Lint commands. Run a formatter only where CI runs it (black `-l80` in most Python repositories that extend `.lint`, `-l88` in qubes-desktop-linux-manager). qubes-manager, qubes-core-admin-client, qubes-core-agent-linux, the Salt and the app repositories run no formatter in CI: run nothing that rewrites files there, and match the file. No new warnings; build without warnings. [CI] [SD]
- **C2.3 Untrusted input.** Values from a less trusted domain carry the repository's marker until validated (`untrusted_` prefix, `untrusted` camelCase in the Windows C code). Validate once where the data enters, with the validators the guide names (`self.enforce()` in qubesd, `qubes_pure_*` in libqubes-pure, `sanitize_*` in qrexec), and keep the validated value in a new name. Prefer allow-lists to denylists [#21]. [QS] [SD]
- **C2.4 No tricks, no leftovers.** No commented-out code, no hardcoded number when a named constant exists, comments that say why, and no deleted TODO the change doesn't resolve [#13]. [QS]
- **C2.5 Errors in the repository's layer.** Raise `qubes.exc.*` on qubesd paths (qubesd answers a `QubesException` to the caller and logs anything else as unhandled), `qubesadmin.exc.*` in client tools, `salt.exceptions.*` in Salt modules, the host framework's exceptions in installer code. Catch specific exceptions. No `ctypes` in GUI tools [#484]. [QS] [SD]
- **C2.6 C as Qubes writes it.** Initializer at the declaration instead of `memset` [#86], `const` where possible, fixed-width types for wire data, the repository's error helpers [#20]. `static inline` helpers in headers are fine where the repository already has them. In Windows repositories keep each file's existing line endings (most `.c`, `.h` and `.ps1` files are LF; `.sln` and `.vcxproj` are CRLF) and its naming. [QS] [SD]
- **C2.7 Rust as Qubes writes it.** `cargo fmt` and `cargo clippy` as the guide lists; no new crates or features beyond what the fix needs (unused tokio features drew review in [#703]). [SD]
- **C2.8 Versions and changelogs are the maintainer's.** Never edit `version`, `rel`, `Epoch:`, `%changelog` or `debian/changelog` in a PR; the maintainer's `version X.Y.Z` commits own them (72 of 73 in the core-admin family since Dec 2024). [SD]

## 4. Size and shape (C3)

- **C3.1 Smallest correct diff.** Count changed non-test code lines (`git diff --numstat`, insertions plus deletions). Above 30 for a bug fix, write why no smaller change works, after looking for a 1-5 line fix ("this literally has a one-line fix", [#362]). [GLF]
- **C3.2 No new machinery.** No helper with one caller, new dependency, vendored program or file format unless a maintainer asked for it [#703]. [GLF]
- **C3.3 No behaviour change beyond the bug.** No capped logs [#230], changed filtering for other ports [#13], or new defaults, operators, limits or wording the issue didn't ask for.
- **C3.4 No micro-optimisation.** No "excessive micro-optimization" [#999] and no gain users won't notice [#364].
- **C3.5 Respect other people's commits.** Keep a maintainer's commit as is and add ours on top [#1005].
- **C3.6 No issue-shaped code.** Names, comments and tests describe behaviour, not our report; no audit IDs or attack narratives in comments. [F101]
- **C3.7 One place per idea (no duplicated logic).** Before adding a loop, filter, condition, `except` block or helper, search the file and the module for the same expression and for a helper that already does it; call it or extend it. Record `<expression>: N places on base, M on head` in the lane note; M greater than N needs one sentence of reason. Never two functions that compute the same value, an inline copy of an existing property, a callback that redoes what an existing method does, the same handler block in two files, or one resource released from several places when one owner can do it. Tests follow the same rule: shared setup goes into the existing fixture or one helper, never three copies. Counterexample, our [#999]: the reviewed head wrote the "drop expired rules" fragment twice in one function, the expiry test six times in three functions and looped over the rules six times where `main` loops once ("This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`"). The revision still had two "earliest expiry" functions, a timer callback redoing `save()`, one timer cancelled from five places, the same four-exception `except` in two files, and 453 test lines building the same scaffolding three times: 589 added lines to repair one gap in a feature its author wrote in 44. The fix it needed: one scheduling helper called from `load()`, `clone()` and `save()`. Checked by the shape review (C5.5 question 2) and by `style_check.py --kind shape` (`prod-copy`, `same-stmt`, `test-copy`, each a WARN that needs its sentence). [MM14] [DUP]
- **C3.8 Triage review findings, don't append them.** Each finding of a break review gets one outcome in the lane note: (a) fixed in the owner, no new branch; (b) fixed with a new branch, only when the failure was reproduced on the built package; (c) also on `main`: its own tracker item, never folded in; (d) rejected: reachable only with a mock or a hypothetical caller. Record `git diff --shortstat` before and after the round; growth needs a (b) entry. [DUP]

## 5. Tests and proof (C4)

- **C4.1 The repository's framework and layout.** Tests go where the guide's Fixtures row says and run with its Test command. Repositories without unit tests (most packaging, build and Windows repositories) are verified by building every target in `.qubesbuilder` and testing the installed package; cross-qube behaviour is tested in qubes-core-admin `qubes/tests/integ/` or the component's `qubes.tests.extra` entry point. [QAT] [SD]
- **C4.2 Three arms.** The new test fails on the base, passes with the fix, and fails again with the fix reverted; record all three with their commands. [TOB]
- **C4.3 Tests in the module's own fixtures, sized to the behaviour.** One test per user-visible behaviour the commit message names, in the existing test class with the existing fixtures (the guide's Fixtures row: `TestQubesDB` and `TC_10_Firewall` in qubes-core-admin, `expected_calls` in qubes-core-admin-client). No new test class or `setUp` when an existing one can host the test, no asserts on private names, no test that only reaches a guard or raises coverage. Once added tests exceed 60 code lines they stay within 3 test lines per added non-test line (`style_check.py` `test-ratio`: WARN from 61 to 120 test lines so small 1-5 line fixes with thorough unit tests can explain the ratio, FAIL above 120 test lines unless a maintainer asked for more tests). An existing test changes only when the behaviour it tests is the bug, and the description says so. [DUP]
- **C4.4 Test it the way it ships.** Build the package (builderv2, RPM, DEB, or the EWDK for Windows), install it on Qubes OS 4.3 or the target system, run the user-visible scenario before and after plus every item of C1.5. Keep in step what the guide lists for the repository: `rpm_spec/*.spec*` `%files`, `debian/`, `archlinux/PKGBUILD`, manpages (a new client option needs its manpage or the package build fails), SELinux policy, Debian `shlibs`, Salt `FORMULA`, `.qubesbuilder` and `.vcxproj` entries. Name the package repository used (`current`, `security-testing`, `current-testing`). Name throwaway qubes by role (`work`, `vault`, `test-hvm`) in private labs; on shared hosts keep unique per-lane names and map them to role names in public excerpts. [QB2] [QTR] [FA]
- **C4.5 Tests that can fail.** Each behaviour the commit message claims has a test that goes red when it breaks. In Python repositories with Codecov, test the changed module in-process. Don't assert strings that restate the code or mocks that echo their input; in the desktop tools, use the wrappers instead of Mock ("Do not use Mock.", [desktop-linux-manager #300]). [TOB]
- **C4.6 Regression run and openQA.** Run the touched module's suite and CI's lint on `main` and on the branch; a failure also on `main` isn't ours (say so, or fix it in its own PR [#1008]). Answer each openQA failure a maintainer links, showing unrelated ones also fail on `main`. [TOB] [SD]
- **C4.7 Tests in their own commits.** Tests never go into the fix commit (user, 15 Dec: "maybe always add tests in separate commit(s)"). Tests that already pass on the base may come first, then the fix commit, then the tests that need the fix. Each commit builds and passes on its own. [U15] [SD]

## 6. Commits, signing, identity (C5)

- **C5.1 Commit message in the repository's style.** Take subject length, prefix and case from the guide's Commits section (`style_check.py --kind commit-msg --repo QubesOS/<name>` checks them). Imperative, no final period, at most 60 characters unless the guide's p90 is higher. A `component:` prefix only where the repository's log uses one, with the case it uses after it (lowercase in most). The body says what was wrong and why this change, wrapped at 72. The issue line goes last: `Fixes QubesOS/qubes-issues#N` for a fix (the builder's notifier counts only `Fixes` or `Closes` plus a space), a bare `QubesOS/qubes-issues#N` or `For: <url>` for related work; a bare `#N` points at the wrong repository. The `[kind:priority]` tag goes on titles, never in a subject. [QS] [GCL] [U14] [SD]
- **C5.2 Clean history.** No fixup, "address review" or merge commits. Most QubesOS repositories merge every PR commit as written and keep the signatures, so a review fix is squashed into the commit it fixes and the branch force-pushed once ("BTW, I prefer amending commit with such fix + force-push", [gui-agent-linux #259]; "Please squash the commits.", [core-admin #790]); keep separate commits only for separate changes. [SD]
- **C5.3 Identity.** Author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`; check every commit's author before signing. No `Co-authored-by` trailer for a tool or model on any commit (the user, 14 Dec); the PR body's one-sentence AI disclosure covers AI use. [M06016] [U14]
- **C5.4 Signed, and the tree that was reviewed.** Every commit on QubesOS/* is OpenPGP-signed by the judge at submission time. The judge pushes only the tree whose `git rev-parse HEAD^{tree}` the shape review recorded (C5.5); any later edit needs a new shape review, and a diff a reviewer wrote is new code that goes back to the implementation lane. [QCS] [DUP]
- **C5.5 Shape review on the final tree.** The last review of a patch is a shape review by a model family other than the one that wrote the code; it may only remove, and answers: (1) the smallest change that fixes the symptom, and whether the diff does only that; (2) the owner of the state and every place in the diff that computes, filters or schedules the same thing, with file and line; (3) the existing helper, constant or fixture that already does part of it, and what was searched; (4) the hunks, branches and tests to delete; (5) changes beyond the bug. Verdict `ship` or `shrink`. A review that ended in an error, refusal, timeout or empty answer counts as not done. [DUP]

## 7. Review and revisions (C6)

- **C6.1 Read everything first.** Before changing a reviewed PR, read its current head, live body and edit history, every review, inline comment and issue comment. The maintainer's latest word wins (AGENTS.md 7a).
- **C6.2 Considered, not timed.** No fixed waiting period (user, 14 Dec: "no need for arbitrary delays like 24h for anything"): push a revision or reply once the maintainer-view review, the council and the re-proof are done. `style_check.py --kind shape --last-review` reports the gap as INFO only. [DUP] [F101]
- **C6.3 Do what was asked, and only that.** Write the comment in one sentence in the lane note, then two lists: asked for, not asked for. The revision holds only the first list; anything else is a question to the maintainer or its own PR. When a maintainer proposes another design ([#254], [#255], [#999], [#15], [#16], [#21]), implement theirs or withdraw. [DUP]
- **C6.4 A revision that answers "too much" must not grow.** When the comment is about duplication, complexity or size, record `git diff --shortstat` against the base before and after; a larger revision stops and is planned again. The answer to "duplicates code" on [#999] added 55 lines. [DUP]
- **C6.5 Clarify the code before explaining it,** and answer "Could you provide a reference?" [R19] with the link or permalinked line and one sentence. [GHC]

## 8. Mailing-list patches: Linux, Xen (C7)

- **C7.1 No agent Signed-off-by.** Linux and Xen say "AI agents MUST NOT add Signed-off-by tags"; our fixes go out as `[RFC PATCH]` without one, with a note below `---` asking a maintainer to take it over (AGENTS.md section 7). [LCA] [XSP]
- **C7.2 The subsystem's style, plain text.** Linux: `scripts/checkpatch.pl` clean, `W=1` build, the subsystem's subject prefix (`git log --oneline <file>`). Xen: `CODING_STYLE` and `docs/misra/rules.rst`, not checkpatch. `git format-patch`, plain text, a cover letter for a series. [LCS] [XCS] [XSP]
- **C7.3 The changelog.** Problem, user-visible impact and why this fix, imperative; `Fixes: <12-char SHA> ("subject")`; the tools used and how it was tested. [LSP] [LGC]
- **C7.4 Versions and recipients.** Each version self-contained, change log below `---`, threaded with `--in-reply-to`. Linux gets verified security fixes only, to `get_maintainer.pl` recipients; never re-post a series. Xen goes to xen-devel plus `get_maintainer.pl`. [LCA] [XSP]

## 9. Final check (C8)

Remote lanes check every row except the signature before queueing; the judge runs the full table on the final branch, in a fresh session, with evidence per row. Any "no" blocks the submission.

| # | Check | Evidence |
|---|---|---|
| 1 | The repository's guide was read before the first edit (C0.0) | `guide read:` line before the first commit time |
| 2 | Allowed to send: user-reported or demonstrated security issue, no unanswered review first, AI policy checked, not retired or issue-first, no duplicate (C0.2-C0.6) | Issue link, policy note, search result |
| 3 | Reproduced on current `main`, SHA recorded (C1.1) | Log |
| 4 | Four-line owner note, and the diff puts shared logic in the owner and reuses the named helpers and fixtures (C1.2, C2.3, C4.3) | Note against the diff |
| 5 | Duplication counts recorded (`N on base, M on head`), M > N explained; no second place doing the same job (C3.7) | Lane note, shape review answer 2 |
| 6 | Review findings triaged into (a)-(d) with shortstat before and after (C3.8) | Lane note |
| 7 | Changed non-test lines counted, reason if over 30; every hunk needed; nothing beyond the bug (C3.1-C3.3) | `git diff --numstat`, hunk list |
| 8 | The guide's lint and test commands pass, regression suite compared with `main`, packaging files in step (C2.2, C4.4, C4.6) | Command output |
| 9 | Three-arm result in the repository's fixtures; test-ratio within 3:1 or a maintainer's request quoted (C4.2, C4.3) | Command output, `style_check.py` |
| 10 | Built as shipped and run in its real target, before and after, must-keep-working list passed (C1.5, C4.4) | Proof folder |
| 11 | `style_check.py --kind commit-msg` clean on every commit; clean history; no tool or model co-author trailer (C5.1-C5.3) | Checker output, `git log --format=%B` |
| 12 | Shape review by another model family says `ship` for this tree hash, and `style_check.py --kind shape` has no FAIL and one sentence per WARN (C5.5) | Review file, tree hash, checker output |
| 13 | Signed tree equals the shape-reviewed tree; author identity verified (C5.3, C5.4) | `git rev-parse HEAD^{tree}`, `git log --show-signature` |
| 14 | Revisions: only what was asked, diff not larger after a "too much" comment (C6.2-C6.4) | Timeline, shortstat |
| 15 | Mailing-list patches: no Signed-off-by, RFC note, plain text, style checked, `get_maintainer.pl` recipients (C7) | Patch file |
| 16 | The text passed `qubes-description-quality` D6 and `style_check.py` for its kind | Judge note |

The checker lives in `../qubes-description-quality/tools/style_check.py` (installed beside this skill).

## 10. Sources

| Key | Source |
|---|---|
| SD | Per-repository style study, 14 Dec 2026: 162 QubesOS repositories, commits by people since Dec 2024 and the 200 most recently updated PRs each; the guides in `references/repos/` cite their commits and threads |
| DUP | Root-cause study of [#999], 14 Dec 2026 (REPORT.md and INSTRUCTIONS.md with the audit records): ranked causes, the shape review and `shape_check.py`, calibrated on 30 PRs |
| MM14 | Marek Marczykowski-Górecki, Matrix status room, 14 Dec 2026: "unfiltered LLM output" (09:45 UTC) and "the amount of duplication in" #999 (11:42 UTC) |
| FA | Our feedback analysis of 14 Dec 2026 (FEEDBACK-ANALYSIS.md with the audit records) |
| U14 | The user's decisions of 14 Dec 2026: full traces folded in PR bodies, no tool co-author trailer, the title suffix in every project, models disclosed for every step |
| QC, QS, QCS, QSRC, QAT, QB2, QTR | https://doc.qubes-os.org/en/latest/ (introduction/contributing, developer/code/coding-style, code-signing, source-code, debugging/automated-tests, building/qubes-builder-v2, user/downloading-installing-upgrading/testing) |
| CI | https://github.com/QubesOS/qubes-continuous-integration (`common.yml` `.lint`, `.shellcheck`) |
| M06016, B06014 | http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html, /msg06014.html |
| F101 | https://forum.qubes-os.org/t/ongoing-public-mass-llm-security-analysis-of-qubes-os/44428/101 |
| #999, #1005, #1006, #1008, core-admin #790 | https://github.com/QubesOS/qubes-core-admin/pull/999 (and /1005, /1006, /1008, /790) |
| #9, #13, #15, #16, #20, #21 | qubes-vmm-xen-windows-pvdrivers/pull/9, palainp/qubes-mirage-dnshole/pull/13, qubes-gui-agent-windows/pull/15 and /16, qubes-core-agent-windows/pull/20 and /21 |
| #86, #227, #229, #230, #254, #255 | qubes-core-qubesdb/pull/86, qubes-vmm-xen/pull/227, /229, /230, qubes-core-admin-linux/pull/254, /255 |
| #362, #363, #364, desktop-linux-manager #300, #484, #703 | qubes-desktop-linux-manager/pull/362, /363, /364, /300, qubes-manager/pull/484, qubes-core-agent-linux/pull/703 (all `https://github.com/QubesOS/...`) |
| builder #189, #199 | https://github.com/QubesOS/qubes-builder/pull/189, /199 |
| gui-agent-linux #259 | https://github.com/QubesOS/qubes-gui-agent-linux/pull/259 |
| R19 | https://github.com/reynir/qubes-mirage-ssh-agent/issues/19 |
| LIBV | https://libvirt.org/hacking.html (contributions and AI-generated content) |
| TOB | https://blog.trailofbits.com/2026/12/08/a-patching-playbook-built-from-500-merged-fixes/ |
| GLF, GSC, GHC, GCL | https://google.github.io/eng-practices/ (reviewer/looking-for, developer/small-cls, handling-comments, cl-descriptions) |
| LSP, LCS, LGC, LCA | https://www.kernel.org/doc/html/latest/process/ (submitting-patches, coding-style, generated-content, coding-assistants) |
| XSP, XCS | https://xenbits.xen.org/docs/unstable/process/sending-patches.html, https://raw.githubusercontent.com/xen-project/xen/master/CODING_STYLE |
| QEMU, LLVM, GEN, NBSD, PY | https://www.qemu.org/docs/master/devel/llm-usage.html, https://llvm.org/docs/AIToolPolicy.html, https://wiki.gentoo.org/wiki/Project:Council/AI_policy, https://www.netbsd.org/developers/commit-guidelines.html, https://devguide.python.org/getting-started/ai-tools/ |
