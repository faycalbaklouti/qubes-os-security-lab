# RESUBMIT-V3-core-admin-1029-vmm-xen-pr: posted

- time: 2026-12-16T22:39:29Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-1029-vmm-xen-pr.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-vmm-xen/issues/231
- result: https://github.com/QubesOS/qubes-vmm-xen/pull/231
- title: Add and remove the stubdomain's vif on NIC hotplug [sec:mid]
- body sha256: 74d517e1cb9268de83383dda6642f0e830fe9ce78a7662b3528c223cae73fa09
- new head: 13c2c99c3a13186b1ae765d3aad5c34582b09754

opened https://github.com/QubesOS/qubes-vmm-xen/pull/231 (head 13c2c99c3a13, tree 6f8017498923)

Already done:
- rebuilt 1 signed commit(s) locally, head 13c2c99c3a13186b1ae765d3aad5c34582b09754, tree 6f8017498923c7ababc38affc114d85e1a261e3a
- pushed 13c2c99c3a13186b1ae765d3aad5c34582b09754 to faycalbaklouti/qubes-vmm-xen branch fix/stubdom-nic-hotplug
- opened https://github.com/QubesOS/qubes-vmm-xen/pull/231
- logged with log_action.sh

style-check output:

    INFO title: 50 characters before the tag
    INFO words: 368 visible words; QubesOS/qubes-vmm-xen non-empty merged PRs: median 14, p75 27, p90 46; reference 60 typical, 100 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Untrusted software in a running HVM using the emulated network card" -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 1: "a change meant to cut the qube off or to route it through sys-whoni..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 1: "Windows without the Qubes Windows Tools network driver" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W12 possessive: [high] line 3: "libxl creates the stubdomain's vif, which carries the emulated NIC'..." -> keep one; turn the rest into `of` phrases or compounds
    INFO W7 unclear_anaphora: [low] line 5: "This" -> repeat the noun: `this check`, `the timer`
    INFO S3 agentless_passive: [low] line 7: "is removed" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 76: "Written with AI assistance: Claude Fable 5.1 wrote the patch and th..." -> split after the main clause; one proposition per sentence
    INFO S3 agentless_passive: [low] line 76: "were built" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 2 warnings
