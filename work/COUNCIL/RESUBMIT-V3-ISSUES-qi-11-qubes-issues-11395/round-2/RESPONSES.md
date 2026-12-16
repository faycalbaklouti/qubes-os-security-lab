# Responses, round 2 (prose), qubes-issues#11395

Cut text taken as body.md and title.txt.
- body reader point 3 (what a change does: not stated, no patch): accepted. Added one hedged sentence on what would probably fix it (reload the firewall model after a successful save). Reason from the code: `apply_rules()` sets the flag again from the stale `temp_full_access_expire_time`, so clearing the flag alone would not be enough.
- title reader points 3 and 4: Rejected for the title: D3.3 says an issue title is the symptom and never the fix, and who is affected belongs in the Brief summary. The title cut was taken.
- answer 6 sentences kept: "This code is the same on main." is the affected-release pointer; the #11319 sentence distinguishes a related issue; the disclosure always stays.
