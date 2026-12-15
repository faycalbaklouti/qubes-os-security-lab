INFO title: 49 characters before the tag
INFO words: 770 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO S2 heavy_subject: [low] line 3: "Code that SeaBIOS starts from the firmware flash as a boot entry" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 3: "is never measured" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 3: "An attacker who can write the flash outside the bootblock" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 7: "is measured" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 11: "Qubes OS Anti Evil Maid in its default setup" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 11: "is not affected" -> name the actor as subject: `qubesd removes the rule`
INFO W7 unclear_anaphora: [low] line 11: "It" -> repeat the noun: `this check`, `the timer`
INFO S2 heavy_subject: [low] line 11: "Only a setup that also seals to the firmware PCRs 0-7" -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 15: "The CBFS boot entry in `src/boot.c` hands the file to `cbfs_run_pay..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 15: "SeaBIOS measures the other things it runs before they start: boot s..." -> name the behaviour in words; keep one identifier
INFO W7 unclear_anaphora: [low] line 26: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 26: "was added" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 47: "The event log SeaBIOS passes to the OS" -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 80: "One folder per boot under `logs/` (stock `A`, with payload `A-probe..." -> name the behaviour in words; keep one identifier
result: 0 failures, 3 warnings
