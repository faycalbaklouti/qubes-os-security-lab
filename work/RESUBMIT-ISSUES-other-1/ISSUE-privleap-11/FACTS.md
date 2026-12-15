# Facts for Kicksecure/privleap#11 (checked 15 Dec 2026)

Live thread (snapshot 2026-12-15T13:08Z): title "PrivleapCommon.parse_config_file does not reset current_stream_stdin between [action:] sections [bug:low]". One comment, by ArrayBolt3 (privleap maintainer), 13 Dec 15:57Z, quoting two parts of the body's first sentence:
> In PrivleapCommon.parse_config_file (f78dcfdd), current_stream_stdin is not reset when starting a new [action:...] section
"This bug was fixed in commit 64790b14684257eaf8da7b10a2c1d0dca2bc726d a week ago in my arraybolt3/trixie branch, but hasn't been merged into master yet."
> (and duplicate StreamStdin keys are accepted)
"This is still a bug, will fix. Thank you for the report!"
=> the first sentence of the body stays word for word (backticks as posted).

Our PR #12 was closed unmerged on 14 Dec 04:42Z in favour of his branch (JQ-COMMENTS-20261214), so the body's "Tested hardening patch" link to our patch file is stale.
Code, 15 Dec: Kicksecure/privleap master = f78dcfdd, no reset (current_stream_stdin is declared once at line 1408 and never reset in the new-section block) and no duplicate check for StreamStdin. ArrayBolt3/privleap arraybolt3/trixie: 64790b1 (6 Dec) adds current_stream_stdin = None in the new-section block; b147e2b (13 Dec 21:38 UTC, after his comment) "forbid multiple StreamStdin keys in an action's config" (error "Multiple 'StreamStdin' keys in action"). Neither is on master.
Original body text: written by Gemini 4 Neon (attribution.json, original body revision); the quoted sentence must stay as is.
