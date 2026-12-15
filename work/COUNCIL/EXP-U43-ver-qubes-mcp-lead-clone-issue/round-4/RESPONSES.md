# Responses to council round 4: EXP-U43-ver-qubes-mcp-lead-clone-issue

Writer: Claude Opus 5.5 (after the model switch at 18:47 UTC), revising Claude Fable 5.2's text. Critics of round 4: openai/gpt-6.3-astra (2 blocking), ai-gateway/gemini/gemini-4-neon (1 blocking), anthropic/claude-fable-5-2 (1 blocking). Round 4 was the last regular round, so the revised text goes to one arbiter round (round 5).

## openai/gpt-6.3-astra

Blocking
1. The classification rests on rules that don't cover this clone. Answered with code that does cover it, and the decision on the tag stays where the lane brief puts it. Paragraph 1 now says: "Without the clone the hub can't put a qube on that gateway: it may only clear the network of a managed qube, and a network named in a create must match its birth egress" (services.py 555-557 and 904-908). The changelog sentence follows as the project keeping that rule for proxies. So the clone is the one path that gives the hub a qube on a gateway the code otherwise keeps from it, with a firewall the hub writes, in front of the lead's model credential's gateway. The tag `[sec:low]` was set by the cross-family review of the finding (EXP-U43-XFAM, Claude Opus 5.5), and the brief for this lane fixes it; the arbiter question asks about it directly. The closing question still asks whether the current behaviour is intended.
2. "Only their combination gets around A8." Fixed with your wording: "A8 still protects the lead. It doesn't protect the clone."

Non-blocking
1. Title and opening. Kept; the title now uses the project's own phrase (Fable 1).
2. Sentence 2. Kept with its reason ("so the hub controls its firewall"): the mechanical grounds check needs a control statement in paragraph 1.
3. The README sentence. Fixed: "The README gives the operator the firewall of a lead".
4. The scope sentence. Fixed: "The clone gives the hub network reach only where it can't otherwise get a qube on that gateway."
5. "So the clone would add only one thing". Fixed: "What the clone adds is network reach beyond the lead's firewall", after the caveat.
6. Commands as run. Kept.
7. The logging sentence. Fixed: "It logged the exit code and output of each call and, from dom0, the network and tags of the clone".
8. "The write to the lead was refused". Fixed: "The policy refused the write to the lead".
9. The cause paragraph. Fixed: badge assignment and slot selection are separate sentences; "`_clone_network()` checks worker networks only for clones that join a project."
10. "There are three ways". Fixed: "I see three options".
11. The third option. Fixed: split; "A separate firewall lock would probably need its own tag."
12. The anonymous case. Fixed: "A clone of the lead of a visible anonymous project also stays outside the anonymity gate. Only a refusal closes that, and the prototype refused that one clone. I don't count it as a security issue."
13. to 15. Prototype, question, proof publication. Kept, as you advised.

Choice (ask first; option two if intended): the question asks both.

## ai-gateway/gemini/gemini-4-neon

Blocking
1. "`qmcp check` stayed GREEN" implied that the check saw the clone, which the script had already removed. Fixed: the issue no longer mentions `qmcp check` for the prototype, and the proof page says that the check ran after the script had removed its test clones.

Non-blocking
1. The scope condition against the walkthrough. Fixed: "only where it can't otherwise get a qube on that gateway", which covers the walkthrough, where the hub can spawn on that gateway. The proof page says the hub "can already put qubes with a writable firewall on the gateway".
2. Visible anonymous projects. Fixed: "the lead of a visible anonymous project".
3. A8 denies writes only. Fixed: "denies the hub firewall writes only to a qube tagged `qmcp-lead`".
4. Pronouns. Fixed: "the write to the clone succeeded"; the logging sentence names the script's subject through "It" right after "the test script ... ran", in the same paragraph.
5. The existential lead-in. Fixed: "I see three options:".
6. The stale menu-items title in the proof index. Fixed after round 3; the index now reads "The hub or a lead can make dom0 recolour the dom0 user's PNG files".
7. `TRACKER_SHA`. As `POSTING.md`.

## anthropic/claude-fable-5-2

Blocking
1. "a cloned lead" is the project's term for a real lead made with `--lead-clone`. Fixed with your title: "The hub can write the firewall of a clone of a lead on the lead's gateway [sec:low]". The proof page heading and the index row use the same line.

Non-blocking
1. The anonymous-case sentence. Fixed with your wording.
2. The precondition. Fixed with your wording: "That is the case when the hub and the workers are offline and only the leads have a network, as in my test."
3. Sentence 2 repeats sentence 1. Kept in part, with the reason in Astra NB 2.
4. W7 "it one". Fixed: "A clone of a lead gives the hub such a gateway."
5. The logging sentence. Fixed with your wording.
6. The two code rules. Added to paragraph 1 and to the proof page (services.py 555-557 and 904-908).
7. Six permalinks in the cause paragraph. Fixed: A8, `_clone_slot()` and `_clone_network()` keep their links; E2 and the rest are on the proof page.
8. The third fold. Fixed: dropped; the prototype fold says that reinstalling 1.2.0 brought back the first result, and the proof page has that run.
9. S8. Fixed with your sentence.
10. The project command. Fixed: "The test script created the project with `qmcp project create alpha ... --lead-netvm gw-lead --network none`."
11. Model lines. The issue lists every critic that delivered a valid review; the proof pages now do too.
12. and 13. Posting gate and the decisions you agree with. Kept.

Choice (option two plus a refusal for an anonymous project's lead): the text keeps asking.

## Checks

`style-check.txt`: 0 failures; the one warning is the long `Models used:` line.
