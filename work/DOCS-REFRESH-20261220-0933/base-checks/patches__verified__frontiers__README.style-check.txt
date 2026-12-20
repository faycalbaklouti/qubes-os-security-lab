INFO title: no --title given; title checks skipped
WARN lead: the first sentence names code: 'These 20 patch series fix bugs in 12 Qubes OS 4.3 and Whonix/Kicksecur'
INFO words: 1040 visible words; human bug reports: median 144, p75 225 (information, never a gate)
WARN W11 identifier_density: [high] line 3: "These 20 patch series fix bugs in 12 Qubes OS 4.3 and Whonix/Kickse..." -> name the behaviour in words; keep one identifier
WARN S6 long_sentence: [high] line 3: "The most visible bugs: the Heads updater skipped Tor for its downlo..." -> split after the main clause; one proposition per sentence
INFO S3 agentless_passive: [low] line 5: "is merged" -> name the actor as subject: `qubesd removes the rule`
INFO W8 vague_quantifier: [low] line 5: "several" -> give the number if it is known
INFO S3 agentless_passive: [low] line 5: "were not sent" -> name the actor as subject: `qubesd removes the rule`
INFO S3 agentless_passive: [low] line 5: "were sent" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 70: "Every series failed its regression tests before the patch and passe..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 70: "were rechecked" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 83: "On 8 December 2026 `qubes-manager` `main` moved to `55a87fe7ae`, wh..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 83: "was rebased" -> name the actor as subject: `qubesd removes the rule`
INFO S2 heavy_subject: [low] line 83: "Escaping the error text in upstream's new error handling" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S2 heavy_subject: [low] line 85: "Offscreen PyQt6 tests in a Fedora 41 container" -> start with a short subject; move the detail after the verb or into its own sentence
INFO W7 unclear_anaphora: [low] line 85: "This" -> repeat the noun: `this check`, `the timer`
WARN W11 identifier_density: [high] line 85: "`release4.3` (`v4.3.25-1`, `15f8d8e193`) did not move, and [`qubes-..." -> name the behaviour in words; keep one identifier
INFO S2 heavy_subject: [low] line 87: "All four `qubes-manager` files (`qubes-manager-{main,r43}.patch` he..." -> start with a short subject; move the detail after the verb or into its own sentence
WARN W11 identifier_density: [high] line 87: "All four `qubes-manager` files (`qubes-manager-{main,r43}.patch` he..." -> name the behaviour in words; keep one identifier
WARN W11 identifier_density: [high] line 89: "On 5 December 2026, `onion-grater-main.patch` and `qubes-whonix-mai..." -> name the behaviour in words; keep one identifier
INFO S3 agentless_passive: [low] line 89: "were refreshed" -> name the actor as subject: `qubesd removes the rule`
WARN W11 identifier_density: [high] line 93: "`p5-ipc-userspace/` for `qubes-linux-utils`, `qubes-rpm-oxide` and ..." -> name the behaviour in words; keep one identifier
result: 0 failures, 9 warnings
