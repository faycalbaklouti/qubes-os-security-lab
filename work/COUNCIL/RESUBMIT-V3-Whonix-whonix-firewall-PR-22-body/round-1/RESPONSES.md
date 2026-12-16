# RESPONSES, round 1 (prose, cut-only), RESUBMIT-V3-Whonix-whonix-firewall-PR-22-body

Author: anthropic/claude-opus-5-5 (the draft came from /srv/lanes/prose_writer.py, writer model claude-opus-5-5; the
author removed the template checklists and the "Changes" label and added the disclosure sentence before this round).
Critic: openai/gpt-6.3-astra. Result: clean.

Final files: PR-22/body.md is byte-identical to cut-body-draft.md, and PR-22/title.txt to cut-title.txt
(`cmp` clean). No fact was restored and no word was changed after the cut.

## Cuts (10 applied, all taken)

1. Cause sentence shortened: taken; the cause is kept.
2. "who is affected" split into two sentences: taken.
3. ND accept sentence merged, "Without this accept ..." removed: taken; the reason (keep IPv6 working to the gateway)
   is kept in the new sentence.
4. "I left out ..." -> "Hosts must not send ...": taken; the RFC links are kept.
5. Narrower-rule sentence shortened: taken.
6. "The change also reaches two other modes." deleted: taken; the two mode sentences that follow keep the behaviour
   change.
7. Restricted-mode ND sentence reworded: taken; the behaviour change is kept.
8. allow-udp and tunnel sentence deleted: taken; not a required fact here, and the testing fold still says those two
   modes were not run live because their rulesets are identical.
9. Commit-layout paragraph deleted: taken; the commits and their messages carry it.
10. First testing sentences reworded: taken.

Title: no cuts.

## Reader

- 1 to 4: they match the intended points; nothing to change.
- 5 and 7 (is ND in the restrictive modes intentional; which modes were tested live): the visible text states the
  restricted-mode change, and the testing fold says timesync-fail-closed mode was run live with the fix (sdwdate
  succeeded, then full mode loaded). The outgoing_allow_ip_list live run is on the proof page, where it shows no
  packets leaving on either build; the body does not claim more. No change.
- 6 (sentences skimmed): the RFC sentence and the narrower-rule sentence hold the reason the rule lists three types,
  which the round-3 shape review asked for, so they stay. The disclosure sentence always stays.

## style-check on the final body (0 FAIL, 2 WARN)

- T1 framing_opener ("In its default full mode,"): kept. The mode is part of the symptom: allow-udp mode lets UDP out
  by design, so the sentence would be wrong without it.
- S6 long_sentence (disclosure): kept as one sentence, the form the rule asks for.
