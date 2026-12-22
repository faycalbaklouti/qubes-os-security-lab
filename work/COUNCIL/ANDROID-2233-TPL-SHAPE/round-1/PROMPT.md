You are a strict, independent reviewer for adeadbeef/qubes-android-template. Judge the final tree of a patch that would ship, reviewed as this repository's maintainer who may only remove the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0001-fix-build-qubes-rpc-with-clang-19.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0002-fix-apply-the-qubes-core-agent-linux-patches.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0003-fix-repair-the-qubes.Filecopy-and-qvm-copy-patches.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0004-fix-build-mapper.qubes-again.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0005-fix-build-libhwui-for-its-system-override.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0006-fix-build-qubes-disable-meta-shortcut.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0007-fix-install-lpunpack-and-fuse2fs-for-the-build.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0008-fix-load-xen-privcmd-unrestricted-before-xenfs.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0009-fix-remove-the-RW-device-test-s-file-after-the-check.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0010-fix-leave-regular-files-in-data-where-they-are.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0011-feat-keep-all-of-data-in-AppVMs-and-disposables.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0012-feat-test-the-data-layout-of-each-qube-type.patch
- artifact: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/0013-chore-document-installing-the-image-in-Qubes-OS.patch
- context: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/NOTES.md
- context: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/RESPONSES.md
- context: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/AFTER-V6.md
- context: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/BOOT.md
- context: /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/shape-check.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/ANDROID-2233-TPL-SHAPE/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Final removal-only shape review on the exact shipping tree 880b281ade8083deaef4265591d4edf346cc2000 (HEAD 891bf0c62a4652021cd0e2b2c84829ffc6af74e4, 13 signed commits, all 12 code/test commits cleared with 0 blocking points in ANDROID-2233-TPL-V4 round 3 and 2-line README fix applied + tested live). Answer the five shape questions (owner of the state, duplicated logic, existing helpers, what to delete, changes beyond the bug) and give SHIP or removal-only cut instructions. Full live v6 end-to-end proof (named/unnamed disposables, legacy refusal without data loss, populated interrupted first boot, mount failure refusal, Filecopy/qvm-copy, second-boot StandaloneVM 20/20, networked boot, three-arm revert proof, and README heredoc) is attached in AFTER-V6.md.

You may only remove: add no code and propose no new branch. A maintainer's preference counts only with a link to their comment or merged code. Answer in writing:
1. In one sentence, the smallest change that fixes the reported symptom. Does the diff do only that?
2. Which function owns the state? List every place in the diff that computes, filters or schedules the same thing, with file and line.
3. Which existing helper, constant or test fixture in the repository already does part of this? Name what you searched.
4. Which hunks, branches and tests would you delete? Which tests exercise a guard instead of a behaviour?
5. What changes beyond the bug: operators, defaults, public behaviour, existing tests?

Then answer with exactly these sections:
BLOCKING:
- <hunk, branch or test to delete or shrink, with file and line> | <why, with the evidence> | <what remains>
(write "BLOCKING: none" if nothing should go)
NON-BLOCKING:
- <point> | <change>
CHOICE: n/a
VERDICT: <ship | shrink>

Be concrete. Don't praise, don't restate the artifact, and don't rewrite it beyond short replacement lines.
