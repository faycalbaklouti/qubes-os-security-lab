# Plan: body of QubesOS/qubes-issues#11374 (rework in place)

Author: anthropic/claude-opus-5-5. Body by /srv/lanes/prose_writer.py in a clean context from FACTS.md. Facts checked by the held 14 Dec rework (RESUBMIT-ISSUES-qi-4), text not reused.

## Problem
On qubes-core-admin `main`, the Admin API calls `admin.vm.feature.CheckWithTemplate` and `CheckWithTemplateAndAdminVM` ignore any unknown option after the feature name and return the feature value as if no option was given. The live body claims a deny-rule bypass that was never run (SEC-KIND-XFAM: "the deny-then-allow bypass was never run"), names R4.3 although release4.3 doesn't have this code, and cites unit tests only, while a live run on a dom0 with `main` packages exists.

## Options for the text
A. Pointer issue: the six template headings; Brief summary says what the user sees, who hits it and when; numbered pasteable steps; one-line Expected and Actual (observations); Additional information as points: cause permalink, the open fix PR, the proof page, one limitation, and one fold with only the decisive lines of the observed run. Full logs stay on the proof page.
B. Same as A without the fold: Actual quotes two or three lines inline, everything else is behind the proof link.
C. Keep the live body and only swap the old "Written with AI assistance." for the one-sentence disclosure.

Trade-offs: A keeps the visible text short and still lets a maintainer check the claim without leaving the page. B is shorter but the live result is then backed only by a link. C keeps the narration, the long verbatim folds and the lab details that the 15 Dec standard removes.

## Maintainers' preference
A. ben (12 Dec): when a PR exists, the PR carries the explanation and the issue stays short. marmarek (15 Dec, status room): text for the package maintainer, testing kept apart from the description. Human reports on this template are short (median 144 words visible, templates.md); the three examples (#11298, #11250, #10819) state the symptom, give numbered steps and quote a few output lines. The user's 15 Dec rule: decisive lines only in the fold, full logs on the proof page.

## This issue
- Kind stays `bug:low`. The body makes no security claim: the bypass sentence goes; at most one sentence of consequence that the council may cut ("qrexec policy matches the whole argument, so a rule for one argument doesn't cover the longer one, though qubesd answers both the same way"), marked as inference, no claim of impact.
- Release field: R4.4 development (`qubes-core-admin` main, since commit c62902d2); R4.3 is not affected (release4.3 has no _get_template_feature_options).
- Steps from the live run (proof core-admin#1017): a policy line, a feature on a test qube, `qrexec-client-vm` with `+feat+bogus`.
- Fold: the five [before] result lines of raw/run-1017.log.
- Title stays: "admin.vm.feature.CheckWithTemplate silently ignores unknown +options suffixes [bug:low]". The method name is what an API caller meets; no prefix; shared tag with QubesOS/qubes-core-admin#1017.
- Note for the judge: the `affects-4.3` label came from the old release field; maintainers own labels, so the body only states the release.

## Decision after round 1 (GPT 6.3 Astra)
Option A, with the accepted points in round-1/RESPONSES.md applied to FACTS.md.
