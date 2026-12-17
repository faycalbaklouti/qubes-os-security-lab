You are a strict, independent reviewer for faycalbaklouti/qubes-os-security-lab. Judge a patch (diff and commit message) meant for the repository the way that repository's maintainers would before it reaches them. Round 1. Another model wrote it; don't assume it is right.

Read every file listed here before you answer:
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/README.md
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/gnt_victim.py
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/gnt_peer.py
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/synth-trial.sh
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/synth-batch.sh
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/net-trial.sh
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/setup.sh
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/cleanup.sh
- artifact: /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/check_warns.py
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/prose/PRS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/prose/ISSUES.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/prose/DOCS.md
- maintainers' norms for this repository (from its own code, history, PRs and reviews): /srv/lanes/council/REV-1438-MARMAREK-TEST-20261217-REPRO/round-1/inputs/prose/SECURITY-WRITING.md
- the skills /root/.omo/agent/skills/qubes-code-quality/SKILL.md and /root/.omo/agent/skills/qubes-description-quality/SKILL.md, and the AGENTS.md rules in your context

The author asks: These files are not a patch for this repository. They are the standalone reproducer that our proof page (README.md, also an artifact) publishes and that a reply to the QubesOS/qubes-linux-kernel maintainer links; he may use them as the starting point for an integration test. Review them as code, the way a careful kernel and Qubes maintainer would before relying on the numbers: 1) Do the scripts do what README.md says (the victim frees grants the peer still maps, the free starts 20 ms before the predicted deferred_timer expiry read from the timer_start trace event, the peer unmaps 0.2 ms after it, dom0 caps the victim with xl sched-credit2)? 2) Could anything make the comparison between the kernels unfair, or produce a false positive or a false negative (different settings per kernel, counting warnings other than the gnttab_handle_deferred one, probes or tracing that change the timing in only one arm, a run that silently did no work)? 3) Does check_warns.py count what README.md claims? 4) What would break or be left behind when someone else runs them (cleanup, raised limits, error handling)? 5) Is anything in README.md's description of the scripts or of the results wrong or overstated? Block only on points that change a result or a claim; everything else is non-blocking.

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
