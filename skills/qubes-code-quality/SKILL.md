---
name: qubes-code-quality
description: Use before writing, revising, reviewing or judging any patch, commit or pull request for Qubes OS (QubesOS/*) or a project in its ecosystem (Xen, Linux, Whonix/Kicksecure, Mirage, community Qubes tools). Defines, as checkable rules, the change a Qubes maintainer would have written - whether to send it at all, reproducing first, finding the owning layer and the existing helper, the repository's own style, tests and CI commands (references/repos.md), commits, signing and identity, handling review, mailing-list patches, and a final check against unfiltered LLM output. Use qubes-description-quality for the PR text and qubes-maintainer-review for posting mechanics.
---

# Qubes code quality: the change a maintainer would have written

## 0. What good code means here

Good code for Qubes OS is the change a maintainer would have written themselves. It fixes the cause of a problem that users hit (or a demonstrated security issue) at the layer that owns that responsibility. It uses the helpers, constants and idioms already in the repository and treats input from a less trusted domain as hostile. The diff is small enough to review in one sitting, and every line is needed for the fix. Every existing behaviour stays as it was unless that behaviour is the bug. A test in the project's own framework fails without the change and passes with it, and the component still works when built and installed the way it ships. It reads like the code around it. A future maintainer who never saw our issue understands why each line is there. Anything short of this is extra work for a small team ("it is easy for even a single GenAI-assisted contributor to overwhelm the entire project's human review capacity", [QC]).

Each rule below ends with its source (keys in section 9). Workspace rules in AGENTS.md (proof, identity, posting, priority judges) still apply. This skill does not repeat them.

## 1. Should this change exist? (C0, before any code)

- **C0.1 Accountable author.** Before submitting, the lane writes down in one sentence per hunk why that hunk is needed. A hunk without a reason is removed. If the lane can't explain a line, the patch doesn't go out. [QC] [LGC] [PY]
- **C0.2 User-reported problems first.** Non-security work goes to problems users have reported: an open issue, unassigned, with no linked PR. A non-security bug found only by code analysis stays in the tracker. Demonstrated security issues are exempt. [M06016]
- **C0.3 Reviewed PRs before new PRs.** If one of our PRs has an unanswered review, that comes before any new submission. [B06014]
- **C0.4 Worth a maintainer's time.** On QubesOS/*, send only a real bug with clear user or security impact. Don't send minor hardening, theoretical fixes, or optimisations below a user-visible threshold. Discuss features and large changes on qubes-devel or the forum first. [#230] [#363] [#364] [QC] [KS] [LRG]
- **C0.5 Project AI-policy gate.** Read the target project's AI policy before preparing anything. QEMU requires humans to write commit messages, cover letters, review replies and issues. LLVM requires human-written PR descriptions. Gentoo and NetBSD reject AI-generated content. For such projects, non-security work stays in the tracker. A verified security fix follows the AGENTS.md security exception, and the judge reads the policy before sending. [QEMU] [LLVM] [GEN] [NBSD]
- **C0.6 Not ours to patch.** Don't open PRs that apply XSA or other upstream patches Qubes takes from point releases, add unsupported features, or carry downstream workarounds for something maintainers are already upstreaming. For projects that asked for issue-first (palainp's Mirage unikernels, and anyone who asks), file the issue and wait for a reaction. Follow the maintainers' preferred grouping and order. [#227] [#229] [#1427] [#9] [F101] [TOB]

## 2. Understand before coding (C1)

- **C1.1 Reproduce on current upstream.** Fetch the default branch, record its SHA, and reproduce the observable (log line, exit code, packet, screenshot) on unmodified code. If it doesn't reproduce, stop and record why. [TOB] [LCA]
- **C1.2 Read the repository as its maintainer.** Before writing code, write a three-line note in the lane dir. (1) Which module owns this responsibility: the check belongs where the input enters ("The check should be in `HandleKeypress()`", [#16]). (2) Which existing helper or constant does this job already (`NUM_PAGES` [#15], `win_perror()` [#20], the upstream Randomconv approach [#241], `qubes.exc.*`). (3) How sibling code handles the same case. The fix uses what the note found. [F101] [GLF]
- **C1.3 The general fix that is still small.** If the same flaw exists at sibling call sites or in sibling issues, fix it once where they meet, as marmarek asked on [#254] ("For this and other qubes-dom0-update issues I would prefer another solution"). Don't add a third pass over data that one function can handle [#999]. Never refactor beyond what the fix needs. [F101]
- **C1.4 Write the must-keep-working list first.** List the user-visible behaviours the touched code also serves. That includes notifications [#362], every build mode such as no-hostonly UKI [#255], other ports and protocols [#13], and other callers. Each item is checked before and after (C4.4). [TOB]
- **C1.5 One problem per PR, one logical change per commit.** If the description needs "also", the PR is two PRs. ("Never mix different changes into one commit!" [QSRC]) [LSP] [GSC] [CURL]

## 3. Write it in the repository's style (C2)

- **C2.1 Copy the nearest idiom.** Naming, error handling, logging, exception types and file layout follow the closest existing code doing the same kind of thing. Python follows PEP 8 and the Qubes style page, C follows the file you are in. [QS]
- **C2.2 Pass CI's exact checks.** Run the commands from `references/repos.md` for that repository: black with its line length (`-l80` default, `-l88` in desktop-linux-manager and qubes-manager), pylint with the repo's `.pylintrc`, mypy where CI runs it, shellcheck, ocamlformat, checkpatch. No new warnings. Build without warnings. [QS] [CI]
- **C2.3 Untrusted input.** Values read from a less trusted domain carry the `untrusted_` prefix until they are validated. Validate once, where the data enters, and keep the validated value in a new variable. Prefer allow-lists and explicit safe tools to denylists ("an explicit extension blocklist seems like a wrong approach", [#21]). [QS]
- **C2.4 No tricks, no leftovers.** No clever two-line savings, no commented-out code, and no hardcoded numbers when a named constant exists. Comments explain why, never what. Don't delete a TODO the change doesn't resolve ("Please do not remove TODO comment if not resolved", [#13]). [QS]
- **C2.5 Python as Qubes writes it.** On API-reachable paths raise `qubes.exc.*`, not bare `ValueError`. Catch specific exceptions. No `ctypes` in GUI tools [#484]. No extra parentheses [#30]. Don't work around incomplete test mocks in production code. More reviewer habits are in `qubes-maintainer-review` section 5. [QS]
- **C2.6 C as Qubes writes it.** Use an initializer at the declaration instead of a separate `memset` ("I'd prefer initializer at the declaration", [#86]). Use `const` where possible, fixed-width types for wire data, no code in headers, and the repo's own error helpers. Windows code keeps its CRLF endings and Hungarian names. [QS]

## 4. Size and shape (C3)

- **C3.1 Smallest correct diff.** Count the changed non-test lines. For a bug fix above about 30, the lane writes down why no smaller change works, after checking for a 1-5 line fix ("this literally has a one-line fix", [#362]). [GLF]
- **C3.2 No new machinery.** Don't add a helper with one caller, a new dependency, a vendored program, or a new file format unless a maintainer asked for it. One reviewer questioned "a >2k line custom program" and found unused tokio features [#703]. [GLF]
- **C3.3 No behaviour change beyond the bug.** Don't cap logs [#230], change filtering for other ports [#13], or change defaults, limits or wording the issue didn't ask about. A needed behaviour change is the PR's subject, not a side effect.
- **C3.4 No micro-optimisation.** Don't send "excessive micro-optimization" [#999], or a gain users won't notice ("not worth it", [#364]). Performance claims need real-hardware numbers (`qubes-maintainer-review` 0b.5).
- **C3.5 Respect other people's commits.** When building on a maintainer's commit, keep it as is and add ours on top ("I'd prefer that my commit was included as is", [#1005]).
- **C3.6 No issue-shaped code.** Names, comments and tests describe behaviour, not our report. Don't put attack narratives, audit IDs or "fix for issue N" in code comments. Test names say what is checked (`test_unmatched_connect_logs_received_ident`), not which finding they came from. [F101]

## 5. Tests and proof (C4)

- **C4.1 The project's framework and layout.** Tests go where the repository keeps them (`qubes/tests/`, `qubesadmin/tests/`, `qubesagent/test_*.py`, `vmupdate/tests/`, `make check`, `fuzz/`) and run with its runner (`./run-tests`, `run-tests.sh`, `python3 -m qubes.tests.run`). See `references/repos.md`. [QAT]
- **C4.2 Three arms.** The new test fails on the base, passes with the fix, and fails again with the fix reverted. Record all three results with their commands. [TOB]
- **C4.3 Split commits when adding tests.** Tests that already pass on `main` go into the first commit, described as `main`'s behaviour. The fix and the tests that fail without it go into the second ("one for the tests before your change - one for the changes you made, including relevant tests", [#1006]).
- **C4.4 Test it the way it ships.** Build the component as a package (builderv2, RPM or DEB), install it on Qubes OS 4.3, and run the user-visible scenario before and after, plus every item from C1.4. GUI changes get a real full-screen screenshot ("please test them on an actual Qubes OS machine", [#366]). Name the repository the packages came from (`current` or `current-testing`). Name throwaway qubes by their role (`work`, `vault`, `test-hvm`) and give rebuilt packages a neutral release tag. Lane or audit IDs in qube names (`e2e-<lane>-pci`, `<lane>-work`) or in release tags (`4.3.36-1.<lane>`) end up in the PR text and its traces, as they did in 10 of 20 sampled items. AGENTS.md 6a has the proof rules. [QB2] [QTR] [FA]
- **C4.5 Tests that can fail.** Each behaviour the commit message claims has a test that goes red when that behaviour breaks. Don't assert on strings that only restate the code, or on mocks that echo their input. (`qubes-maintainer-review` 0b.10) [TOB]
- **C4.6 Regression run.** Run the whole suite of the touched module and CI's lint jobs on `main` and on the branch. A failure that also happens on `main` isn't ours: say so with the `main` run, or fix it in its own PR when the fix is trivial [#1008]. [TOB]

## 6. Commits, signing, identity (C5)

- **C5.1 Commit message in the repository's style.** Check `git log` (or `references/repos.md`). The subject is imperative, capitalised the way the repo does it, with no final period and at most about 60 characters (Qubes medians are 23-47). Use `component: summary` when the repo prefixes subjects (`xside:`, `vmupdate:`, `q-dev:`, `tests:`). The `[kind:priority]` tag belongs on every issue and PR title in every project (the user, 14 Dec), never in a commit subject: a squash merge copied it into mirage's history (`80bdb88`). The body is wrapped at 72 and says what was wrong and why this change, usually in 2-8 lines. It ends with the issue reference the repo uses (`Fixes QubesOS/qubes-issues#N`, or `QubesOS/qubes-issues#N` for related). [QS] [GCL]
- **C5.2 Clean history.** No fixup or merge commits in a PR. After a review, follow `REVIEW-RULES.md`: add one revision on top, and force-push only when the maintainer asked or the PR is a single commit that must be replaced. [QSRC]
- **C5.3 Identity.** Author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. Check every commit's author before signing, because prepared patches can carry a placeholder. No `Co-authored-by: sisyphus-dev-ai` trailer on any commit, upstream or in the tracker (the user, 14 Dec: "its useless"); the PR's disclosure line covers AI use. [M06016] [U14]
- **C5.4 Signed, and the tree you tested.** Every commit on QubesOS/* is OpenPGP-signed with a key on a recognised keyserver. Check that the signed tree equals the tested tree (`git diff <tested> <signed>` is empty). [QCS]

## 7. Review and revisions (C6)

- **C6.1 Read everything first.** Before changing a reviewed PR, read its current head, every review, inline comment and issue comment. Another session may have acted for the same account. The maintainer's latest word wins over our plan (AGENTS.md 7a).
- **C6.2 Take distance, then one revision.** Wait at least 24 hours after a review unless the maintainer asked for speed. Redo the C1.2 maintainer-view note, push one considered revision, and reply in one to three sentences saying what changed. palainp was left "wondering if I took enough distance". [F101]
- **C6.3 Their design wins.** When a maintainer proposes another approach ([#254], [#255], [#999], [#15], [#16], [#21]), implement theirs or close ours with a short note. Ask design questions as questions. Never defend our version. Withdrawing is fine.
- **C6.4 Clarify the code before explaining it.** When a reviewer doesn't understand a hunk, first make the code clearer (name, structure). If that isn't enough, add a comment. Explain in the thread only when neither works. [GHC]
- **C6.5 Answer questions with a reference.** Answer "Could you provide a reference to documentation for this?" [R19] with the link or the permalinked code line and one sentence. Don't answer with an essay.

## 8. Mailing-list patches: Linux, Xen (C7)

- **C7.1 No agent Signed-off-by.** Both Linux and Xen say "AI agents MUST NOT add Signed-off-by tags". Our anonymous fixes go out as `[RFC PATCH]` without one. A note below `---` says why and asks a maintainer to take the patch over (AGENTS.md section 7). [LCA] [XSP]
- **C7.2 The subsystem's style.** Linux: `scripts/checkpatch.pl` reports no errors or warnings and the patch follows the kernel coding style. Xen: `CODING_STYLE` (4 spaces, braces on their own line, under 80 columns). Use `git format-patch`, with a cover letter for a series. [LCS] [XCS]
- **C7.3 The changelog.** Describe the problem, its user-visible impact, and why this fix, in imperative mood. Add `Fixes: <12-char SHA> ("subject")`, and name the tools used and how it was tested. "If your description starts to get long, that's a sign that you probably need to split up your patch." [LSP] [LGC]
- **C7.4 Versions.** Every version is self-contained. The change log goes below `---` ("Changes in v2: ..."), and reviewer requests are credited. [XSP]
- **C7.5 Where it goes.** Linux gets verified security fixes only, sent to `scripts/get_maintainer.pl` recipients. Never re-post a series already on the list. Xen and other lists follow their maintainers' answers (AGENTS.md section 7). [LCA]

## 9. Final check against unfiltered output (code side, C8)

A model can produce a correct-looking fix shaped around one report: extra defensive branches, a helper for one call, a test per sentence of the issue, and a commit message that retells the investigation. The judge runs this list on the final branch and records each answer with its evidence. Any "no" blocks the submission until it is fixed.

| # | Check | Evidence the judge looks at |
|---|---|---|
| 1 | One sentence says what the change does and why a maintainer would choose this fix (C0.1) | Lane note |
| 2 | The problem is user-reported or a demonstrated security issue, and no PR or issue of ours or anyone's covers it (C0.2, AGENTS duplicate rule) | Issue link, search result |
| 3 | Reproduced on current `main`, SHA recorded (C1.1) | Log |
| 4 | Owning layer, existing helper and sibling handling named, and the diff uses them (C1.2, C1.3) | Three-line note against the diff |
| 5 | Changed non-test lines counted, with a reason if over about 30 (C3.1) | `git diff --stat` |
| 6 | Every hunk needed. No unrelated cleanup, extra hardening, new helper or dependency (C3.2, C3.3) | Hunk list with reasons |
| 7 | No behaviour change beyond the bug, and the must-keep-working list passed (C1.4, C3.3, C4.4) | Before/after log |
| 8 | CI's exact lint and format commands pass on the branch (C2.2) | Command output |
| 9 | Three-arm test result recorded, in the repo's framework (C4.1, C4.2) | Command output |
| 10 | Built as shipped and run on Qubes OS 4.3, before and after (C4.4) | Proof folder |
| 11 | Commit messages match the repo's `git log`: subject length, prefix, issue reference, no title tag (C5.1) | `git log --format=%B` |
| 12 | Author identity, signature, and signed tree equals tested tree (C5.3, C5.4) | `git log --show-signature`, diff |
| 13 | Code reads like its neighbours. No issue-shaped names or comments (C2.1, C3.6) | Diff |
| 14 | Review revisions: 24 h passed, one revision, the maintainer's design followed (C6.2, C6.3) | Timeline |
| 15 | Mailing-list patches: no Signed-off-by, RFC note below `---`, checkpatch clean (C7) | Patch file |
| 16 | The PR description passed `qubes-description-quality` D6 | Judge note |

## 10. Sources

Our own data is in `FEEDBACK-ANALYSIS.md` of the QUALITY-SKILLS-20261214 lane, and the full source list is in its `RESEARCH.md`.

| Key | Source |
|---|---|
| QC | https://doc.qubes-os.org/en/latest/introduction/contributing.html (Using AI in contributions) |
| QS | https://doc.qubes-os.org/en/latest/developer/code/coding-style.html |
| QCS | https://doc.qubes-os.org/en/latest/developer/code/code-signing.html |
| QSRC | https://doc.qubes-os.org/en/latest/developer/code/source-code.html |
| QAT | https://doc.qubes-os.org/en/latest/developer/debugging/automated-tests.html |
| QB2 | https://doc.qubes-os.org/en/latest/developer/building/qubes-builder-v2.html |
| QTR | https://doc.qubes-os.org/en/latest/user/downloading-installing-upgrading/testing.html |
| FA | FEEDBACK-ANALYSIS.md and GAP-REPORT.md of the QUALITY-SKILLS-20261214 lane (our own submissions) |
| CI | https://github.com/QubesOS/qubes-continuous-integration (`common.yml` `.lint`, `.shellcheck`) |
| M06016 | marmarek, qubes-devel: http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html |
| U14 | The user's decisions of 14 Dec 2026: keep the full traces folded in PR bodies, drop the co-author trailer, keep the title suffix in every project |
| B06014 | ben, qubes-devel: http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06014.html |
| F101 | palainp, forum: https://forum.qubes-os.org/t/ongoing-public-mass-llm-security-analysis-of-qubes-os/44428/101 |
| #9 | https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/9 (marmarek, upstreaming in progress) |
| #13 | https://github.com/palainp/qubes-mirage-dnshole/pull/13 (palainp, TODO and port behaviour) |
| #15 | https://github.com/QubesOS/qubes-gui-agent-windows/pull/15 (omeg, `NUM_PAGES`, capture dimensions) |
| #16 | https://github.com/QubesOS/qubes-gui-agent-windows/pull/16 (omeg, check in `HandleKeypress()`) |
| #20 | https://github.com/QubesOS/qubes-core-agent-windows/pull/20 (omeg, `win_perror`) |
| #21 | https://github.com/QubesOS/qubes-core-agent-windows/pull/21 (omeg, no blocklist) |
| #30 | https://github.com/QubesOS/qubes-anaconda-addon/pull/30 (ryrona2, parentheses) |
| #86 | https://github.com/QubesOS/qubes-core-qubesdb/pull/86 (marmarek, initializer) |
| #227, #229, #230 | https://github.com/QubesOS/qubes-vmm-xen/pull/227, /229, /230 (marmarek) |
| #241 | https://github.com/mirage/qubes-mirage-firewall/pull/241 (palainp, Randomconv) |
| #254, #255 | https://github.com/QubesOS/qubes-core-admin-linux/pull/254, /255 (marmarek) |
| #362, #363, #364, #366 | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/362 (and /363, /364, /366) (marmarta, marmarek) |
| #484 | https://github.com/QubesOS/qubes-manager/pull/484 (marmarta, ctypes) |
| #703 | https://github.com/QubesOS/qubes-core-agent-linux/pull/703 (marmarek, valpackett) |
| #999, #1005, #1006, #1008 | https://github.com/QubesOS/qubes-core-admin/pull/999 (and /1005, /1006, /1008) (marmarek, ben) |
| #1427 | https://github.com/QubesOS/qubes-linux-kernel/pull/1427 (marmarek) |
| R19 | https://github.com/reynir/qubes-mirage-ssh-agent/issues/19 (reynir) |
| 80bdb88 | mirage/qubes-mirage-firewall commit 80bdb88 (title tag in a squash-merge subject) |
| TOB | https://blog.trailofbits.com/2026/12/08/a-patching-playbook-built-from-500-merged-fixes/ |
| GLF, GSC, GHC, GCL | https://google.github.io/eng-practices/ (reviewer/looking-for, developer/small-cls, developer/handling-comments, developer/cl-descriptions) |
| LSP, LCS, LGC, LCA, LRG | https://www.kernel.org/doc/html/latest/process/ (submitting-patches, coding-style, generated-content, coding-assistants, researcher-guidelines) |
| XSP, XCS | https://xenbits.xen.org/docs/unstable/process/sending-patches.html, https://raw.githubusercontent.com/xen-project/xen/master/CODING_STYLE |
| QEMU | https://www.qemu.org/docs/master/devel/llm-usage.html |
| LLVM | https://llvm.org/docs/AIToolPolicy.html |
| GEN, NBSD | https://wiki.gentoo.org/wiki/Project:Council/AI_policy, https://www.netbsd.org/developers/commit-guidelines.html |
| KS | https://www.kicksecure.com/wiki/Contribute |
| PY | https://devguide.python.org/getting-started/ai-tools/ |
| CURL | https://curl.se/dev/contribute.html |
