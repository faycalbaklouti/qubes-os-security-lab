$ style-check --kind issue  /srv/lanes/EXP-U55-ver/work/out/proof-for-publish/xenproject__xen__msix-desc-free-race/README.md
INFO repo: no --repo given; checked as a QubesOS repository without repository data
INFO title: no --title given; title checks skipped
INFO words: 979 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 3: "A guest that owns a passed-through MSI-X device" -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 7: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 11: "was shown" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 11: "A reader that has just picked up a node pointer" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 11: "is freed" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 13: "a host crash caused by an unprivileged guest with a passed-through ..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 50: "are then freed" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 0 warnings
EXIT=0
