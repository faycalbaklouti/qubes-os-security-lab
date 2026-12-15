# Round 2 (patch) responses, RESUBMIT-CODE-linux-utils-w2-PR157

Artifact: `git format-patch` of 3f04e1ca (diff and message), tree cd1730110f24dfa5f99a86127268b8d899b9b833.
Critiques: openai/gpt-6.3-astra (answered, 2 blocking points). The two Gemini critics had not started after 70 minutes
because the critic pool was full; their answers, if any, are added below when the round ends.

`git diff --shortstat` against main 3272160: 1 file, +1/-1, before and after this round (no code change).

## BLOCKING (gpt-6.3-astra)

1. The commit message says the target "was copied fine", but the earlier proof's receiver listed only directories.
   Rejected, with evidence; my round-1 answer was wrong and is corrected here.
   - My round-1 answer said the earlier proof shows the target arrived. It doesn't: in that nested-lab run only
     directories arrived, because the sender walked `Desktop` before `.local`.
   - The commit message describes the reported failure. The reporter writes that the file named in the error "is
     correctly copied" (QubesOS/qubes-issues#10936, Additional information), and the new bare-metal run
     (proof-for-publish/QubesOS__qubes-linux-utils__157-reverted-run/logs/runs.log) shows the same: in all three
     package states `f ./user/.local/share/applications/...Terminal.desktop` arrived before the refusal.
   - Which entries arrive first depends on the walk order, so the sentence is true for the reported case and not
     for every tree. Changing it means a force-push of a new signed commit with the same tree on a PR nobody has
     reviewed, for a sentence that matches the report. Kept.
   - FACTS.md now says that the target arrived in the reported copy and in the new run, and that the earlier run
     differed because of the walk order.
2. The reverted arm was missing. Accepted, done. The new run uses one receiving qube with the official 4.3.19 package,
   then a build with the commit on v4.3.19, then a build with the commit reverted (tree equal to v4.3.19), all from
   the RPM spec: the official and reverted receivers print the target (exit 67), the fixed one the link (exit 67); a
   link target with a forbidden character gives exit 84 in all three and names the link only with the commit; an
   allowed relative link copies in all three.

## NON-BLOCKING

- Keep `do_exit(-rc, untrusted_name)` and everything around it: agreed, no change.
- EILSEQ and EINVAL also change their name: agreed. FACTS.md section 5 separates the observed cases (absolute link,
  ENOLINK; forbidden character in the target, EILSEQ, both in runs.log) from the ones read in the code (bad link name,
  top-level link) and says the user now sees the link instead of a sanitized spelling of the target.
- No validator test for this line: agreed; none added.
- The earlier proof names c90625c5, the PR 3f04e1ca: agreed. FACTS.md now says the earlier lab built the change
  cherry-picked on release4.3 (460d4ee3), and that c90625c5 on main has the same tree as the signed 3f04e1ca.
- Commit message wording (symptom first; W12 possessive in "Send the link's own path instead, which is what the
  sender's message expects"): not changed in the commit, for the reason in point 1; the PR text is written again from
  FACTS.md, symptom first.
- style-check on the message: 0 failures, 2 warnings (prefix, W12), both answered in NOTES.md.

## Next

Shape round (round 3, `--kind shape`) on tree cd1730110f24dfa5f99a86127268b8d899b9b833.
