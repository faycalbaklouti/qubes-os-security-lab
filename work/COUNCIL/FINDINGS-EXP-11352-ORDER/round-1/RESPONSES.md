# Round 1 responses (author anthropic/claude-opus-5-5)

Critic: openai/gpt-6.3-astra (cut and reader). RESULT: clean. I took the cut text as the base. Below is the outcome
of every cut and every reader point. Diff before this round: 7 files, 631 added lines.

## Cuts

1. DELETE "The finding is in folder `02`." Accepted. The next sentence now starts "The finding breaks a documented
   protection", so it keeps its noun. The folder stays in the Classification row.
2. Verified fix row. Accepted. The "How it was proven" row already names the three packages.
3. Proof folder and audit notes sentence. Accepted, with "for how the finding came up" instead of "for background",
   which tells the reader what the notes hold.
4. "Time spans the first to last packet." Accepted with the articles: "The time spans the first to the last of these
   packets."
5. "The restart briefly disconnects the qubes behind it." Accepted.
6. "Four cases where the code can leave rules behind even with the fix:" Accepted.
7. DELETE the lead sentence about the two passes. Accepted. The verdict change stays in the results table and in the
   findings section.
8. "The audit checked whether blocked traffic could get through ..." Accepted.
9. "Where the two passes disagree, the independent verification pass takes precedence." Accepted. Kept although the
   reader would skim it, because the brief requires the page to say that the verifier's verdict wins.
10. "Both recounts of the 77 runs matched the proof page." Accepted.
11. "The repeats and their counts aren't in this tracker." Accepted.
12. "No blocked packet got through after the switch (row 15)." Accepted.
13. DELETE "So the verdict changed to a security issue, `sec:low`." Rejected. It is the only sentence of the findings
    section that says the verdict changed and gives the kind, which the brief requires ("where the verifier corrected
    the finder, the verifier's verdict wins and the page says so").
14. DELETE "It ran the same cases with the stock package, with the fix and with the stock package again." Accepted.
    The How table says it.
15. "The verdict rests on that proof because the verification logs aren't public." Accepted.
16. "During net qube shutdown, `qvm-start` can fail with". Accepted in part, as "If a qube is started while its net
    qube shuts down, `qvm-start` can fail with". The cut dropped whose net qube it is, which is the condition of the bug.
17. "Two runs injected a failure. In one, every start failed." Accepted.
18. "The IPv6 table drops forwarded traffic by default." Accepted with the subject restored: "In the IPv6 check, the
    IPv6 table of the firewall qube dropped forwarded traffic by default." The limit (no IPv6 traffic sent) is in Not
    covered.
19. "`qvm-start` can report:". Accepted in part, as "When a qube is started while its net qube shuts down,
    `qvm-start` can fail with this message:". The cut removed the condition from the first sentence of the page, and
    the condition is what the page is about.
20. DELETE "No traffic passes in this case, so it isn't a security issue." Accepted. The sentence before it says the
    qube doesn't start and sends nothing, and the bold line says there is no security impact.
21. "A net qube counts as running during shutdown, so dom0 proceeds with the start." Accepted.
22. "qubesd writes the connected addresses to the net qube's QubesDB." Accepted.
23. DELETE "Nothing on the way up catches it." Accepted.
24. "[dom0-env.txt] records the system details and four package versions ..." Accepted. The KSM state stays in the
    sentence before it.
25. "once per delay in the table". Accepted as "once for each delay in the table below".
26. "All five starts produced the same traceback. qubesd remained active after the last one". Accepted as one
    sentence, which now also links events.log.
27. "First traceback excerpt, without the journal prefix". Accepted ("has it in full").
28. "Both logs cover only this test." Accepted.
29. "The driver saved each `qvm-start` output separately and in events.log." Deleted instead (reader answer 6), and
    replaced by the run instructions of reader point 5c.

## Reader

- 5a, the workaround and the case the fix leaves open: fixed. The opening now says the fix leaves one case open and
  that, going by the code, the workaround covers it too. The Fix state bullet says this wasn't tested. The reason: a
  restart of the net qube while the qube is away removes its chain, so the default drop applies when it comes back.
- 5b, IPv6 under Not covered: fixed. The item now says "IPv6 traffic during start-up and shutdown" and that the cases
  with left-behind rules did send IPv6 traffic.
- 5c, how to run the script: fixed. The proof README now says the script needs `EV`, `LOGDIR` and a qube `c1` whose
  net qube is `fw1`.
- 4, why the fix stops at qubesd: one clause added in Fix state ("qubesd, the only program that writes these
  entries"). The remaining case already says it needs a change in `qubes-firewall` too. The design argument is in
  the PR text, and the advisory isn't the PR.
- 6, sentences the reader would skim:
  - "The precondition is a running net qube that holds older rules for the address." Kept: it is one of the four
    security grounds an advisory states first.
  - "The window lasts seconds." and "It needs older, less strict rules ...": merged into one short reason in the
    Classification row, which has to say why the rating is LOW.
  - "Pull request ..., opened on 15 December 2026 and open on that day.": shortened to "open on 15 December 2026".
    The link is the fix state the brief requires.
  - "A bot closed QubesOS/qubes-issues#6733 ...": shortened; it is the earlier report, which the fix state links.
  - "Since 14 December 2026 this audit sends upstream only verified security issues.": deleted.
  - "Where the two passes disagree, ...": kept, see cut 9.
  - "No fuzzing was done.": moved to Not covered ("Fuzzing. None was done."), because the brief asks how the audit was
    done, fuzzing included.
  - "The table comes from events.log.": deleted. events.log is linked in the next sentence.
  - "The test machine is shared, ...": rewritten as "The files call the test qubes `c1` and `fw1`, which weren't their
    names on the test machine. Nothing else was changed." A scrubbed log needs the statement that nothing else changed.
  - "The driver saved each ...": deleted.
- 7, no Testing and verification fold: not taken. These are tracker pages, not PR bodies. The advisory has its "How
  it was proven" row, and the proof folder holds the testing.
