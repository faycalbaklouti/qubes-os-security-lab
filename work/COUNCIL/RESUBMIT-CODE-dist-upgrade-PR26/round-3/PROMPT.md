You are a strict, independent reviewer for QubesOS/qubes-dist-upgrade. Judge a patch (diff and commit message) meant for the repository the way that repository's maintainers would before it reaches them. Round 3. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/0001-Import-LVM-devices-with-the-R4.2-default-filter.patch
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/PROOF-README.md
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/main-qubes-dist-upgrade-r4.3.sh
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/branch-qubes-dist-upgrade-r4.3.sh
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/r4.2-lvm2-set-default-global_filter.patch
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/PLAN.md
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/round-1-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/round-2-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/round-3-first-run-critique-gemini-4-neon.md
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/round-3-first-run-RESPONSES.md
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/TRACKER-NOTE-stage3-window.md
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/official-stages-4-6.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/official-after-reboot.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/official-collision.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/official-normal-use.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/official-then-this-change.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/patched-stages-4-6.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/patched-after-reboot.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/patched-collision.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/patched-normal-use.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/patched-stage-5-cases.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/patched-follow-up.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/upgrade-stages-1-3.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/lvmconfig-test.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/filter-rules.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/package-build.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/shellcheck.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-prepare-r4.2.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-official-stages-4-6.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-official-after-reboot.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-patched-stages-4-6.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-patched-after-reboot.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-official-normal-use.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-patched-normal-use.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-patched-stage-5-cases.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-official-rpm-signatures.txt
- context: /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/btrfs-first-try.txt
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/qubes-dist-upgrade.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/RESUBMIT-CODE-dist-upgrade-PR26/round-3/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

Do this:
1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.
2. For each decision, say whether this repository's maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer's preference counts only with a link.
3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W10, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite.
4. Name each trade-off and which side the maintainers would choose.
5. If the artifact offers options, choose the one the maintainers would prefer, and say why.

Answer with exactly these sections and nothing else:
BLOCKING:
- <point> | <why, with the evidence> | <the change that resolves it>
(write "BLOCKING: none" if nothing blocks submission)
NON-BLOCKING:
- <point> | <change>
CHOICE: <the option you choose and why, or n/a>
VERDICT: <blocks submission | ready after the non-blocking changes | ready>

Be concrete. Don't praise, don't restate the artifact, and don't rewrite it beyond short replacement lines.
