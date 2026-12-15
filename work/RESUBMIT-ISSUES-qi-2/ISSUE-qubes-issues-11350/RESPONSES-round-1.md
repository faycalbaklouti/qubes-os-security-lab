# Responses to council round 1, RESUBMIT-ISSUES-qi-2-11350 (author: Claude Fable 5.2)

Result of the round: blocking (GPT 6.3 Astra 5, Gemini 4 Neon 4, Claude Opus 5.5 0). Every point is answered; "accepted" changes are in the round-2 body.

## GPT 6.3 Astra

- B1 opening overstates ("can compromise"): accepted. The sentence now says "could compromise"; the test paragraph names the local repository and says no mirror attack was run.
- B2 one key per build; regression boundary: accepted. "Every installation of the same template build shares the key"; the summary limits the scope to builds since January 2021 and their clones and standalones, and Additional information links f077e5e.
- B3 workaround result at the wrong stage: accepted. "pacman rejected the test repository because it no longer knew the copied key" (log lines 155 and 165).
- B4 fold without the workaround evidence; link to a summary: accepted. The fold now has three parts of run11350.log (install test, check after the workaround, repository rejected), and "Full log:" links run11350.log. The README stays linked for the setup.
- B5 consequence of the manual workaround: accepted. "rebuilds the pacman keyring, so it also removes keys you added yourself"; the skipped final `pacman -Syu` is still stated.
- NB1 "Shown on ..." wording: accepted. First person, local repository with `SigLevel = Required`.
- NB2 bind mount and README sentences: accepted, shortened; both name `private-keys-v1.d`.
- NB3 "Fixes:" could read as shipped: accepted. "Two open PRs fix this."
- NB4 "installed and booted only this build": accepted. "I tested only this build on Qubes OS."
- NB5 narration about the excerpt: accepted. The rename note and the network note moved into the fold.
- NB6 keep headings, numbered commands, single `find` line: no change needed.
- NB7 keep title and tag: no change needed.
- NB8 no quoted sentence changed: confirmed, no change needed.
- NB9 model line to be checked against records: the queue item names the source of each entry. `unknown` stays, see Neon NB7.

## Gemini 4 Neon

- B1 proof link names a summary, no raw log link: accepted (same change as GPT B4).
- B2 PR #712 summarised incompletely: accepted. "removes the leaked key from installed templates and rotates the pacman keyring".
- B3 four caveats spread over the visible text: accepted. Visible now: one sentence in the grounds (no mirror attack run) and one in Additional information (this build only, workaround without its final update). The notes about the excerpt are inside the fold.
- B4 "this directory" points at /mnt/r: accepted. Both places name `private-keys-v1.d`.
- NB1 heavy subject, possessive, chained clauses, per-build key: accepted. New first three sentences; the subject is "An attacker who controls an update mirror".
- NB2 frame "Shown on ...", repeated "installed", missing `SigLevel`: accepted.
- NB3 "RAM file system": accepted, "ramfs mount".
- NB4 long subject in Expected: accepted, "The README in `private-keys-v1.d`".
- NB5 cause permalink f077e5e: accepted, in the sentence about #83.
- NB6 nominalization and the failure stage: accepted, "After I ran it and restarted the template".
- NB7 "finding by unknown": rejected. The lane brief sets this wording ("unknown where it says so"), it is the form of the attribution record, and all our items share it. Changing it is a decision for all items; noted for the judge in SUMMARY.md.

## Claude Opus 5.5

- NB1 cause pointer gone although the thread refers to it: accepted, f077e5e is linked in Additional information.
- NB2 "the same in every installation": accepted, "of the same template build".
- NB3 how common the precondition is: accepted in part. The summary says the community template "is not installed by default". The repository name of the build is left out, because this lane can't check the current repository metadata.
- NB4 keep "can" to match the PRs: rejected. GPT's blocking point stands on D4.3 ("can" only for what was shown). The grounds sentences of QubesOS/qubes-builder-archlinux#83 and QubesOS/qubes-core-agent-linux#712 should follow in their own rework; noted in SUMMARY.md.
- NB5 other published builds: accepted in part. "QubesOS/qubes-core-agent-linux#712 covers the other published builds." No result is claimed here for builds whose check has no linked record (GPT NB4 asked to drop such extrapolations).
- NB6 failure stage and the dropped regression result: accepted. "pacman rejected the test repository ..." and "An official Arch package signature still verified."
- NB7 "this directory": accepted (as Neon B4).
- NB8 long rename sentence: accepted, short note inside the fold.
- NB9 "Fixes:" reads oddly: accepted (as GPT NB3).
- NB10 the security result is visible only in the fold: accepted. The test sentence now says "(trace below)".
- NB11 "finding by unknown": rejected (as Neon NB7).
- The critic's list of checked facts needs no answer. The fold changed since: it is now lines 36-82, 129-136 and 148-166 with 24 renames, as FACTS.md says.
