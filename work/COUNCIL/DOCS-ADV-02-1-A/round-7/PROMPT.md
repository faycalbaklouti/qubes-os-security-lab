You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 7. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/04-MEDIUM-gui-daemon-stale-clipboard-injection.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/08-LOW-xen-hypervisor-and-toolstack-fixes.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/09-LOW-gui-agent-in-qube-memory-safety.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/10-LOW-dom0-libvirt-kernel-stubdom-stability.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/RESPONSES-round-6.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/changes-since-round-6.diff
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/EVIDENCE-round-6.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/proof-QubesOS__qubes-core-admin-client__543.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/proof-QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/proof-t6-live__mgmt-salt-disp-mgmt-name-collision.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-1-A/round-7/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 7 confirms the answers to round 6. In round 6 all three critics raised one blocking point: page 08, item 1, where "Under emulated AMD SVM the domain crashed at that write instead" pointed at the wrong write after a new Intel sentence. RESPONSES-round-6.md answers every round-6 point, changes-since-round-6.diff shows every line changed since round 6, and EVIDENCE-round-6.md gives the sources for the factual changes (the boot proof, the commit 1 header of the Xen patch series, the trace 09 results, the #543 and t6 proofs). Say whether the page 08 point is resolved, quoting the sentence. List as BLOCKING only (a) a round-6 blocking point that is still unresolved, or (b) a sentence changed since round 6 that is now false, beyond its evidence, or misleading to a reader. Put every other observation under NON-BLOCKING. This part covers the changed pages 01, 02, 03, 04, 06, 08, 09 and 10 (part B covers pages 12, 14, 18, 20, 21 and 22 in parallel). Answer within about ten minutes.

Do this:
1. List every decision the artifact makes: for code, where the change goes, how it is done, what it reuses or duplicates, what it leaves out, how it is tested; for text, what it says first, what it includes, folds, links or leaves out.
2. For each decision, say whether this repository's maintainers would agree, citing the norms file, a maintainer comment or a merged PR. Where a better option exists, name it. A maintainer's preference counts only with a link.
3. Check the style of the code or the prose against the norms and the skills. Judge prose in linguistic terms at word, sentence and text level (the D0 checks W1-W12, S1-S11 and T1-T7 of qubes-description-quality), never by counting words; quote each construction you object to with its check code and the rewrite. For PR bodies, block if "how it was tested" / verification narration is mixed into bare visible text instead of placed in a bold `<details><summary><strong>Testing and verification</strong></summary>` spoiler above the lower-priority plain trace folds (D2.6, 15 Dec rule).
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
