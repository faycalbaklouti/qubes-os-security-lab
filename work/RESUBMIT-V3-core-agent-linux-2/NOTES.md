# Lane notes: RESUBMIT-V3-core-agent-linux-2

model: anthropic/claude-opus-5-5 throughout (PI_MODEL; out.jsonl: 199 of 199 assistant turns)
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16T06:58Z
guide read: qubes-core-agent-linux (references/repos/qubes-core-agent-linux.md) 2026-12-16T06:58Z
rules read: /srv/lanes/rules/REVIEW-RULES.md, JUDGE-QUEUE/README.md ("Adding an item") 2026-12-16T07:0xZ

- 07:05 main 573c5c05 baseline: ./run-tests 35 OK, shellcheck clean (113 files), Fedora 44 CI image rccal-ci-f44b.
- Attribution (RESUBMIT-ATTRIB/attribution.json): #705, #710, #711 posted code by Gemini 4 Carbon; #707 patch unknown;
  #716 Claude Opus 5.5 (lane IF2). #711 reuse: d11c2dec by claude-fable-5-2 in w2b attempt-2 transcript.
- C3.7 counts: #705 `ip link set ... group` 2 on base, 3 on head (new group 3, set only by qubes-nmhook);
  #711 `conntrack -D` in Python 1 on base, 2 on head (destination and port vs source address); #716 checker calls 1 on
  base, 2 on head (second only after a refusal; the reason the item is held); #707, #710 none.
- C3.8 triage: see each round's RESPONSES.md; diffs shrank in every revision (#705 39 -> 36 insertions, #707 43 -> 42,
  #716 18 -> 12; #710 62 -> 63 for the test's environment variable, outcome (a)).
- 07:42-08:05 perf2bm runs (see SUMMARY.md "Lab hosts"), including the policy-file incident.
