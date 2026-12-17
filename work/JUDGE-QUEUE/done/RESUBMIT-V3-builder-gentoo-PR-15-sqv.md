# RESUBMIT-V3-builder-gentoo-PR-15-sqv: posted

- time: 2026-12-17T02:22:52Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-builder-gentoo-PR-15-sqv.json
- PR: https://github.com/QubesOS/qubes-builder-gentoo/pull/15
- body sha256: 522503c4e3de463c74e369ae647b1ed17ee9208bc6ad31cde545e7d31440bf2d
- new head: 18fb2085395577d1e2a98b2f2ccc5efd645feba2

pushed signed 18fb20853955 (tree 017814670ccb) and set the body and title

Already done:
- rebuilt 2 signed commit(s) locally, head 18fb2085395577d1e2a98b2f2ccc5efd645feba2, tree 017814670ccb40beff6083983e95e02f91ef5033
- pushed 18fb2085395577d1e2a98b2f2ccc5efd645feba2 to https://github.com/faycalbaklouti/qubes-builder-gentoo.git branch fix/gentoo-digests-gpg-decrypt (lease b5756abc3267641322f100f8f8ea9de3ed593229)
- PATCHed body, title
- logged with log_action.sh: pushed signed 18fb20853955 (tree 017814670ccb) and set the body and title

style-check output:

    INFO title: 55 characters before the tag
    INFO words: 300 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "An attacker on the network path of a Gentoo template build" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 1: "Only users who build a Gentoo template themselves" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S3 agentless_passive: [low] line 1: "are affected" -> name the actor as subject: `qubesd removes the rule`
    WARN T6 self_reference: [high] line 7: "The fix" -> state what changes: `qubesd now refuses X`
    INFO S3 agentless_passive: [low] line 7: "is extracted" -> name the actor as subject: `qubesd removes the rule`
    INFO S3 agentless_passive: [low] line 8: "is updated" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 56: "Written with AI assistance: AI agents found the bug, Claude Opus 5...." -> split after the main clause; one proposition per sentence
    result: 0 failures, 2 warnings
