# RESPONSES, round 2 (prose), author Claude Fable 5.1 (writer), edits by Claude Opus 5.5

Cuts:
- Cut 1 (rewrite of the first sentence): rejected. The maintainer ArrayBolt3 quoted this sentence in two parts on privleap#11 (13 Dec 15:57 UTC), so it stays byte for byte (D3.8; never rewrite text a human has quoted).
- Cut 2: accepted.
- Cuts 3 and 4 (summary and "On a Whonix-Workstation 18 qube:" moved): accepted.

Reader:
1: read correctly.
2: consequences: an action receives the caller's stdin although its section doesn't ask for it; the fold shows that. No further claim (bug, no security grounds).
3-4 (BLOCKING, "not stated"): accepted in the form an issue takes: one Expected line, "each action takes `StreamStdin` only from its own section, and a second `StreamStdin` key in one action is a configuration error." It states the intended behaviour without prescribing how the maintainer, who already has fixes on his branch, writes it.
5: answered by the Expected line (absent key means the default; duplicates are an error). Tests are the maintainer's.
6: the disclosure sentence is required.
7: no testing spoiler in an issue; the fold is the evidence.

Words changed after the cut: the restored first sentence and the Expected line.
