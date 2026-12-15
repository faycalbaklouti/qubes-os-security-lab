# Responses to council round 4, RESUBMIT-ISSUES-qi-2-11350 (revision by Claude Opus 5.5 on the draft by Claude Fable 5.2)

Result of the round: blocking (GPT 6.3 Astra 2, Gemini 4 Neon 2). Gemini 4 Carbon timed out after 900 s and is not counted for this round (it reviewed this issue in round 3). Four rounds are done, so round 5 is the arbiter round of the council skill: it asks which side the maintainers would take on each point below and judges the revised text. Every point is answered; "accepted" changes are in the round-5 body.

## GPT 6.3 Astra

- B1 the fold leaves out part of the live run: accepted. The run has 186 lines and fits, and the user's rule asks for the full trace of a live result. The fold now holds the whole log. Two changes, both stated in the fold's note: the run's test name `tr2a` (also in `e2e-tr2a`) became `test` (37 places), and an unrelated host setting was dropped from the first line. The raw-log permalink stays below the code block. The fold summary no longer lists the checks.
- B2 "all eight R4.2, R4.3 and devel builds published now have such a key" isn't backed by the linked pages and goes stale: accepted, with Gemini 4 Neon's wording instead of the suggested link to our comment of 11 Dec. That comment states the count, but its check of the eight RPMs has no public log (the record of the 14 Dec kind decision says the same of #712). The sentence is now the scope sentence of the grounds paragraph that went through five council rounds on 14 Dec: "A system is affected only if it has a community Arch Linux template built since a [build change of January 2021](f077e5e), or a clone or standalone made from one." It gives a necessary condition and claims no result for untested builds.
- NB1 "one of the template's update mirrors" and the place of the build history: accepted in part. The first sentence uses the wording of the 14 Dec grounds paragraph. The scope sentence stays in paragraph 1 with the attacker, what they control and the precondition, and paragraph 2 says what was shown, so all four grounds sit together in the Brief summary.
- NB2 clones and standalones: accepted in part. The scope sentence now covers them ("or a clone or standalone made from one"). The note that a new key alone doesn't remove the old one stays with the workaround in the first comment, which the body links.
- NB3 "Qubes OS 4.3" instead of "R4.3": rejected. templates.md (Qubes OS release: "`R4.3` plus the package version the bug lives in") and the other seven issues of this rewrite use `R4.3`; the heading already says "Qubes OS release".
- NB4 keep the steps, the six headings, no screenshot: kept.
- NB5 Expected: accepted. "The [build script](L38-L41) says "this key must not be stored on the root volume"." The quote is exact (arch-chroot-lite at 02f6d3b, line 40), and the sentence no longer says where the README is.
- NB6 #712 detail and the opening "Two open PRs fix this": accepted. The opening sentence and both #712 detail sentences are gone; the paragraph names #83 (new builds, cause) and #712 (installed templates, clones, standalones).
- NB7 split the workaround sentence: accepted. "Step 2 then printed nothing. Pacman rejected the test repository because the leaked key was no longer in its keyring, and an official Arch package signature still verified." The log shows `key "3FF9..." is unknown` and `database 'test' is not valid`, so "no longer in its keyring" stays close to the output. The second clause stays joined: the signature check is the regression check of the same run.
- NB8 "I tested only the R4.3 build on Qubes OS" with the record link: accepted as suggested.
- NB9 the fold intro lists the checks: accepted (see B1).
- NB10 title keeps its prefix: kept, as the brief allows a title change only with a new kind tag.
- NB11 no quoted sentence changed: kept.
- NB12 model line: kept. The S6 warning on that line is recorded in the lane notes.

## Gemini 4 Neon

- B1 unbacked claim for all eight builds with "published now": accepted; same change as GPT B2.
- B2 container-test claim from #712 and the count of eight in the #712 sentence: accepted. Both sentences are deleted; #712's own body carries its detection and tests. The verification step of the model line stays Claude Opus 5.5 (the 12 Dec run on Qubes OS that the fold shows), because the body no longer quotes a result of #712.
- NB1 heavy subject "Clones and standalones made from an affected template": gone with the new scope sentence.
- NB2 heavy subject in Expected: gone ("The build script says ...").
- NB3 "this build" far from its antecedent: fixed ("the R4.3 build", and the test paragraph now says "the published R4.3 template").
- NB4 cohesion of paragraph 1: accepted. "All installations of one build share it, and anyone can copy it from the public template RPM." The two "affected" sentences became one scope sentence and "This template isn't installed by default."
- NB5 S6 on the model line: recorded in the lane notes; the line keeps the fixed single-line form.

## Checker on the round-5 body

style-check --kind issue: 0 failures, 1 warning (S6 on the model line, the fixed-format record). INFO S2 on "An attacker who controls one of the template's update mirrors": the attacker as subject is the project's QSB form (description-quality D4.1), and GPT asked for this precise wording. INFO S3 on "is affected", "be stored" (a quote of the build script) and "is upgraded": each passive has its topic as subject.

Visible words (checker): 459 in round 4, 401 in round 5.
