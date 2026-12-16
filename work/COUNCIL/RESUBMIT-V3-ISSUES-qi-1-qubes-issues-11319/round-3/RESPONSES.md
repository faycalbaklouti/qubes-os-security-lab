# Responses, round 3 (prose on body.md and title.txt; author: anthropic/claude-opus-5-5)

Result: clean, 0 open reader points. Context given: PLAN.md and the new proof page. The cut texts were taken as body and title, with these changes:

- Restored a required fact (D4.1, what was shown and on what): "On Qubes OS 4.3.2, all 3 pings ..." reads "I tested this on Qubes OS 4.3.2: all 3 pings ...".
- Restored the project term (W1): "from their template" reads "from their disposable template". A disposable's template and its disposable template are different things in Qubes.
- Workaround narrowed to what was shown, after reader answer 5 ("whether the workaround assumes the temporary rule has already expired, since deleting rule 0 before expiry could remove a valid rule"). "after qubesd restarts, save ..." reads "once the expiry time of the rule has passed, save ...". Trace 11 ran it after expiry. Before expiry, rule 0 is still the temporary accept rule, and the example would delete it.
- Title: both cuts taken: "Firewall rules still apply after they expire if qubesd restarts first [sec:mid]".
- Reader answer 7 (no Testing and verification section): that section is for PR descriptions (D2.6). An issue carries one trace fold under Additional information (D3.7), which it has.
- Style checker afterwards: 0 FAIL. One WARN, S6 on the disclosure sentence, which the rule requires to be one sentence.
