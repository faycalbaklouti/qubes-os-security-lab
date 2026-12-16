$ style-check --kind issue --repo faycalbaklouti/qubes-os-security-lab proof-for-publish/QubesOS__qubes-anaconda-addon__usb-keyboard/README.md  (exit 0)
WARN models-line: the per-step model list belongs on the proof page, not in the body
INFO title: no --title given; title checks skipped
INFO words: 2128 visible words; human bug reports: median 144, p75 225 (information, never a gate)
INFO W7 unclear_anaphora: [low] line 13: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 13: "is detected" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 15: "A user who unticks sys-usb and ticks it again on a later visit to t..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 15: "weren't run" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 27: "was created" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 59: "was typed" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 59: "were driven" -> name the actor as subject: `qubesd removes the rule`
INFO W7 unclear_anaphora: [low] line 64: "It" -> repeat the noun: `this check`, `the timer`
INFO S2 heavy_subject: [low] line 65: "The Qubes Master Signing Key, 427F 11FD 0FAA 4B08 0123 F01C DDFA 1A..." -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 91: "It" -> repeat the noun: `this check`, `the timer`
INFO S3 agentless_passive: [low] line 99: "is mistaken" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 110: "was applied" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 110: "was discarded" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 110: "was repeated" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 111: "wasn't updated" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 112: "was tested" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 112: "wasn't tested" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 113: "The reverse case, ticking the box when no USB keyboard is detected" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 113: "is detected" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 113: "wasn't run" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 114: "Real hardware, a real YubiKey or wireless receiver, and UEFI boot" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 114: "weren't tested" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 115: "were typed" -> name the actor as subject: `qubesd removes the rule`
WARN S11 parenthetical: [high] line 119: "Models used: finding by a source-audit lane configured for Gemini 4..." -> keep one, move the rest out
WARN S6 long_sentence: [high] line 119: "Models used: finding by a source-audit lane configured for Gemini 4..." -> split after the main clause; one proposition per sentence
result: 0 failures, 3 warnings
