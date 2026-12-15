# Responses to council round 11: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: blocking (3 valid critiques, 2 blocking points). openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon each raised the same blocking point; ai-gateway/gemini/gemini-4-carbon: ready after the non-blocking changes. The round-11 text is kept as `issue-round-11.md`.

The blocking point is right. The proof page limited the affected installs to "RemoteVMs on the SSH transport", but the issue and run 1 show that a direct call names the SSH transport service itself and doesn't use the transport setting of the RemoteVM: `remote-dev1` was back on `qubesair.GrpcProxy` when its direct Exec reached the stub (calls-in-order lines 6 and 17). What a direct call needs is the policy file in dom0 and the SSH transport service on a qube tagged `relay`. That service lives on the relay: the comment on line 2 of `relay/transport/qubesair.SSHProxy` says it is deployed in the relay's `/etc/qubes-rpc/`, and the qubes-salt-config remotevm README lists "install the `qubesair.SSHProxy` transport service" for the relay. Issue and proof page now say the same.

## Blocking point (openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon)

1. T7/D6 row 9, the affected configuration. Fixed in both places with the same wording. Issue: "Only installs that have this policy file in dom0 and the SSH transport service on the relay are affected." Proof page, Who is affected: "Installs that have this policy file in `/etc/qubes/policy.d` and the SSH transport service on the relay. A direct call names that service itself, so the transport setting of the RemoteVM plays no part." The bullets below it are unchanged: the init script installs the file, `create-remotevm.sh` defaults RemoteVMs to the SSH transport, and the readme points to qubes-salt-config, whose SSH policy has no direct rule.

## openai/gpt-6.3-astra, non-blocking

1. W1/T7, "bypass RemoteVM policy" in the title. Fixed with the critic's word: "Security: a remote-work qube can bypass local RemoteVM policy via the relay SSH service [sec:low]". A remote Qubes host still applies its own policy, so "local" says which policy is skipped. Prefix and tag kept. The gRPC companion title is unchanged: its first sentence names the dom0 prompt, and its remote side is an agent with its own service list.
2. T1-T3, moving the quotation of line 22 out of the opening. Declined: the quotation is the project's own statement of the boundary (D4.1), and ai-gateway/gemini/gemini-4-carbon asked in this round to keep it with its gloss in the opening.
3. S6/T3, "The relay qube, `relay`, carried the `relay` tag." Fixed with the critic's wording: "The qube `relay` had the `relay` tag." The sentence before it now reads "`work` had the `remote-work` tag." to match.
4. W7/S6, "It named a different RemoteVM, ...". Fixed: "The second direct call named a different RemoteVM and `qubes.VMRootShell`, and it reached the stub too. The test policy had no allow rule for calls addressed to that RemoteVM." The second sentence keeps the fact that the round-5 fix added: no rule of runs 1 and 3 has `remote-dev2` as target, and the deny for `@tag:remote-zone` doesn't match it (fold 1, test policy). ai-gateway/gemini/gemini-4-carbon and style-check flagged the old pronoun too.
5. S3/T3, "The file describes the second lookup in the comments on lines 31-33 and 62-65 and in note `[C1]`, and those would need correcting." Fixed: "The comments on the second lookup and note `[C1]` would need correcting." The links stay in the paragraph before it. ai-gateway/gemini/gemini-4-carbon asked for the same.
6. Evidence placement and scope. Kept as it is.
7. Two reports with a cross-reference. Kept.
8. Disclosure and publication. Kept; POSTING.md items 1, 2 and 7.

## ai-gateway/gemini/gemini-4-neon, non-blocking

1. T2/W7, "For the Ping call addressed to it" before Ping is introduced. Fixed: "For a Ping call addressed to it, ...".
2. T7, the proof-page heading "Documents that cite line 68". Fixed: "Design documents that cite line 68", matching the issue.
3. W7/W9, "not the file itself" and "of this file". Fixed in that paragraph: "dom0 used a hand-written test policy, not the policy file itself. The test policy had sections A and B of the policy file, ...". The opening keeps "this policy file", two sentences after it names the file.
4. D6 row 9, unlinked "line 71" and "line 70". Fixed: both now link to commit `0fc61e9`, lines 71 and 70. The proof page now says "and the comment on line 70 says it is for any other source", with the link; line 70 reads 其它任何来源想调用 transport 一律拒绝 (any other source that wants to call the transport is refused).
5. T7, "The SSH calls of the test, in order." and the index row. Fixed: the fold now says "The SSH part of the test, in order: three calls in `work`, and two commands in dom0 that switched the transport of `remote-dev1` for the Ping call." The roles table of the index says the test switched the transport "for the Ping call of each run": `run_probes` runs once per run, with both `qvm-prefs` lines.
6. Posting gate. Kept; POSTING.md items 1, 2 and 7.

## ai-gateway/gemini/gemini-4-carbon, non-blocking

1. T7, the fold-1 introduction. Fixed, see Neon point 5.
2. W7, the competing antecedent. Fixed, see Astra point 4.
3. T3/D1.5, the repeated citations in paragraphs 4 and 5. Fixed, see Astra point 5.
4. T3/W7, two sentences that start with "The test policy". Declined: the first of them ends with a clause about the deny on line 71, so "It" would be ambiguous, and the repeated noun replaced an unclear "It" in round 7.
5. W11/S6/W9 on index lines 36 and 43. Line 43 is fixed: "A line that starts with `work$` is a command run in `work`. A line that starts with `dom0$` is one run in dom0." Line 36 is kept with its reason in the lane note: it names the three transport scripts that a reader looks up in qubes-air.
6. Decision and trade-off audit. Kept.
7. Posting substitution and the model line. The Models used line of this issue and of `ssh.md` stays: in no round of this item did Claude Fable 5.1 give a valid critique (round 10: that slot failed). Claude Fable 5.1 did give one for the qubes-salt-config item (round 10), so the shared index and that report name it.

## Also changed for round 12, by my own check

- Shared index: "KSM was off (`ksm_run=0`), so memory pages were not merged." claimed more than the log line `ksm=bare metal, KSM off (ksm_run=0)` shows, because `ksm_run=0` stops merging but doesn't undo earlier merges. Now: "KSM was off (`ksm_run=0`), and no claim on these pages depends on memory or timing." This is the wording the qubes-mcp index has used since 15 Dec, 10:05 UTC.

## Checks

`style-check.txt`: 0 failures, 2 warnings (the title prefix, kept by repository convention, and the `Models used:` line). Proof page `ssh.md`: 0 failures, 1 warning (the `Models used:` line). Proof index: 0 failures, 2 warnings (line 36, and the `Models used:` line). Leftover scan of the three proof folders: 0.
