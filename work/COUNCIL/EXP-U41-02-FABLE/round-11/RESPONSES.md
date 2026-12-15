# Round 11 (mail): responses

Round 11 judged the series, cover letter and report as revised for every point of round 10 (artifacts of 15 Dec 11:34Z,
kept byte for byte in the inputs). Author: Claude Opus 5.5 (ai-gateway-anthropic route), as refusal fallback for
Claude Fable. RESULT: clean (3 valid critiques, 0 blocking points): GPT 6.3 Astra "ready after the non-blocking
changes", Gemini 4 Neon "ready", the spare Gemini 4 Carbon "ready" with no point at all. The configured Claude Fable
5.2 slot gave no answer (no agent_end).

The code is unchanged: tree b4085f3dfdf89999fdbc2fb1269a233d0e1f235a, `git diff --shortstat` 27 insertions and 10
deletions before and after; the shape round 8 judged it. The texts revised below are judged again in round 12.

## GPT 6.3 Astra

No blocking point; "ready after the non-blocking changes".

- Question 1, "and I couldn't check real hardware" speaks of the sender's testing again: fixed, the clause is gone; the
  sentence ends "The emulated 82576 delivers such a frame to both pools." The paragraph "Not tested: real 82576 or
  I350 hardware ..." keeps the limit.
- Question 2, "it would refuse two VFs of one port that share a MAC in a bond" mixes up refusing a filter request and
  refusing a VF: fixed, "Patch 2 doesn't. Rejecting them would fail the filter requests of the second VF in a bond
  that gives every VF the same unicast list, and a VF can take the address as its own MAC anyway." (A bond syncs its
  unicast list to its slaves, which then ask the PF for the same extra filters; the VFs' own MACs go through the
  own-MAC request, which a filter rule wouldn't see.)
- Patch 2, "The reuse lets a steering filter override the steering of an existing entry": fixed, "This lets a
  steering filter change the queue of an existing entry."
- REPORT.txt, "By threat-model.rst this is a regular bug with a security impact for a few users" states our reading as
  the document's own classification: fixed, "The security impact is limited to hosts that pass VFs through to guests
  they don't trust. In the terms of threat-model.rst, this looks like a regular bug with a security impact for a few
  users." (Two sentences, so the style check's length warning on the first version is gone.)
- The notes below `---` didn't end with the disclosure line, although our frame says so: fixed, "The Assisted-by lines
  of the cover letter name each model and its steps." then "Written with AI assistance." as the last line.
- Patch structure, code placement, verification, presentation and submission format: agreed, kept.

## Gemini 4 Neon

No blocking point; "ready".

- "The kernel selftests didn't run" reads like a failed attempt: fixed in both commits and in the tracker patch, "No
  kernel selftest was run, because none covers igb SR-IOV."
- First person in questions 1 and 2: fixed, as for GPT 6.3 Astra. First person stays only for the pseudonym and the
  takeover request, what real hardware does ("I don't know which pools ..."), and the questions themselves.
- REPORT.txt Conditions run together: fixed, the three conditions are now a plain list with leading dashes.
- The W11 warning on the five mount points: kept, as the critic recommends. `/proc`, `/sys`, `/dev`, `/tmp` and `/run`
  are what a maintainer must mount to run the script from an initramfs (`ip netns` needs `/run`); the lane's SUMMARY.md
  answers the warning.
- Choice: agreed, kept.

## Gemini 4 Carbon

No blocking and no non-blocking point; "ready". Its choice (B2, two patches, the private report with
security@kernel.org in Cc) is kept.

## Next

Round 12 judges the texts with the changes above, as the last round: after it the texts change only for a factual
error. The code is unchanged (tree b4085f3dfdf8).
