# Responses to round 1 (plan), RESUBMIT-V3-ISSUES-qi-7-qubes-issues-11378 (claude-opus-5-5, 16 Dec 2026)

Critic: GPT 6.3 Astra (2 blocking). Choice: B, as the critic chose.

## Blocking
- File mode as a second defect: accepted. Expected and Actual are about the refused registration and the call only. The mode stays out of the steps' observations; one sentence under Additional information says that the fix PR also creates the file with mode 0664 and group qubes, as qrexec's policy admin API does (permalink admin.py L244-L248 at af105736). The mode lines stay on the proof page.
- "Every qrexec call refused": fixed. The text says the policy daemon fails to load the policy and refuses calls; the run shows it for qubes.GetDate (Request refused, exit 126) and in the journal also for qubes.Notifications ("error loading policy"). No "every". "Until the bad line is removed" is replaced by the observed recovery: after removing the two policy files the call worked again.

## Non-blocking
- Title: symptom, [bug:mid] kept. The DoS: prefix is rejected: D4.2 uses it for denial-of-service reports that might be read as security issues; this is a reliability bug that needs the administrator's own wildcard rule, and the text makes no security claim.
- Opening: accepted, lead with the refusal, then "This needs a rule that allows the qube to register arguments for any service name" with the default-off source.
- Release and package, six steps from the 14 Dec run, backend/frontend used consistently, comparison call shown to work before: accepted (step 5 calls qubes.GetDate first).
- Output once, plain fold under Additional information: accepted.
- Repository-qualified link to QubesOS/qubes-core-qrexec#262, one cause permalink, proof permalink; diary, container results and counts dropped: accepted.
- Maintainer-preference evidence: standing instructions labelled as such; size is not a reason to reject C.
