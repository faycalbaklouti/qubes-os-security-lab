You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a PR description or an issue meant for the repository the way that repository's maintainers would before it reaches them. Round 4. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/01-MEDIUM-startapp-app-dispvm-check-and-preload-firewall.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/02-MEDIUM-paranoid-backup-restore-and-net-fake-ip-validation.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/03-MEDIUM-firstboot-usb-keyboard-ignored-whonix-kicksecure-and-dom0-fixes.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/04-MEDIUM-gui-daemon-stale-clipboard-injection.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/05-LOW-qubes-firewall-stop-and-restart-ip-leak.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/06-LOW-DOS-qmemman-freeze-and-qubesdb-dom0-memory-exhaustion.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/08-LOW-xen-hypervisor-and-toolstack-fixes.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/09-LOW-gui-agent-in-qube-memory-safety.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/10-LOW-dom0-libvirt-kernel-stubdom-stability.md
- artifact: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/11-LOW-dom0-qubesd-startup-and-save-failures.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/CONTEXT-round-4.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/RESPONSES-round-3-pages-01-11.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-desktop-linux-manager__366.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-core-admin-client__543.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-vmm-xen__r43-subpage-mmio-amd-svm.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-core-qubesdb__88.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-app-linux-split-gpg__trusted-key.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-core-admin__1015.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-core-admin-linux__250.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-t6-live__stubdom-xen-pt-patch0005.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-t6-live__mgmt-salt-disp-mgmt-name-collision.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-core-admin__1032-r2.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/proof-QubesOS__qubes-core-admin__protect-backup-restore-tags.md
- context: /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/before-after-02-desktop.png
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/DOCS-ADV-02-1-A/round-4/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: Round 4, part A of 2: pages 01 to 11 (part B judges 12 to 23 in parallel). A first run of round 4 on all 22 pages timed out for all three critics before they answered, so the pages are split. Round 3 blocked with 31 points; RESPONSES-round-3-pages-01-11.md answers the points for these pages, the shared control-flow text and all pages, with the evidence used. The attached proof-*.md files are the proof READMEs these pages cite: use them to check the changed claims instead of searching the tracker. Say whether a change introduced an error, a claim beyond its evidence, or a new problem for a reader, and judge the prose with the D0 checks. Put blocking problems first and answer within about ten minutes.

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
