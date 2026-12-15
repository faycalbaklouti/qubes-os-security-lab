# RESUBMIT-CODE-anaconda-addon: lane notes

Lane host aws2 (boot_id f5499e3c-8777-430a-b19c-e05bdad32330), lab host aws (boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725).
Session model: anthropic/claude-fable-5-2 (PI_PROVIDER=anthropic, PI_MODEL=claude-fable-5-2), started 2026-12-14T21:39:10Z.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council, qubes-maintainer-review 2026-12-14T21:42:28Z
guide read: qubes-anaconda-addon (references/repos/qubes-anaconda-addon.md, families/installer.md) 2026-12-14T21:42:28Z
lane rules read: PROOF-RULES.md, REVIEW-RULES.md, EXP-RULES.md 2026-12-14T21:42:28Z

## Duplicate check (2026-12-14T21:42:28Z)

- tracker docs/submissions.md: one row for this repository, QubesOS/qubes-anaconda-addon#30 (PR, sec:mid, updated 2026-12-14 04:37).
- JUDGE-QUEUE: R2-anaconda-addon-30-reply (done 12 Dec 23:55 UTC, the parentheses answer in the review thread). No pr-revision, pr-keep or pr-body-edit item for #30 in items/, claimed/, done/ or held/.
- Lane dirs on the lab host: RESUBMIT-CODE-anaconda covers QubesOS/qubes-anaconda#42 and #43 only; no lane dir for this PR existed before this one.
- So this lane is the only one preparing a revision or keep item for #30.

## Model routes in this session

- Until about 22:20 UTC: anthropic/claude-fable-5-2. It read the PR, the code, the history and the records, decided to keep the code, and wrote the fix line again from main (edit call on the scratch branch fable/usb-keyboard-choice): the file came out byte-identical to the PR head (sha256 b47816b7a87e1bd7aeee0c43a06ea3c26a5d11c281f96fe2e9d8883bc9a7e12b).
- Then ai-gateway-anthropic/claude-fable-5-2 (same model, gateway route): ran style-check --kind commit-msg and --kind shape (logs/).
- From 2026-12-14T22:09:47Z: anthropic/claude-opus-5-5 (refusal/failure fallback after both Fable routes failed). No new code is written after this point; the files of this lane written from here on (DECISION.md, FACTS.md, push.md, bundle, queue item, SUMMARY.md) are Opus 5.5's. Skills and the repository guide are still in the session context (no compaction happened); skills loaded line stands.
- That run ended before it wrote DECISION.md or any file on the lab host (the aws lane dir held only an empty PR-30/).

## Session 3 (2026-12-15, Claude Opus 5.5)

Host correction: this lane host is aws4, not aws2. `cat /proc/sys/kernel/random/boot_id` here gives f5499e3c-8777-430a-b19c-e05bdad32330 (hostname <lab-host>, 32 vCPU), the same as `ssh aws4`; `ssh aws2` answers e8ad5338-df7d-4ce8-b79d-67546ebeb636 (qubes-lab-aws2, 16 vCPU). The first line of this file has the right boot_id under the wrong alias. Lab host aws: 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725.

Model: anthropic/claude-opus-5-5 (PI_MODEL claude-opus-5-5, session 01a27949, started 2026-12-15T10:40:11Z). The writer gate moved the lane from Fable 5.2 to Opus 5.5 (family.note, 10:40:10Z) under the 15 Dec rule while Fable 5.2 access is constrained.
Attempt 2 (Claude Fable 5.1, 09:56-10:08 UTC) re-read files and ended after 20 turns of provider errors (503 "bedrock is currently unavailable"); it wrote nothing.
Resume check (10:41 UTC): no VM, qube, lock or monitor of this lane on aws3, aws4, e2e1, perf2bm or perf3bm. The qemu process qubes-rca42fb-pr42-first on aws3 belongs to RESUBMIT-CODE-anaconda (qubes-anaconda#42), not to this lane.

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894, qubes-maintainer-review cac13d2e 2026-12-15T10:56:40Z
guide read: qubes-anaconda-addon (references/repos/qubes-anaconda-addon.md 6bdc722c, families/installer.md 2aa0367e) 2026-12-15T10:50:00Z
also read: DUP-999-ROOTCAUSE/INSTRUCTIONS.md, JUDGE-QUEUE/README.md, OPS-RESUBMIT-APPLY/README.md, lane rules REVIEW-RULES.md and PROOF-RULES.md.

Duplicate check (10:45 UTC): docs/submissions.md lists only QubesOS/qubes-anaconda-addon#30 and QubesOS/qubes-issues#11408 for this topic. JUDGE-QUEUE holds only R2-anaconda-addon-30-reply (done 12 Dec 23:55 UTC); no pr-revision, pr-keep or pr-body-edit item for #30 in items/, claimed/, done/ or held/. COUNCIL has no earlier round for this PR. GitHub snapshot taken 09:56:31Z: PR open, head 10761f1d, no issue comments, no maintainer review.

State checks (no GitHub API used): `git fetch` shows main still d19b7de and refs/pull/30/head still 10761f1d. GitLab pipeline 3190551200 (pr-30, merge commit 52cb49a8 of 10761f1d into d19b7de): sources, build, install and repro for host-fc41 all success, 12 Dec 21:18 UTC.

Duplication counts (C3.7), gui/spokes/qubes_os.py:
- `self.qubes_data.allow_usb_keyboard =`: 0 places on base, 1 on head (the missing save line)
- `choice_allow_usb_keyboard.get_selected()`: 0 on base, 1 on head
- `self.qubes_data.allow_usb_mouse =`: 1 on base, 1 on head
No other place in gui/ writes the option; tui/ writes every boolean option through one loop over `bool_options` and shows no keyboard box.

Review triage (C3.8): no findings to triage before the shape round (no maintainer review; ryrona2's parentheses question was answered on 12 Dec and closed with "Okay."). shortstat against main: 1 file changed, 3 insertions(+), before and after (no change).

Internal stub harness (tmp/harness/test_qubes_os_spoke.py, not part of the PR; the repository has no test suite): base d19b7de 3 failed 4 passed, head 10761f1d 7 passed, head with the patch reversed 3 failed 4 passed (logs in PR-30/logs/harness-three-arms.txt).
