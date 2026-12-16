# RESUBMIT-V3-core-admin-1029-stubdom-pr: posted

- time: 2026-12-16T22:30:29Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/RESUBMIT-V3-core-admin-1029-stubdom-pr.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/issues/78
- result: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78
- title: rootfs: bridge a vif that appears after boot [sec:mid]
- body sha256: a3dffeeb4bcf1ae8a178bf1c5b56d090b1e66ea130ea40e3aefbf2b5696b0f22
- new head: 3d6d8ac7fd6fbbc1fd54383aed86471b2f506efd

opened https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78 (head 3d6d8ac7fd6f, tree fadc6a4ff72f)

Already done:
- rebuilt 2 signed commit(s) locally, head 3d6d8ac7fd6fbbc1fd54383aed86471b2f506efd, tree fadc6a4ff72fb72b231c229ceb53dda82a6d57ba
- asked GitHub to create the fork faycalbaklouti/qubes-vmm-xen-stubdom-linux
- pushed 3d6d8ac7fd6fbbc1fd54383aed86471b2f506efd to faycalbaklouti/qubes-vmm-xen-stubdom-linux branch fix/vif-hotplug
- opened https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/78
- logged with log_action.sh

style-check output:

    INFO title: 44 characters before the tag
    INFO words: 371 visible words; QubesOS/qubes-vmm-xen-stubdom-linux non-empty merged PRs: median 17, p75 38, p90 54; reference 80 typical, 110 long (information, never a gate)
    INFO S2 heavy_subject: [low] line 1: "Untrusted software in a running HVM that drives the emulated networ..." -> start with a short subject; move the detail after the verb or into its own sentence
    INFO S2 heavy_subject: [low] line 1: "Windows without the Qubes Windows Tools network driver" -> start with a short subject; move the detail after the verb or into its own sentence
    WARN W12 possessive: [high] line 3: "`nic0`'s" -> use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`
    WARN S6 long_sentence: [high] line 73: "Written with AI assistance: Claude Fable 5.1 wrote the two commits ..." -> split after the main clause; one proposition per sentence
    INFO S3 agentless_passive: [low] line 73: "were built" -> name the actor as subject: `qubesd removes the rule`
    result: 0 failures, 2 warnings
