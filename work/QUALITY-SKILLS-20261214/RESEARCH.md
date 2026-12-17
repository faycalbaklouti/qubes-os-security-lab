# Research: what Qubes OS and the projects we patch require

This file lists every outside source the two new skills (`qubes-code-quality`, `qubes-description-quality`) rest on, what each one requires, and which rule it feeds. Our own submissions are analysed separately in `FEEDBACK-ANALYSIS.md`. Pages were fetched on 14 Dec 2026; copies are in the lane scratch directory on aws2 (`/srv/lanes/QUALITY-SKILLS-20261214/scratch/web/`). Quotes are verbatim and kept short; everything else is our summary.

Rule IDs refer to the skills: `C*` rules are in `skills/qubes-code-quality/SKILL.md`, `D*` rules in `skills/qubes-description-quality/SKILL.md`.

## 1. Qubes OS project documents

| Source | What it requires | Rules |
|---|---|---|
| How to contribute, "Using AI in contributions": https://doc.qubes-os.org/en/latest/introduction/contributing.html | Disclose AI use when submitting. The submitter is the accountable author: "you are responsible for reviewing & fixing such output before submitting it." It also warns that a single AI-assisted contributor can overwhelm the project's human review capacity. For bigger work, ask on qubes-devel first. | C0.1, C0.4, D0 |
| Forum announcement of that policy: https://forum.qubes-os.org/t/guidance-on-using-ai-in-contributions/39626 | Same rule as a one-line summary: disclose in any contribution, and "you remain responsible for the content". | D0 |
| Coding style: https://doc.qubes-os.org/en/latest/developer/code/coding-style.html | Four-space indent and 80-column lines. Descriptive names. No commented-out code and no hardcoded values. No comments that repeat the code. Build without warnings. Prefix variables that hold unverified input with `untrusted_`. Python follows PEP 8 unless the page says otherwise, and bash should be avoided where Python works. Commit messages: subject about 50 characters, capitalised, imperative, no final period, body wrapped at 72 and explaining what and why. The page sums it up as: "Do not try to impress with your coding kung-fu, do not use tricks to save 2 lines of code". | C2.1-C2.6, C5.1 |
| Code signing: https://doc.qubes-os.org/en/latest/developer/code/code-signing.html | "All contributions to the Qubes OS source code must be cryptographically signed by the author's PGP key." The key goes on a recognised keyserver. | C5.4 |
| Source code and how to send patches: https://doc.qubes-os.org/en/latest/developer/code/source-code.html | GitHub pull requests are preferred; `git format-patch` to qubes-devel with `[PATCH]` also works. "Never mix different changes into one commit!" Test before sending (RPMs must build). | C1.5, C5.2, C7 |
| Automated tests: https://doc.qubes-os.org/en/latest/developer/debugging/automated-tests.html | Tests use Python `unittest` (run with `python3 -m qubes.tests.run` or `unittest`). Integration tests run in dom0 on dedicated hardware: "Do not run the tests on installations with important data, because you might lose it." openQA runs the system tests. | C4.1, C4.4 |
| Qubes Builder v2: https://doc.qubes-os.org/en/latest/developer/building/qubes-builder-v2.html | The supported way to build a component as it ships. | C4.4 |
| Issue tracking: https://doc.qubes-os.org/en/latest/introduction/issue-tracking.html | "Every issue must be about a single, actionable thing", of a single type. Search open and closed issues first, and comment on an existing report instead of filing a duplicate. Use the template. Bug titles state the bug, not the fix. Collapsible sections are for "long, nonessential content". The tracker is not a discussion forum, and an oversized issue may be closed and replaced. | D3.1-D3.8 |
| Issue templates: https://github.com/QubesOS/qubes-issues/tree/main/.github/ISSUE_TEMPLATE (`bug-report.md`, `bug-report-minor.md`, `feature-request.md` and the `.yml` forms) | Six fixed bug headings, three feature headings plus a developer-only checklist. The form's hint for the summary is "Please briefly describe the problem." The minor template applies `P: minor`. | D3.2, references/templates.md |
| Security centre: https://doc.qubes-os.org/en/latest/project-security/security.html | The security team address is only for demonstrated vulnerabilities: "Please do not attempt to contact the Qubes security team unless you can demonstrate" one. | D4.1 |
| Testing releases: https://doc.qubes-os.org/en/latest/user/downloading-installing-upgrading/testing.html | Defines the `current-testing` repositories that a "tested on" claim must name. | C4.4 |

## 2. Qubes maintainers' public statements

| Source | What it says | Rules |
|---|---|---|
| Marek Marczykowski-Górecki, qubes-devel, Nov 2026: http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06016.html | "Please priority existing issues (things users reported as practical problems)" over issues found by code analysis, security excepted. He labels low-priority PRs to defer their review. Commits need a unique author linked to the account. | C0.2, C5.3 |
| Ben Grande, same thread: http://www.mail-archive.com/qubes-devel@googlegroups.com/msg06014.html | Choose fixing reviewed PRs over opening new ones ("prefer PRs that were already submitted"). He values a PR for every issue opened, and small PRs that fix real issues. | C0.3, C6.1 |
| Pierre Alain (palainp), Qubes forum, 12 Dec 2026: https://forum.qubes-os.org/t/ongoing-public-mass-llm-security-analysis-of-qubes-os/44428/101 | Our PRs answered the issue but "the PR has no "bird's-eye view" of the project". Quick review-reply pushes make approval hard. File issues first, wait for reactions, then pre-review as the maintainer before sending. | C1.2, C1.3, C6.2 |
| Marek, audit status room (Matrix `#qubes-audit-status:matrix.org`), 14 Dec 2026 09:45 UTC, quoted in this lane's brief | He already filters by author so other contributors aren't starved. Descriptions specifically, and sometimes code, are "not very high" quality: "AI-assisted is one thing, but unfiltered LLM output is another". | D1, D2 (the whole filter), C8 |
| The user's reply in the same room, 14 Dec 10:03 UTC | Wants "good quality code in the context of Qubes OS" defined in natural language, so the LLM can generate and challenge code against it. | both skills, section 0 |

Maintainers' GitHub comments on our own PRs and issues are in `FEEDBACK-ANALYSIS.md`, each with its link.

## 3. Upstream projects we send patches to

| Source | What it requires | Rules |
|---|---|---|
| Linux, submitting patches: https://www.kernel.org/doc/html/latest/process/submitting-patches.html | Describe the problem and the user-visible impact first. One logical change per patch, in imperative mood. `Fixes:` takes a 12-character SHA plus the subject, and notes go below `---`. Run checkpatch. "If your description starts to get long, that's a sign that you probably need to split up your patch." | C7.1-C7.4, D2.4 |
| Linux, coding style: https://www.kernel.org/doc/html/latest/process/coding-style.html | Tabs of 8, 80 columns preferred, kernel naming. checkpatch enforces most of it. | C7.2 |
| Linux, tool-generated content: https://www.kernel.org/doc/html/latest/process/generated-content.html | Say which tools were used and how the patch was tested. Expect extra scrutiny. "You are expected to understand and to be able to defend everything you submit." | C7.3 |
| Linux, AI coding assistants: https://www.kernel.org/doc/html/latest/process/coding-assistants.html | "AI agents MUST NOT add Signed-off-by tags." Steps: build a reproducer (stop if the bug looks wrong), fix, build without new warnings, pass checkpatch, state what could not be tested, and check the kernel threat model. The assistant itself never sends anything. A human reviews and sends. | C7.1, C7.5 |
| Linux, researcher guidelines: https://www.kernel.org/doc/html/latest/process/researcher-guidelines.html | Plenty of bugs are already known, and "what's much more helpful is having vetted fixes". | C0.4 |
| Xen, sending patches: https://xenbits.xen.org/docs/unstable/process/sending-patches.html | The subject is `component: summary`. "the `Signed-off-by:` tag must include the real name of the author (no pseudonym)", and AI agents must not add it. The change log for v2+ goes below `---`. | C7.1, C7.4 |
| Xen, coding style (GitHub mirror, because the gitweb copy sits behind a bot wall): https://raw.githubusercontent.com/xen-project/xen/master/CODING_STYLE | Four-space indent, no tabs, braces on their own line, and "Lines should be less than 80 characters in length." | C7.2 |
| qubes-mirage-firewall README: https://github.com/mirage/qubes-mirage-firewall/blob/main/README.md | "The most reliable way to build is using Docker or Podman." CI checks that the build hash is reproducible and that `ocamlformat` (version pinned in `.ocamlformat`) leaves the tree unchanged. | references/repos.md |
| Whonix AI policy: https://www.whonix.org/wiki/Policy_On_Artificial_Intelligence | Same text as the Qubes policy: disclose, and the submitter is fully accountable. "Non-disclosure may lead to deprioritization". | C0.1 |
| Kicksecure/Whonix contributing: https://www.kicksecure.com/wiki/Contribute | "Any major modification should be discussed in Kicksecure forums beforehand." | C0.4 |

## 4. Other projects' policies on AI-assisted contributions

| Source | What it requires | Rules |
|---|---|---|
| QEMU, LLM usage: https://www.qemu.org/docs/master/devel/llm-usage.html | "LLMs are allowed as a tool to write *better*, not *faster*." Humans must write cover letters, commit messages, review replies and issue texts. Verbatim tool output is allowed in an issue that a human filed. | C0.5 (policy gate) |
| QEMU, code provenance: https://www.qemu.org/docs/master/devel/code-provenance.html | DCO `Signed-off-by` from a real person, plus an `AI-used-for` tag. | C0.5 |
| LLVM, AI tool policy: https://llvm.org/docs/AIToolPolicy.html | Human in the loop. "Pull request descriptions must be fully human-written, not AI-generated." Contributions should not be "extractive": reduce their size or complexity, or make them more useful. | C0.5, D2 |
| Ghostty, AI policy: https://github.com/ghostty-org/ghostty/blob/main/AI_POLICY.md | Disclose the tool and how much it was used. AI text must be reviewed and edited, because "AI is very good at being overly verbose and including noise that distracts from the main point." | D1, D2 |
| Gentoo council: https://wiki.gentoo.org/wiki/Project:Council/AI_policy | "It is expressly forbidden to contribute to Gentoo any content" created with AI tools. | C0.5 |
| NetBSD commit guidelines: https://www.netbsd.org/developers/commit-guidelines.html | LLM-generated code "is presumed to be tainted code" and needs written approval from core. | C0.5 |
| Python developer guide: https://devguide.python.org/getting-started/ai-tools/ | Review AI output in detail before proposing it. Authors must be "able to explain their proposed changes in their own words". The guide asks for well-scoped PRs without churn. | C0.1, C1.5, D1 |
| curl, vulnerability disclosure: https://curl.se/dev/vuln-disclosure.html | Explain briefly and clearly in your own voice: "Do not lazily paste massive, AI-generated explanations". | D1, D2 |
| curl, contributing: https://curl.se/dev/contribute.html | Small, focused changes with a short description, discussed on the list. | C1.5 |
| Daniel Stenberg, "Death by a thousand slops": https://daniel.haxx.se/blog/2025/07/14/death-by-a-thousand-slops/ | What low-quality AI reports cost a small security team ("how it hurts and exhausts us"). | D4 |
| Seth Larson, "New era of slop security reports": https://sethmlarson.dev/slop-security-reports | "Responding to security reports is expensive". Don't send unverified reports, and show the reproduction. | D4.1 |
| Linux Foundation, generative AI guidance: https://www.linuxfoundation.org/legal/generative-ai | Contributors must make sure AI output doesn't carry third-party code under incompatible terms. | C0.5 |
| Fedora AI contribution policy: https://docs.fedoraproject.org/en-US/council/policy/ai-contribution-policy/ | Not read: the page sits behind an anti-bot wall (Anubis). Not used. | none |

## 5. Engineering practice

| Source | What it requires | Rules |
|---|---|---|
| Trail of Bits, "A patching playbook built from 500 merged fixes" (8 Dec 2026): https://blog.trailofbits.com/2026/12/08/a-patching-playbook-built-from-500-merged-fixes/ | Triage findings against a threat model and close the weak ones. Reproduce on unmodified code before patching. Accept a fix only when its test fails on the baseline, passes with the patch, and "fails again after the patch is reverted". Check for regressions: 21 of their 130 merged patches broke something. Write down what must keep working. Follow the project's rules, keep patches small, and agree with maintainers on grouping and priority. Keep per-project patching guidelines, which is the model for our `references/repos.md`. | C1.1, C4.2, C4.6, C0.6 |
| Google, writing change descriptions: https://google.github.io/eng-practices/review/developer/cl-descriptions.html | The first line is a short imperative summary and "the first line should stand alone". The body gives the problem, why this approach, and its shortcomings. Re-read the description before submitting. | D2.1, C5.1 |
| Google, small changes: https://google.github.io/eng-practices/review/developer/small-cls.html | The right size is "one self-contained change". Err on the small side. | C1.5 |
| Google, handling review comments: https://google.github.io/eng-practices/review/developer/handling-comments.html | When a reviewer doesn't understand, "your first response should be to clarify the code itself". | C6.4 |
| Google, what reviewers look for: https://google.github.io/eng-practices/review/reviewer/looking-for.html | Design first, then complexity. "Too complex" means it "can't be understood quickly by code readers." No over-engineering. | C1.2, C3.1-C3.4 |
| Simon Tatham, "How to report bugs effectively": https://www.chiark.greenend.org.uk/~sgtatham/bugs.html | Let the developer see the failure. Separate facts from guesses: "make very clear what are actual facts". | D3.5, D3.6 |
| Mozilla, bug writing guidelines: https://bugzilla.mozilla.org/page.cgi?id=bug-writing.html | "Enter a clear unique summary". Precise steps, expected and actual results, one bug per report. | D3.3-D3.6 |

## 6. Practice recorded from the repositories themselves

Taken from the lab clones (`/srv/qubes-lab/repos`, upstream default branch, read 14 Dec 2026 10:14 UTC) and from Qubes' shared CI templates (https://github.com/QubesOS/qubes-continuous-integration, `common.yml`, `r4.3/gitlab-base.yml`). Exact commands per repository are in `skills/qubes-code-quality/references/repos.md`. The summary:

| Pattern | Evidence |
|---|---|
| The shared `.lint` job runs `black -l80 --check` plus `pylint` whenever `.pylintrc` exists. `qubes-desktop-linux-manager` and `qubes-manager` override black to `-l88`, and their `.pylintrc` sets `max-line-length=88`. | `common.yml`, both repos' `.gitlab-ci.yml` |
| `.shellcheck` runs `shellcheck -x -e SC1117` on every shell script. core-agent-linux runs `shellcheck -e SC1117` in its tests job. | `common.yml`, core-agent-linux CI |
| Tests use `unittest` through each repo's `./run-tests` or `run-tests.sh`, with coverage. The suite sits next to the code: `qubes/tests/`, `qubesadmin/tests/`, `qubesagent/test_*.py`, `vmupdate/tests/`, `qubes_config/tests/`. | `run-tests` scripts |
| C components: qrexec runs `xvfb-run ./run-tests` plus `make -C fuzz test`, with an `USE_ASAN` path. linux-utils runs `make -C qrexec-lib check`. | CI files |
| Commit subjects: median 23-47 characters, p90 47-67. Usually `component: imperative summary` (`xside:`, `vmupdate:`, `q-dev:`, `tests:`) or a plain imperative sentence. The body explains why and ends with `QubesOS/qubes-issues#N`, `Fixes QubesOS/qubes-issues#N` or `Fixes: <url>`. `Signed-off-by` is rare except in the Windows repos (omeg signs off). | `git log` over the last 300 commits per repo |
| Packaging repos (`qubes-vmm-xen`, `qubes-linux-kernel`) carry upstream patches and version bumps. XSA patches are applied by the maintainer. | `git log`, and marmarek on vmm-xen#227/#229 and linux-kernel#1427 |
| The Mirage firewall checks `ocamlformat` (version in `.ocamlformat`) and a reproducible-build hash. Squash merges take the PR title as the commit subject. | `.github/workflows/*.yml`, commit `80bdb88` |

## 7. Tensions found, and how the skills settle them

1. **Description length.** The workspace rules ask for full verbatim traces of every run in every PR body (AGENTS.md 6a), while Marek asks for filtered descriptions. The user's clarity rule 6b already says traces must stay "reachable (folded or linked)". The new skill therefore keeps the complete traces in the published proof folder. It folds at most two short verbatim excerpts into the PR (the decisive commands and output lines, with `[...]` marking cuts) and links the full log. That still lets a reviewer check every claim without reproducing it, without burying the point. SUMMARY.md proposes the matching AGENTS.md wording for the user to approve.
2. **Projects that forbid AI-written text** (QEMU: commit messages, cover letters, issues and replies; LLVM: PR descriptions; Gentoo and NetBSD: everything). Our process has no human writer, so non-security work for these projects stays in the tracker. Verified security fixes follow the user's standing exception (AGENTS.md 7a), and the judge reads that project's policy before sending.
3. **Linux expects a human to send.** coding-assistants.rst says the assistant never sends anything itself, and Linux already asked us to stop (AGENTS.md section 7). Only verified security fixes go to Linux, as the standing rule says.
4. **The title suffix leaks into history.** The `[kind:priority]` suffix was asked for by Qubes maintainers for their triage. On mirage/qubes-mirage-firewall the squash merge put it into the permanent commit subject (`80bdb88`). The code skill keeps the suffix out of commit subjects, and SUMMARY.md suggests using it only on QubesOS/* and on projects that ask for it.
