# PERF-855-BEN-draft-pr: held by the orchestrator (16 Dec ~21:2x UTC)

- The draft PR would carry ben-grande's four commits rebased on main (new ids), and our posting step signs every commit it pushes and doesn't sign commits someone else authored, which is the right policy. ben asked on #855 for implementation proposals and for our commits kept separate from his, not for a PR; our posted comment (7785901957) gives him both, with the branch, results and scripts on the proof page. If he asks for a PR, open it against his own branch (ben-grande:cache-devices-xml) with only our commits on top, so nothing of his is re-signed.

# PERF-855-BEN-draft-pr: held

- time: 2026-12-16T21:19:12Z
- tool: post_apply.py
- verdict: /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/verdicts/PERF-855-BEN-draft-pr.json
- kind: new-pr
- target: https://github.com/QubesOS/qubes-core-admin
- title: Device listing with one libvirt pass per listing, on top of #855 [perf:low]
- body sha256: 1328b2d4f64cf50f72cb2adefeba80e503707bbf5c45311e8f9c5c25f59ec856

Reason: commit 49b9e034fce3480e4b908fd5080d08e917a22195 is authored by Ben Grande <ben@invisiblethingslab.com>, not by us; not signing it

Already done:
- nothing

style-check output:

    INFO title: 64 characters before the tag
    INFO words: 218 visible words; QubesOS/qubes-core-admin non-empty merged PRs: median 37, p75 59, p90 116; reference 90 typical, 180 long (information, never a gate)
    WARN W12 possessive: [high] line 1: "Listing dom0's 23 PCI devices reads each node's XML twice." -> keep one; turn the rest into `of` phrases or compounds
    WARN W12 possessive: [high] line 3: "#855's" -> use a compound or `of`: `qubesd's handler` -> `the handler in qubesd`
    INFO S3 agentless_passive: [low] line 5: "isn't cached" -> name the actor as subject: `qubesd removes the rule`
    WARN S6 long_sentence: [high] line 45: "Written with AI assistance: Claude Fable 5.1 wrote the code, the te..." -> split after the main clause; one proposition per sentence
    result: 0 failures, 3 warnings
