# Responses to council round 1 (plan), Nio692001/qubes-bsd-guests

Round: `/srv/lanes/council/COMMUNITY-SEC-DRAFT-qubes-bsd-guests/round-1/` (3 valid critiques, 16 blocking points). Author: Claude Fable 5.2. The revised plan is `PLAN.md`; the plan the critics read is `PLAN-round-1.md`.

## GPT 6.3 Astra

Blocking:

1. The fallback bypasses the issue configuration and has no tag; hold the report instead. Partly accepted. The fallback no longer posts a blank issue through the API: it uses the fields of the repository's Bug form and carries a title tag and both disclosure lines. A silent hold is rejected. Evidence: GitHub's guidance for reporters, which this critique cites, says that without private reporting the reporter opens an issue to ask for a security contact; `SECURITY.md` promises an answer within a week, so the maintainer wants to hear; and a hold leaves testers on an unpatched base with nobody told. The request contains no finding.
2. The policy asks what an attacker gains, and the evidence shows missing fixes, not an attack; rejudge the tag. Partly accepted. The grounds now state the gain with its uncertainty and say that exploitation was not attempted and what the overflow allows was not analysed. The tag stays: kind and priority were set by the verification lane, and the brief for this lane fixes them. SUMMARY.md records this critic's doubt for the priority judge, with the alternative `[bug:mid]`.
3. The table mixed a live comparison with a file comparison. Accepted. The table holds live observations only; the libc comparison is named as shipped file against OpenBSD's archive.
4. The recommended update fails right after boot. Accepted. The advice says to wait until `reorder_kernel` has finished; the failed attempt (exit 24) and the full run are both in the proof folder.
5. The fold must hold commands and complete output; the page must separate observation kinds; the verifier's summary overstates. Accepted, decisions 3.7 and 8. The verifier's summary is not published.

Non-blocking:

1. "nothing secret is at stake". Accepted, deleted.
2. One report, three facts with different remedies. Accepted, decision 2.
3. The lead sentence. Accepted in substance, decision 3.1.
4. "nothing prompts a tester" becomes what was observed. Accepted: the update check did not start under the tested dom0 defaults.
5. The fix proposal. Accepted, decision 3.6: goal level, rebuild of the helpers, no claim about the recipe beyond "not built or tested". Dynamic linking is left out.
6. Title. Accepted, decision 4.
7. Move identifiers, dates, elapsed time and binary details to the proof. Accepted.

## Claude Opus 5.5

Blocking:

1. The workaround was observed to fail. Accepted, see GPT blocking 4.
2. No log shows the template working after the update. Accepted. The first run has it: after its update run the template was shut down, and a qube created from it afterwards started (`start took 166 s`, log of 12:56 UTC, which states "template state: after the update run (35 base patches)"). Both logs go into the proof folder; the text claims only that.
3. The libc value "after" is in no after-update log. Accepted, see GPT blocking 3. No libc hash after the update exists either, because OpenBSD relinks libc at every boot.
4. The fallback issue lacked a tag and the disclosure lines. Accepted, with `[bug:low]` rather than the suggested `[sec:mid]`. Reason: the request makes no security claim and has no grounds paragraph, which `[sec]` requires (qubes-description-quality D6 #11); what it reports is that the documented reporting path is unavailable.

Non-blocking:

1. Use an issue form; offer the forum route to the user. Accepted, decisions 1 and 7.
2. Write the title. Accepted, decision 4.
3. The helper row could read as a second attack path. Accepted, decisions 5 and 6: the helpers are named as unchanged by the update and in need of a rebuild, nothing more.
4. Say up front that the proof is public. Accepted, decision 1.
5. Lab names. Accepted; the logs are rebuilt by a script that fails on any leftover.
6. The tester guide's line about X. Accepted, decision 3.6.
7. Wording. Accepted; each suggested rewrite is taken into the text.
8. Form fields. Accepted, decision 3.

## Gemini 4 Neon

Blocking:

1. The attacker's gain is missing. Accepted, see GPT blocking 2.
2. The libc row mixes evidence kinds. Accepted, see GPT blocking 3.
3. Nine missing against 35 installed reads as a contradiction without the cause. Accepted, decision 3.5.
4. The recipe advice bypasses `syspatch` bookkeeping; the untested-fix limit was dropped; the update check had no cause or remedy. Accepted, decision 3.6.
5. The resolver bound in the helpers invites dismissal, and one helper was unnamed. Accepted. The visible text names both helpers and claims only that the update leaves them unchanged; it says no attack through them is claimed. The resolver lines stay in the fold as the evidence that they carry their own copy of base library code.
6. The fallback issue: tag, model line, form, every outcome, no implied embargo. Accepted, decisions 1 and 7.
7. Opening order, fold contents, scrubbing, permalinks. Accepted, decisions 3 and 8.

Non-blocking:

1. Title count, and the tag on an advisory title. Partly accepted. The title names the seven security fixes. The tag stays, because the brief asks for it on every title; a judge who files through the advisory form sets severity "medium" as well.
2. The `reorder_kernel` failure. Accepted.
3. The 113 s figure. Accepted, moved to the proof.
4. The stale line about X in the tester guide. Accepted.
5. The forum thread in decision 1. Accepted.
6. D0 defects in the plan. Accepted; the plan is rewritten in short sentences.

## Decision

All three critiques keep the private channel. They differ on the fallback: hold (GPT 6.3 Astra) or a contact request (Claude Opus 5.5, Gemini 4 Neon). The contact request is chosen, for the reasons under GPT blocking 1.
