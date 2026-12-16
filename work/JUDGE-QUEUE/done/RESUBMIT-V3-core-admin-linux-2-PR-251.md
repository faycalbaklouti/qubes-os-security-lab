# RESUBMIT-V3-core-admin-linux-2-PR-251: posted

- time: 2026-12-16T07:27:02Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-linux-2-PR-251.json
- PR: https://github.com/QubesOS/qubes-core-admin-linux/pull/251
- body sha256: 34ef2a436abfe648b9c751fd5744a8064ab2a5e65d1cf6194fce464c49469d16
- new head: d3fa16b483e8f086794d72ca30ed4c51a2363122

pushed signed d3fa16b483e8 (tree 5ba87bf29a6b) and set the body

Already done:
- rebuilt 1 signed commit(s) locally, head d3fa16b483e8f086794d72ca30ed4c51a2363122, tree 5ba87bf29a6b247b952da9ad8ce27f3449c25af9
- pushed d3fa16b483e8f086794d72ca30ed4c51a2363122 to https://github.com/faycalbaklouti/qubes-core-admin-linux.git branch fix/pciback-repeated-hide-pci (lease f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f)
- PATCHed body
- logged with log_action.sh: pushed signed d3fa16b483e8 (tree 5ba87bf29a6b) and set the body

style-check output:

    INFO title: 49 characters before the tag
    WARN lead: the first sentence names code: 'When `rd.qubes.hide_pci` appears more than once on the kernel command '
    INFO words: 162 visible words; QubesOS/qubes-core-admin-linux non-empty merged PRs: median 19, p75 37, p90 61; reference 70 typical, 100 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 1: "is hidden" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "are still skipped" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 3: "is now skipped" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 47: "Written with AI assistance: AI models found the bug, wrote the patc..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
