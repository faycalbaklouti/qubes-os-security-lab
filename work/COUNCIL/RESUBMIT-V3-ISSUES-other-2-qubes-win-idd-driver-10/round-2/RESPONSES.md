# Responses to council round 2 (plan), RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra.

## Blocking

1. Option A skips review of the final text. Accepted: the body changes below, and round 3 is a prose round on it. The only
   change after round 3 is the pipeline's URL repoint by models_step.py (model list into the proof README, links moved to
   that commit); this lane can't write to the tracker, and the hold calls that a URL-only change.
2. The opening overstates the screenshot impact. Accepted: the lead now gives the two effects in two sentences, and the
   window one carries its limit at first mention (a dom0 window whose title contains a testbed qube's name, while that qube
   has no windows of its own; FACTS.md and the proof table row 15).
3. Body repeats the fix and regression results. Accepted in part: the regression sentence ("Tagging a qube the management
   qube created ... still worked") is removed; the two-sentence fix summary stays, because it tells the user what the
   management qube can still do after #11. Both workarounds stay. No new issue.
4. Unsupported claim about arkenoi's preference. Accepted: the plan's sentence about #6 is withdrawn; brevity is my
   editorial choice under D3.1 and D3.7, not a maintainer requirement.

## Non-blocking

- Title and [sec:low]: kept, agreed.
- ".noarch.rpm" wording: accepted in part, "the package's `.noarch.rpm` doesn't install them" (FACTS.md names the RPM
  file type; I can't confirm "driver RPM" is the right name for it).
- "The rule is here ... also": accepted, "See the policy rule; `mgmt/10-win-idd-all.policy` has the same rule."
- "Both lines are unchanged on current main": accepted, "Both code paths are unchanged at `57e60883`."
- "I tested on Qubes OS 4.3.2": accepted, "The tests ran on Qubes OS 4.3.2 with main at `6fc67415`."
- Regression sentence: removed (point 3 above).
- Plain paragraphs, one fold, proof link: kept. The PNG is one returned image, linked as such, not called a screenshot of
  the whole screen.
- Disclosure and models record: kept; the record has one key per step.

## Decision

Option C (a shorter body that keeps both workarounds). Round 3 is a prose round on body.md; the title is unchanged on the
live issue.
