$ style-check --kind issue --sec README.md
INFO repo: no --repo given; checked as a QubesOS repository without repository data
INFO title: no --title given; title checks skipped
INFO words: 1411 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO W7 unclear_anaphora: [low] line 3: "This" -> repeat the noun: `this check`, `the timer`
INFO S2 heavy_subject: [low] line 5: "The Salt state for `sys-gui` and its two variants" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 5: "is removed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 5: "is refused" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 7: "were made" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 11: "were installed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 159: "are removed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 230: "were built" -> name the actor as subject: `qubesd removes the rule`
INFO W3 light_verb: [low] line 232: "had no update" -> use the verb the noun names (update)
INFO S2 heavy_subject: [low] line 234: "Whenever a `file.replace` state runs, Salt 3007.15 on Python" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 238: "were rendered" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 239: "The state was applied with `qubesctl --dom0-only state.highstate`, ..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 239: "was applied" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 239: "The in-qube part of the formula and" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 239: "were not run" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 240: "was not tested" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 240: "are compared" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 241: "was installed" -> name the actor as subject: `qubesd removes the rule`
WARN S6 long_sentence: [high] line 252: "Models used: finding by Claude Opus 5.5, verification by Gemini 4 N..." -> split after the main clause; one proposition per sentence
result: 0 failures, 1 warnings
exit=0
