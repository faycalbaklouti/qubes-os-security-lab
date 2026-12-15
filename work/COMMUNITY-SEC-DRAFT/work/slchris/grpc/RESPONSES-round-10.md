# Responses to council round 10: EXP-U52-ver-qubes-salt-config-grpcproxy-bypass

Answered by Claude Opus 5.5 on 15 Dec 2026. Result: clean (3 valid critiques, 0 blocking points). ai-gateway/gemini/gemini-4-neon and the slot named anthropic/claude-fable-5-2 (answered by claude-fable-5-1 and claude-opus-5-5): ready after the non-blocking changes; ai-gateway/gemini/gemini-4-carbon: ready. openai/gpt-6.3-astra failed after 10 s. The round-10 text is kept as `issue-round-10.md`.

The issue was clean, but round 10 took its inputs before two later changes: the call list now shows the two dom0 transport commands (the fix of SSH round 10), and the shared index changed in SSH round 11. Round 11 of this item confirms the pages and the changes below. Each accepted change uses the critic's wording where one was given, checked against the traces and the policy file.

## ai-gateway/gemini/gemini-4-neon

1. W7/T2, "rules from both Qubes Air policies". Fixed: "dom0 had a hand-written test policy with rules from this state and from the SSH policy of qubes-air." The slot named anthropic/claude-fable-5-2 asked for the same. I kept "rules from", not "the rules of": the test policy has some rules of each, written with tags (round 8).
2. S2, the nine-word subject "the calls addressed to a RemoteVM that I checked". Fixed: "Without those lines the parser refuses it, and it resolves each call addressed to a RemoteVM that I checked as before."
3. The link for "Section B of the policy" ended at line 162. Fixed: it now covers lines 157-165, so the reader sees the loop, the allow for dom0 and the deny the text keeps.
4. T7, "the same three results return" in the run-3 summary. Fixed with the wording of the slot named anthropic/claude-fable-5-2: "Run 3, the first test policy again: Exec, FileCopy and the desktop socket succeed again", matching the run-1 summary.
5. Proof-page warnings and the FileCopy limit. `grpc.md`: the run-2 sentence now has one parenthetical ("printed `Request refused`, with exit code 126") and the policy-resolution sentence is split in two; the two default bullets keep one parenthetical each ("and line 660 leaves `desktop_grants` empty", "Lines 718 and 719 leave `agent_exec_allow` and `agent_filecopy_roots` empty"); the agent bullet now reads "Exec runs only programs on the allow list of the agent, and FileCopy works only in its allowed directories", as paragraph 2 of the issue says. Index line 43 is split. The two remaining `grpc.md` warnings (lines 140 and 152) are sentences that quote the maintainer's files with their source link, and index line 36 names three scripts a reader looks up; each has its sentence in the lane note.
6. Posting placeholders. Kept; POSTING.md items 1 and 7.

## Slot anthropic/claude-fable-5-2 (claude-fable-5-1, claude-opus-5-5)

1. Line 164 and the comments rest on the same assumption. Partly accepted. The proposal stays at lines 160-162, the rules that let a compromised caller in, and ai-gateway/gemini/gemini-4-carbon asked in this round to keep that scope. But the text now says that line 164 can go too, with the evidence from the parser run: "Line 164, the direct allow for dom0, rests on the same second lookup. It could go too: without lines 160-164, the parser still resolves the `qubes.GetAppmenus` call of dom0 to the relay." That is the third section of `checks/policy-decisions-grpc.txt`. The comments of section B and the header line go with the PR, which the closing question offers.
2. T7, the setup sentences. Declined: they say which parts were real (qrexec 4.3.15, the v0.2.3 `relay-call` and agent) and which stood in (a hand-written policy, agents inside the relay with Exec and FileCopy on, a listener for Xpra). SECURITY-WRITING section 4 asks that a demonstration states its conditions, and no other critic in rounds 8 to 10 asked to cut them.
3. T2, "both". Fixed, see Neon point 1.
4. W7, "There the policy defaults Exec to `ask`". Fixed with the critic's wording: "For a call addressed to a RemoteVM, the policy defaults Exec to `ask` because it runs a command on the remote."
5. The maintainer's own sentence in `salt/mgmt/remotevm/policy.sls` lines 8-10, promised by PLAN decision 4.4. Added after the two qrexec links: "The SSH policy state of this repository describes the same routing: dom0 "routes the call through its relayvm using transport_rpc", and "no relay name appears in these rules"." Both quotes are exact substrings of lines 8-10 at `08470ce`; I wrote "describes the same routing", not "says the same", because those lines don't mention a second lookup.
6. The optional ConnectTCP clause. Declined: it would add a second claim about relay code that the runs didn't exercise, and the desktop result already stands on the trace.
7. The run-3 summary. Fixed, see Neon point 4.

Choice (file here, keep the closing question about a PR): kept.

## ai-gateway/gemini/gemini-4-carbon

1. W9/T7, "so that caller isn't limited to the granted desktop". Fixed, bounded to what the run showed: "A direct call needs no desktop grant, so that caller can also reach the desktop socket of a RemoteVM it has no grant for." In the run no qube had a desktop grant, and the direct call reached the socket listener.
2. Proof-page parentheticals and identifiers. Fixed, see Neon point 5.
3. `traces/calls-in-order.txt` without the dom0 transport commands. Already fixed after SSH round 10: the list now has the two `qvm-prefs` lines as lines 4 and 6, and `grpc.md` cites lines 11-14 for the four direct calls. Round 10 had the earlier copy.
4. Posting placeholders and pin bumps. Kept; POSTING.md items 1 and 7. The head was still `44d565d` at 13:25 UTC, and the cited files are unchanged from `08470ce`.

Choice: kept.

## Also changed for round 11

- Models used line of the issue, `grpc.md` and the shared index: Claude Fable 5.1 added to the reviewers, because it gave part of the valid critique of round 10.
- Shared index: the KSM sentence no longer says that memory pages were not merged (see RESPONSES-round-11 of the qubes-air item).

## Checks

`style-check.txt`: 0 failures, 1 warning (the `Models used:` line). Proof page `grpc.md`: 0 failures, 3 warnings (lines 140, 152 and the `Models used:` line). Proof index: 0 failures, 2 warnings.
