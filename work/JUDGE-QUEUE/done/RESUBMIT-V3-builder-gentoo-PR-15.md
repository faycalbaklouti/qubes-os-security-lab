# RESUBMIT-V3-builder-gentoo-PR-15: posted

- time: 2026-12-16T09:11:15Z
- tool: resubmit_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-builder-gentoo-PR-15.json
- PR: https://github.com/QubesOS/qubes-builder-gentoo/pull/15
- body sha256: cd48c4e583f89c25999e573a3a498b9e1cd9f313faf321bfe20866ecf5c2df1b
- reply sha256: 82e0ae7072b6a7300141298796e285cb2ff08bded3417a8ad9b900913f503382
- new head: b5756abc3267641322f100f8f8ea9de3ed593229
- reply comment: https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7765178269

pushed signed b5756abc3267 (tree b6937a1adf93) and set the body and title; posted the reply https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7765178269

Already done:
- rebuilt 1 signed commit(s) locally, head b5756abc3267641322f100f8f8ea9de3ed593229, tree b6937a1adf93d5292b611e054cf9538627e04ef4
- pushed b5756abc3267641322f100f8f8ea9de3ed593229 to https://github.com/faycalbaklouti/qubes-builder-gentoo.git branch fix/gentoo-digests-gpg-decrypt (lease 5c2610a7e874e20bcc5ab2759721cc1f8283ed2c)
- PATCHed body, title
- logged with log_action.sh: pushed signed b5756abc3267 (tree b6937a1adf93) and set the body and title
- posted the reply as https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7765178269
- logged with log_action.sh: posted the reply https://github.com/QubesOS/qubes-builder-gentoo/pull/15#issuecomment-7765178269

style-check output:

    INFO title: 57 characters before the tag
    INFO words: 275 visible words; the project (no repository data) non-empty merged PRs: median 15, p75 34, p90 66; reference 70 typical, 100 long (information, never a gate)
    INFO S3 agentless_passive: [low] line 3: "is extracted" -> name the actor as subject: `qubesd removes the rule`
    WARN W12 possessive: [high] line 3: "The check works where root's GnuPG home exists before the build, or..." -> keep one; turn the rest into `of` phrases or compounds
    WARN W11 identifier_density: [high] line 7: "A mirror set in `GENTOO_DISTFILES` must now serve the `.asc` instea..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 2 warnings

style-check output (reply):

    INFO words: 81 visible words; replies maintainers approved: median 13 words (information, never a gate)
    WARN W11 identifier_density: [high] line 1: "I left `sqv` out because it needs current Gentoo keys in `keys/` an..." -> name the behaviour in words; keep one identifier
    result: 0 failures, 1 warnings
