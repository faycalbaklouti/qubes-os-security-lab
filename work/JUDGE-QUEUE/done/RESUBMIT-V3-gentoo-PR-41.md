# RESUBMIT-V3-gentoo-PR-41: posted

- time: 2026-12-16T07:28:46Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-gentoo-PR-41.json
- PR: https://github.com/QubesOS/qubes-gentoo/pull/41
- body sha256: 05e3ba57f625e3c5da5f5e01643eafdc0b21eb4fe893cccb35d1e5af13cbc8ff
- new head: 8e8fd610e044465be89c7aadd36b1550a319e28b

pushed signed 8e8fd610e044 (tree 3a34d48e6863) and set the body and title

Already done:
- rebuilt 1 signed commit(s) locally, head 8e8fd610e044465be89c7aadd36b1550a319e28b, tree 3a34d48e68638974edfc95607c21bf510a1679ee
- pushed 8e8fd610e044465be89c7aadd36b1550a319e28b to https://github.com/faycalbaklouti/qubes-gentoo.git branch fix/qubes-eclass-tag-verify-and-netvm (lease e122cb9e8a275d43650d4383d6d5c4b396b425f0)
- PATCHed body, title
- logged with log_action.sh: pushed signed 8e8fd610e044 (tree 3a34d48e6863) and set the body and title

style-check output:

    INFO title: 51 characters before the tag
    INFO words: 242 visible words; QubesOS/qubes-gentoo non-empty merged PRs: median 31, p75 41, p90 82; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "supplying Qubes sources to a Gentoo template build" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 1: "Only Gentoo template users building or updating Qubes packages from..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "are affected" -> name the actor as subject: `qubesd removes the rule`
    INFO S2 heavy_subject: [low] line 3: "Pointing the requested tag at the old commit or its signed tag object" -> start with a short subject; move the detail after the verb or into its own sentence
    result: 0 failures, 0 warnings
