# FINDINGS-EXP-U59 round 3 (prose, last round): responses (author anthropic/claude-opus-5-5)

Critic of both passes: openai/gpt-6.3-astra. RESULT: clean, 0 open reader points. Input: docs-prose.patch, sha256 `cece5d18c7f7b397a584fe2fc44741a6f00e4c37888b82e26a899959d297be4e` (the four prose pages). The four pages in docs.patch are this input byte for byte; nothing was edited after this round.

## Cuts (30): all rejected

The reader restated the lead in all three rounds, so no cut is needed for clarity, and taking any would leave shipped bytes unreviewed, because this is the last round. The cuts fall into three groups:

- Cuts that would make a claim wrong or vaguer. "Both cases here have a lower rating" and "This case has a lower rating" lose what the sentence says: the kind is `bug`, below the maintainers' `security` label. "Its minimal-template firewall test was inconclusive" drops "traffic": the services part of that test was conclusive. "Tests ran ... with KSM off because restart counts depend on timing" turns the cause around, as in rounds 1 and 2. "The drop-in starts the uplink" is wrong: systemd starts the uplink, and the drop-in orders and conditions it (rejected in round 2 too).
- Cuts that remove a required statement. "Its results stand." and "and its results stand" (audit notes page and uplink record): the brief requires the pages to say that the second run's verdict wins; rejected in rounds 1 and 2 for the same reason. "So the lockdown needs a working `nft`.": the sentence carries the mechanism of the finding.
- Rewordings with the same content: "No workstation traffic reached the network" (the shipped "Workstation traffic reached the network in no run" says the same, in the packet sense the counts use: no packet with a workstation source address reached the uplink in any run, and workstation data left only inside the gateway's own Tor connections), the upstream-requests sentence, the drop-in sentence, the bullet label, the IPv6 fix sentence, the forward-chain sentence, the "Not covered" item, the excerpt caption, the service-states sentence, the net-qube sentence, the counting sentence, the two "A repeat of these tests" items, the inventory sentence, the file-name table sentence, the display sentence, the workstations sentence, the unit-graph sentence, the T875 sentence, the `nft --version` sentence, the reattach sentence, the heartbeat sentence and the A3 sentence. Rejected: same claims, and the text passed the reader as it is.

## Reader, question 5

- Direction of the dependency. The shipped text is right: the Whonix firewall unit has `Wants=network-pre.target`, and `systemctl show network-pre.target` lists it under `WantedBy`, next to `Requires=qubes-iptables.service qubes-antispoof.service` (`logs/unit-graph-and-versions-normal-boot.txt`). No change.
- "One low-priority bug" against four `bug:low` rows. The lead says the audit found one bug and measured two known failures; the table marks the other `bug:low` rows as known (a case of qubes-issues#2248, part of qubes-issues#11352, and the file-name bug of the EXP-U40 audit on two more templates). No change.
- "No qube behind the firewall qube can cause either." This is the placement both verifications gave: a failed start needs a fault inside the firewall qube, and a restart takes root there (EXP-U27-ver for the full templates, EXP-U59-ver for these counts). The published forwarding record says the same. No test tried to make a client cause it. No change; SUMMARY.md lists the softer wording ("no way is known") as a possible follow-up for a docs lane, with its own review.
- Test uplink against the Internet. The pages say where each count was taken ("reached the uplink", "arrived upstream") and that the probes went to documentation addresses that the capturing qube had no route for or dropped. No change.

## Reader, question 6

Kept, each for a stated reason: the sentence linking the 14 December audit (the only link to it, and the next sentence depends on it); "The audit ran twice, with different models." (the only place that explains the two runs); "KSM was off." (the restart counts depend on timing); the service-states sentence (needed to read the excerpt); the nine-template table sentence (the only link to the table); the name-mapping sentences and "Nothing else changed." (the proof rules require saying how names in the published logs were mapped); "Adjust the names in scripts that select qubes by name." (a reproduction note).

## Question 7

Tracker pages have no "Testing and verification" fold; setup, results and untested scope have their own sections.
