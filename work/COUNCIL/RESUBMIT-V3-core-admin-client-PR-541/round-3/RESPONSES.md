# Responses, council RESUBMIT-V3-core-admin-client-PR-541 round 3 (patch, series 76c6688..6cf6cca)

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (openai/gpt-6.3-astra). RESULT: clean, 0 blocking and 10 non-blocking points. The revised series is 84517bc (test), ed67ba4 (fix), 39e87cb (test), tree c92aa706dd6e84cd215114b7b726b371d6523960. `git diff --shortstat` against main e0746d6: 39 insertions before this round, 40 after (the identity assertion of point 4).

1. Keep the `elif` in `refresh_cache()`. Kept.
2. Keep `is None` and `.get("state")`, with no cast and no second cache switch. Kept.
3. Keep the protected access, following the event and invalidation handlers, and the comment on why a cached state wins. Kept.
4. In the event test, assert that the refresh kept the same `vm1` object before the final state assertion. Fixed in the test commit (84517bc): `self.assertIs(self.app.domains['vm1'], vm1)` after the `domain-add` event. A refresh that replaced the object while the old one still reported `Halting` now fails the test.
5. Keep both reversed states, the identity assertions and the queued replies of the reconnect test. Kept.
6. Commit order and subjects. Kept.
7. Fix commit, lead with the work the tools do. Fixed: the body now opens with what qvm-start-daemon and the domains widget do each time they connect or reconnect to qubesd.
8. Fix commit, make "each" unambiguous and keep one tense. Fixed: "Each read is one admin.vm.CurrentState call", followed by the two causes in present tense. `style-check --kind commit-msg`: 0 failures, 0 warnings.
9. Third commit message. Fixed with two short sentences: existing objects take their power state from the next list reply after a reconnection, and no `admin.vm.CurrentState` call should be needed.
10. Verification, scope, the draft overlap and the disclosure belong in the PR text and on the proof page. Agreed, and done there (FACTS.md, body.md, proof README). This lane ran CI's jobs on every commit of this series, the unit arms in the CI image and the live run on bare-metal Qubes OS 4.3.2.
