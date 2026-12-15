# Responses to council round 12: EXP-U52-ver-qubes-air-sshproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (2 valid critiques, 0 blocking points). openai/gpt-6.3-astra and ai-gateway/gemini/gemini-4-neon: ready after the non-blocking changes. ai-gateway/gemini/gemini-4-carbon timed out after 900 s. The round-12 text is kept as `issue-round-12.md`.

The round was clean, but the text goes to one more round for three reasons. Two of them are sentences I wrote for round 12, and the third came from the sister report. First, two subjects of eight words or more (D0 S2), which both critics named and which the checker printed as INFO prompts that I hadn't read. Second, in round 11 of the qubes-salt-config item, ai-gateway/gemini/gemini-4-neon showed that `salt/mgmt/remotevm/policy.sls` is not an SSH policy. It writes `/etc/qubes/policy.d/30-remotevm.policy` with one rule per service and RemoteVM target, and it names no transport service (lines 30-53 at `08470ce`). When the header of `grpc-policy.sls` says "the SSHProxy policy (30-*)" (line 9) and "the SSHProxy denies" (line 93), it means `30-qubes-air.policy` of qubes-air. This issue called `policy.sls` "the SSH policy" too, and so did `ssh.md`. Both now say "the RemoteVM policy". The claim itself holds: that file has no rule for the relay.

## openai/gpt-6.3-astra

1. S2/S3/T7, "Only installs that have this policy file in dom0 and the SSH transport service on the relay are affected." Fixed with the critic's sentence: "The affected setup uses this policy in dom0 and the SSH transport service on the relay." The subject is now three words, the verb is active, and "only" is gone. The test policy in the live run had the same rules in another file, so "only installs that have this file" didn't hold.
2. T2/T3, a new paragraph at "I tested this on Qubes OS 4.3.2". Declined, as in round 10 (point 4 of ai-gateway/gemini/gemini-4-neon) and round 11. D4.1 puts what was shown among the security grounds, and the checker looks for all four grounds in the first paragraph (`check_sec` reads only the first block of an issue). Split there, the first paragraph has no "shown" ground and the checker fails.
3. T3/D1.5, "For Exec addressed to the RemoteVM, the policy asks for confirmation." after the expected result. Deleted. The first paragraph says it already: "allows the direct call but requires confirmation for Exec addressed to the RemoteVM".
4. W7/S6, the parser sentence. Fixed with the critic's two sentences: "Without line 68, the parser refuses both direct calls. The decisions for calls addressed to `remote-dev1` stay the same." `checks/policy-decisions-ssh.txt` shows both: with and without line 68, Ping addressed to `remote-dev1` is allowed, Exec asks and `qubes.VMRootShell` is denied by line 58. The three single decisions stay on the proof page, which prints that file. I moved the following sentence, "Both direct calls then match the deny on line 71 of the original file.", up by one, so that "then" stays next to "Without line 68". The sentence itself is unchanged.
5. S2/T3, "The comments on the second lookup and note `[C1]` would need correcting. So would the two design documents ...". Fixed: "The comments and note `[C1]` need correcting. So do the two design documents that cite line 68, ...". I took the critic's subject but kept two sentences. The critic's one-sentence form ("..., as do the two design documents ...") put three code names in one sentence, and the checker gave a W11 `[high]` warning on it. "need" replaces "would need" because the comments are wrong now, whatever happens to line 68. The line-70 sentence keeps "would need rewording", because that comment becomes wrong only once line 68 is gone.
6. Title, priority and format. Kept.
7. Evidence and omissions. Kept.
8. References and disclosure. Kept; POSTING.md items 1, 2 and 7.

Choice (two linked issues, the SSH issue asking whether the transport stays): kept.

## ai-gateway/gemini/gemini-4-neon

1. S2/S3/W7, the affected-install sentence. Fixed, see Astra point 1. The critic suggested a pronoun subject. I took Astra's full sentence instead, because its "this policy" links back to the file named two sentences earlier and gives the same short, active subject.
2. Splitting the opening paragraph. Declined, see Astra point 2.
3. T2/S2, the comment and document sentences after the tagging sentences. Fixed. They now form their own paragraph between the parser results and the question, and the subject is short (Astra point 5). They come in the same order as before.
4. Posting gate. Kept; POSTING.md items 1, 2 and 7.

Choice: kept.

## Also changed for round 13

- Issue and `ssh.md`: "the SSH policy" for `policy.sls` is now "the RemoteVM policy" (see above). The qubes-salt-config issue and `grpc.md` get the same fix.
- Shared index, roles table: "which the test switched to SSH for one Ping call in each run". Each run has two Ping calls addressed to `remote-dev1`, one over gRPC and one over SSH, so "the Ping call of each run" was imprecise. ai-gateway/gemini/gemini-4-neon pointed this out in round 11 of the qubes-salt-config item.
- Not changed: of the two INFO prompts on `ssh.md`, the one on line 121 is on a sentence that rounds 8 to 12 reviewed unchanged, and I re-read it. The one on line 139 is the six-word subject "The RemoteVM policy that qubes-salt-config installs"; the detector seems to count the hyphenated name as several words. The one prompt on line 1 of the issue is a false positive: the detector reads the linked Chinese quotation as part of the subject, and the subject is "Its header".

## Checks

`style-check.txt`: 0 failures, 2 warnings (the title prefix, kept by repository convention, and the `Models used:` line). Proof page `ssh.md`: 0 failures, 1 warning (the `Models used:` line). Proof index: 0 failures, 2 warnings (line 36, and the `Models used:` line). Leftover scan of the three proof folders: 0.
